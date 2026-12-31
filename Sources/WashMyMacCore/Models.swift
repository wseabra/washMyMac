import Foundation

public enum SafetyLevel: String, Sendable, Codable, CaseIterable {
    case safe
    case caution

    public var label: String {
        localizedLabel(lang: .portuguese)
    }

    public func localizedLabel(lang: AppLanguage) -> String {
        switch self {
        case .safe: return L10n.t("badge.safe", lang: lang)
        case .caution: return L10n.t("badge.caution", lang: lang)
        }
    }

    public func localizedDescription(lang: AppLanguage) -> String {
        switch self {
        case .safe: return L10n.t("badge.safe.desc", lang: lang)
        case .caution: return L10n.t("badge.caution.desc", lang: lang)
        }
    }
}

public enum CacheCategory: String, Sendable, Codable, CaseIterable, Identifiable {
    case userCaches = "Caches do Usuário"
    case browserCaches = "Caches de Navegadores"
    case logs = "Logs de Aplicativos"
    case developerCaches = "Caches de Desenvolvimento"
    case temporaryFiles = "Arquivos Temporários"

    public var id: String { rawValue }

    public func localizedName(lang: AppLanguage) -> String {
        switch self {
        case .userCaches: return L10n.t("caches.cat.userCaches", lang: lang)
        case .browserCaches: return L10n.t("caches.cat.browserCaches", lang: lang)
        case .logs: return L10n.t("caches.cat.logs", lang: lang)
        case .developerCaches: return L10n.t("caches.cat.developerCaches", lang: lang)
        case .temporaryFiles: return L10n.t("caches.cat.temporaryFiles", lang: lang)
        }
    }

    public var systemImage: String {
        switch self {
        case .userCaches: return "folder.badge.gearshape"
        case .browserCaches: return "globe"
        case .logs: return "doc.text.magnifyingglass"
        case .developerCaches: return "hammer"
        case .temporaryFiles: return "clock.arrow.circlepath"
        }
    }
}

public struct CacheItem: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let name: String
    public let url: URL
    public let size: Int64
    public let category: CacheCategory
    public let safety: SafetyLevel
    public let detail: String

    public init(
        id: UUID = UUID(),
        name: String,
        url: URL,
        size: Int64,
        category: CacheCategory,
        safety: SafetyLevel,
        detail: String
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.size = size
        self.category = category
        self.safety = safety
        self.detail = detail
    }
}

public struct AssociatedFile: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let url: URL
    public let kind: String
    public let size: Int64

    public init(id: UUID = UUID(), url: URL, kind: String, size: Int64) {
        self.id = id
        self.url = url
        self.kind = kind
        self.size = size
    }
}

public struct InstalledApp: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let name: String
    public let bundleIdentifier: String?
    public let version: String?
    public let url: URL
    public let appSize: Int64
    public let associatedFiles: [AssociatedFile]
    public let lastUsedDate: Date?
    public let isSystemApp: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        bundleIdentifier: String?,
        version: String?,
        url: URL,
        appSize: Int64,
        associatedFiles: [AssociatedFile],
        lastUsedDate: Date?,
        isSystemApp: Bool
    ) {
        self.id = id
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.version = version
        self.url = url
        self.appSize = appSize
        self.associatedFiles = associatedFiles
        self.lastUsedDate = lastUsedDate
        self.isSystemApp = isSystemApp
    }

    public var totalSize: Int64 {
        appSize + associatedFiles.reduce(0) { $0 + $1.size }
    }

    public var allRemovableURLs: [URL] {
        [url] + associatedFiles.map(\.url)
    }

    public func isUnused(forDays days: Int, referenceDate: Date = Date()) -> Bool {
        guard let lastUsedDate else { return true }
        guard let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: referenceDate) else {
            return false
        }
        return lastUsedDate < cutoff
    }
}

public enum LeftoverConfidence: String, Sendable, Codable {
    case high
    case medium

    public var label: String {
        localizedLabel(lang: .portuguese)
    }

    public func localizedLabel(lang: AppLanguage) -> String {
        switch self {
        case .high: return L10n.t("badge.highConfidence", lang: lang)
        case .medium: return L10n.t("badge.review", lang: lang)
        }
    }

    public func localizedDescription(lang: AppLanguage) -> String {
        switch self {
        case .high: return L10n.t("badge.highConfidence.desc", lang: lang)
        case .medium: return L10n.t("badge.review.desc", lang: lang)
        }
    }
}

public struct LeftoverItem: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let name: String
    public let inferredAppName: String
    public let url: URL
    public let locationKind: String
    public let size: Int64
    public let confidence: LeftoverConfidence

    public init(
        id: UUID = UUID(),
        name: String,
        inferredAppName: String,
        url: URL,
        locationKind: String,
        size: Int64,
        confidence: LeftoverConfidence
    ) {
        self.id = id
        self.name = name
        self.inferredAppName = inferredAppName
        self.url = url
        self.locationKind = locationKind
        self.size = size
        self.confidence = confidence
    }
}

public enum DownloadCategory: String, Sendable, Codable, CaseIterable, Identifiable {
    case installer
    case largeFile
    case oldArchive

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .installer: return "shippingbox.fill"
        case .largeFile: return "externaldrive.fill.badge.exclamationmark"
        case .oldArchive: return "doc.zipper"
        }
    }

    public func localizedName(lang: AppLanguage) -> String {
        switch self {
        case .installer: return L10n.t("downloads.cat.installer", lang: lang)
        case .largeFile: return L10n.t("downloads.cat.largeFile", lang: lang)
        case .oldArchive: return L10n.t("downloads.cat.oldArchive", lang: lang)
        }
    }
}

