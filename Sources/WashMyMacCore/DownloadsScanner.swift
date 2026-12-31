import Foundation

public struct DownloadsScanner: Sendable {
    public let downloadsDirectory: URL
    public let largeFileThresholdBytes: Int64
    public let oldArchiveDaysThreshold: Int
    public let referenceDate: Date

    private static let installerExtensions: Set<String> = [
        "dmg", "pkg", "mpkg", "iso", "xip", "app", "exe", "msi", "deb", "rpm"
    ]

    private static let archiveExtensions: Set<String> = [
        "zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz", "tbz2"
    ]

    public init(
        downloadsDirectory: URL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads"),
        largeFileThresholdBytes: Int64 = 100 * 1024 * 1024, // 100 MB
        oldArchiveDaysThreshold: Int = 30,
        referenceDate: Date = Date()
    ) {
        self.downloadsDirectory = downloadsDirectory
        self.largeFileThresholdBytes = max(1, largeFileThresholdBytes)
        self.oldArchiveDaysThreshold = max(0, oldArchiveDaysThreshold)
        self.referenceDate = referenceDate
    }

    public func scan(
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> [DownloadItem] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: downloadsDirectory.path) else { return [] }

        onProgress?("Analisando ~/Downloads…")

        let keys: [URLResourceKey] = [
            .isSymbolicLinkKey,
            .contentModificationDateKey,
            .addedToDirectoryDateKey,
            .creationDateKey
        ]

        guard let entries = try? fm.contentsOfDirectory(
            at: downloadsDirectory,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var results: [DownloadItem] = []

        for entry in entries {
            if Task.isCancelled { return results }

            let rv = try? entry.resourceValues(forKeys: Set(keys))
            if rv?.isSymbolicLink == true {
                continue
            }

            let ext = entry.pathExtension.lowercased()
            let size = FileSystemHelpers.exactSizeIncludingHidden(at: entry, fileManager: fm)
            guard size > 0 else { continue }

            let date = rv?.contentModificationDate ?? rv?.addedToDirectoryDate ?? rv?.creationDate
            let ageInDays: Int
            if let date {
                let diff = Calendar.current.dateComponents([.day], from: date, to: referenceDate).day ?? 0
                ageInDays = max(0, diff)
            } else {
                ageInDays = 0
            }

            let isInstaller = Self.installerExtensions.contains(ext)
            let isArchive = Self.archiveExtensions.contains(ext)
            let isLarge = size >= largeFileThresholdBytes

            if isInstaller {
                results.append(
                    DownloadItem(
                        name: entry.lastPathComponent,
                        url: entry,
                        size: size,
                        category: .installer,
                        isLargeFile: isLarge,
                        safety: .safe,
                        modifiedDate: date,
                        ageInDays: ageInDays
                    )
                )
            } else if isArchive && (ageInDays >= oldArchiveDaysThreshold || isLarge) {
                results.append(
                    DownloadItem(
                        name: entry.lastPathComponent,
                        url: entry,
                        size: size,
                        category: .oldArchive,
                        isLargeFile: isLarge,
                        safety: ageInDays >= oldArchiveDaysThreshold ? .safe : .caution,
                        modifiedDate: date,
                        ageInDays: ageInDays
                    )
                )
            } else if isLarge {
                results.append(
                    DownloadItem(
                        name: entry.lastPathComponent,
                        url: entry,
                        size: size,
                        category: .largeFile,
                        isLargeFile: true,
                        safety: .caution,
                        modifiedDate: date,
                        ageInDays: ageInDays
                    )
                )
            }
        }

        return results.sorted { $0.size > $1.size }
    }
}
