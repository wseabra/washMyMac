import Foundation

public enum CleanupActionCategory: String, Codable, Sendable, CaseIterable, Identifiable {
    case caches
    case uninstaller
    case leftovers
    case duplicates
    case downloads
    case devArtifacts

    public var id: String { rawValue }

    public func localizedTitle(lang: AppLanguage) -> String {
        switch self {
        case .caches: return L10n.t("nav.caches", lang: lang)
        case .uninstaller: return L10n.t("nav.uninstaller", lang: lang)
        case .leftovers: return L10n.t("nav.leftovers", lang: lang)
        case .duplicates: return L10n.t("nav.duplicates", lang: lang)
        case .downloads: return L10n.t("nav.downloads", lang: lang)
        case .devArtifacts: return L10n.t("nav.devCleanup", lang: lang)
        }
    }
}

public enum ActivityItemStatus: String, Codable, Sendable {
    case deleted
    case failed
}

public struct ActivityLogItem: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public let path: String
    public let sizeBytes: Int64
    public let status: ActivityItemStatus
    public let errorReason: String?

    public init(
        id: UUID = UUID(),
        path: String,
        sizeBytes: Int64,
        status: ActivityItemStatus,
        errorReason: String? = nil
    ) {
        self.id = id
        self.path = path
        self.sizeBytes = sizeBytes
        self.status = status
        self.errorReason = errorReason
    }
}

public struct ActivityLogEntry: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public let timestamp: Date
    public let category: CleanupActionCategory
    public let summary: String
    public let freedBytes: Int64
    public let deletedCount: Int
    public let failedCount: Int
    public let items: [ActivityLogItem]

    public init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        category: CleanupActionCategory,
        summary: String,
        freedBytes: Int64,
        deletedCount: Int,
        failedCount: Int,
        items: [ActivityLogItem]
    ) {
        self.id = id
        self.timestamp = timestamp
        self.category = category
        self.summary = summary
        self.freedBytes = freedBytes
        self.deletedCount = deletedCount
        self.failedCount = failedCount
        self.items = items
    }
}

public struct ActivityLogger: Sendable {
    public let storageURL: URL

    public init(storageURL: URL? = nil) {
        if let storageURL {
            self.storageURL = storageURL
        } else {
            let appSupport = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support/WashMyMac", isDirectory: true)
            self.storageURL = appSupport.appendingPathComponent("cleanup-history.json")
        }
    }

    public func loadEntries() -> [ActivityLogEntry] {
        guard FileManager.default.fileExists(atPath: storageURL.path),
              let data = try? Data(contentsOf: storageURL)
        else {
            return []
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode([ActivityLogEntry].self, from: data)) ?? []
    }

    @discardableResult
    public func append(
        category: CleanupActionCategory,
        summary: String,
        report: DeletionReport
    ) -> ActivityLogEntry {
        var items: [ActivityLogItem] = report.deletedItems.map {
            ActivityLogItem(
                path: $0.url.path,
                sizeBytes: $0.size,
                status: .deleted
            )
        }
        items.append(contentsOf: report.failures.map {
            ActivityLogItem(
                path: $0.url.path,
                sizeBytes: 0,
                status: .failed,
                errorReason: $0.reason
            )
        })

        let entry = ActivityLogEntry(
            category: category,
            summary: summary,
            freedBytes: report.freedBytes,
            deletedCount: report.deletedItems.count,
            failedCount: report.failures.count,
            items: items
        )

        var entries = loadEntries()
        entries.insert(entry, at: 0)
        // Keep last 500 entries to prevent unbounded growth
        if entries.count > 500 {
            entries = Array(entries.prefix(500))
        }
        save(entries: entries)
        return entry
    }

    public func clearAll() {
        try? FileManager.default.removeItem(at: storageURL)
    }

    private func save(entries: [ActivityLogEntry]) {
        let dir = storageURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(entries) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    public static func formatTextExport(entries: [ActivityLogEntry], language: AppLanguage) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.locale = language.locale
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .medium

        let totalFreed = entries.reduce(0) { $0 + $1.freedBytes }
        let totalDeleted = entries.reduce(0) { $0 + $1.deletedCount }
        let totalFailed = entries.reduce(0) { $0 + $1.failedCount }

        var lines: [String] = []
        lines.append("==================================================================")
        lines.append("WashMyMac — \(L10n.t("log.export.header", lang: language))")
        lines.append("\(L10n.t("log.export.generatedAt", lang: language)): \(dateFormatter.string(from: Date()))")
        lines.append("\(L10n.t("log.export.totalSessions", lang: language)): \(entries.count)")
        lines.append("\(L10n.t("log.export.totalFreed", lang: language)): \(FileSystemHelpers.formatBytes(totalFreed))")
        lines.append("\(L10n.t("log.export.totalDeleted", lang: language)): \(totalDeleted) | \(L10n.t("log.export.totalFailed", lang: language)): \(totalFailed)")
        lines.append("==================================================================")
        lines.append("")

        for entry in entries {
            lines.append("[\(dateFormatter.string(from: entry.timestamp))] [\(entry.category.localizedTitle(lang: language))] \(entry.summary)")
            lines.append("  \(L10n.t("log.export.freed", lang: language)): \(FileSystemHelpers.formatBytes(entry.freedBytes)) | \(L10n.t("log.export.deleted", lang: language)): \(entry.deletedCount) | \(L10n.t("log.export.failed", lang: language)): \(entry.failedCount)")

            for item in entry.items {
                if item.status == .deleted {
                    lines.append("    [OK]    (\(FileSystemHelpers.formatBytes(item.sizeBytes))) \(item.path)")
                } else {
                    lines.append("    [ERROR] \(item.path) — \(item.errorReason ?? "")")
                }
            }
            lines.append("")
        }

        return lines.joined(separator: "\n")
    }

    public static func formatJSONExport(entries: [ActivityLogEntry]) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(entries)
    }
}