public struct DownloadItem: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let name: String
    public let url: URL
    public let size: Int64
    public let category: DownloadCategory
    public let isLargeFile: Bool
    public let safety: SafetyLevel
    public let modifiedDate: Date?
    public let ageInDays: Int

    public init(
        id: UUID = UUID(),
        name: String,
        url: URL,
        size: Int64,
        category: DownloadCategory,
        isLargeFile: Bool,
        safety: SafetyLevel,
        modifiedDate: Date?,
        ageInDays: Int
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.size = size
        self.category = category
        self.isLargeFile = isLargeFile
        self.safety = safety
        self.modifiedDate = modifiedDate
        self.ageInDays = ageInDays
    }
}

public enum DevArtifactCategory: String, Sendable, Codable, CaseIterable, Identifiable {
    case agentWorktree
    case buildOutput
    case virtualEnv
    case toolCache
    case docker

    public var id: String { rawValue }

    public var systemImage: String {
        switch self {
        case .agentWorktree: return "arrow.triangle.branch"
        case .buildOutput: return "hammer.fill"
        case .virtualEnv: return "cube.box.fill"
        case .toolCache: return "tray.full.fill"
        case .docker: return "shippingbox.circle.fill"
        }
    }

    public func localizedName(lang: AppLanguage) -> String {
        switch self {
        case .agentWorktree: return L10n.t("dev.cat.agentWorktree", lang: lang)
        case .buildOutput: return L10n.t("dev.cat.buildOutput", lang: lang)
        case .virtualEnv: return L10n.t("dev.cat.virtualEnv", lang: lang)
        case .toolCache: return L10n.t("dev.cat.toolCache", lang: lang)
        case .docker: return L10n.t("dev.cat.docker", lang: lang)
        }
    }
}

public enum DockerCleanupTarget: Hashable, Sendable, Codable {
    case volume(name: String)
    case buildCache
    case danglingImage(id: String)
    case stoppedContainer(id: String)

    public var displayPath: String {
        switch self {
        case .volume(let name): return "docker://volume/\(name)"
        case .buildCache: return "docker://build-cache"
        case .danglingImage(let id): return "docker://image/\(id)"
        case .stoppedContainer(let id): return "docker://container/\(id)"
        }
    }
}

public struct DevArtifactItem: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let name: String
    public let projectName: String
    public let kindLabel: String
    public let url: URL
    public let size: Int64
    public let category: DevArtifactCategory
    public let safety: SafetyLevel
    public let modifiedDate: Date?
    public let ageInDays: Int
    public let dockerTarget: DockerCleanupTarget?

    public init(
        id: UUID = UUID(),
        name: String,
        projectName: String,
        kindLabel: String,
        url: URL,
        size: Int64,
        category: DevArtifactCategory,
        safety: SafetyLevel,
        modifiedDate: Date?,
        ageInDays: Int,
        dockerTarget: DockerCleanupTarget? = nil
    ) {
        self.id = id
        self.name = name
        self.projectName = projectName
        self.kindLabel = kindLabel
        self.url = url
        self.size = size
        self.category = category
        self.safety = safety
        self.modifiedDate = modifiedDate
        self.ageInDays = ageInDays
        self.dockerTarget = dockerTarget
    }
}

public struct DuplicateFile: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let url: URL
    public let size: Int64
    public let modificationDate: Date?

    public init(id: UUID = UUID(), url: URL, size: Int64, modificationDate: Date?) {
        self.id = id
        self.url = url
        self.size = size
        self.modificationDate = modificationDate
    }
}

public struct DuplicateGroup: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let sha256: String
    public let fileSize: Int64
    public let files: [DuplicateFile]

    public init(id: UUID = UUID(), sha256: String, fileSize: Int64, files: [DuplicateFile]) {
        self.id = id
        self.sha256 = sha256
        self.fileSize = fileSize
        self.files = files
    }

    public var reclaimableSize: Int64 {
        guard files.count > 1 else { return 0 }
        return fileSize * Int64(files.count - 1)
    }

    public var displayName: String {
        files.first?.url.lastPathComponent ?? "Arquivo duplicado"
    }
}

public struct DiskSpaceInfo: Sendable {
    public let totalBytes: Int64
    public let availableBytes: Int64
    public let usedBytes: Int64

    public init(totalBytes: Int64, availableBytes: Int64) {
        self.totalBytes = max(0, totalBytes)
        self.availableBytes = max(0, availableBytes)
        self.usedBytes = max(0, totalBytes - availableBytes)
    }

    public var usedFraction: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }
}

public struct DeletedItem: Identifiable, Sendable, Codable, Hashable {
    public let id: UUID
    public let url: URL
    public let size: Int64

    public init(id: UUID = UUID(), url: URL, size: Int64) {
        self.id = id
        self.url = url
        self.size = size
    }
}

public struct DeletionFailure: Identifiable, Sendable {
    public let id: UUID
    public let url: URL
    public let reason: String

    public init(id: UUID = UUID(), url: URL, reason: String) {
        self.id = id
        self.url = url
        self.reason = reason
    }
}

public struct DeletionReport: Sendable {
    public let deletedItems: [DeletedItem]
    public let freedBytes: Int64
    public let failures: [DeletionFailure]

    public var deletedURLs: [URL] {
        deletedItems.map(\.url)
    }

    public init(deletedItems: [DeletedItem], freedBytes: Int64, failures: [DeletionFailure]) {
        self.deletedItems = deletedItems
        self.freedBytes = freedBytes
        self.failures = failures
    }

    public init(deletedURLs: [URL], freedBytes: Int64, failures: [DeletionFailure]) {
        self.deletedItems = deletedURLs.map { DeletedItem(url: $0, size: 0) }
        self.freedBytes = freedBytes
        self.failures = failures
    }
}
