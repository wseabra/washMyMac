import Foundation

public struct DeletionEngine: Sendable {
    public let homeDirectory: URL

    public init(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.homeDirectory = homeDirectory.standardizedFileURL
    }

    /// Validates whether a target URL is safe to permanently delete.
    /// Blocks root directories, OS system paths, user home, and top-level user/library folders.
    public func validateTarget(_ url: URL) -> String? {
        let path = url.standardizedFileURL.path
        let home = homeDirectory.path

        if path.isEmpty || path == "/" {
            return "Caminho raiz protegido pelo sistema."
        }

        let forbiddenExactPaths: Set<String> = [
            "/",
            "/System",
            "/Library",
            "/Applications",
            "/Users",
            "/Volumes",
            "/bin",
            "/sbin",
            "/usr",
            "/etc",
            "/var",
            "/private",
            "/private/var",
            "/private/etc",
            home,
            home + "/Applications",
            home + "/Desktop",
            home + "/Documents",
            home + "/Downloads",
            home + "/Library",
            home + "/Library/Application Support",
            home + "/Library/Caches",
            home + "/Library/Containers",
            home + "/Library/Logs",
            home + "/Library/Preferences",
            home + "/Library/LaunchAgents",
            home + "/Library/WebKit",
            home + "/Library/HTTPStorages",
            home + "/Movies",
            home + "/Music",
            home + "/Pictures"
        ]

        if forbiddenExactPaths.contains(path) {
            return "Diretório protegido: não pode ser removido."
        }

        let forbiddenPrefixes = [
            "/System/",
            "/usr/",
            "/bin/",
            "/sbin/",
            "/private/etc/"
        ]

        if forbiddenPrefixes.contains(where: { path.hasPrefix($0) }) {
            return "Arquivo do sistema macOS (protegido contra exclusão)."
        }

        return nil
    }

    /// Permanently deletes the provided URLs after safety validation.
    public func permanentlyDelete(
        urls: [URL],
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> DeletionReport {
        let fm = FileManager.default
        var deleted: [DeletedItem] = []
        var failures: [DeletionFailure] = []
        var freedBytes: Int64 = 0
        var seen = Set<String>()

        for url in urls {
            if Task.isCancelled { break }
            let standardized = url.standardizedFileURL
            let path = standardized.path
            guard !seen.contains(path) else { continue }
            seen.insert(path)

            onProgress?("Removendo \(standardized.lastPathComponent)…")

            if let blockReason = validateTarget(standardized) {
                failures.append(DeletionFailure(url: standardized, reason: blockReason))
                continue
            }

            guard fm.fileExists(atPath: path) else {
                continue
            }

            let itemSize = FileSystemHelpers.exactSizeIncludingHidden(at: standardized, fileManager: fm)

            do {
                try fm.removeItem(at: standardized)
                deleted.append(DeletedItem(url: standardized, size: itemSize))
                freedBytes += itemSize
            } catch {
                failures.append(
                    DeletionFailure(
                        url: standardized,
                        reason: error.localizedDescription
                    )
                )
            }
        }

        return DeletionReport(
            deletedItems: deleted,
            freedBytes: freedBytes,
            failures: failures
        )
    }
}
