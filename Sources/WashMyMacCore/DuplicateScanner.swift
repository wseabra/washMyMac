import CryptoKit
import Foundation

public struct DuplicateScanner: Sendable {
    public let minimumFileSize: Int64
    public let excludedDirectoryNames: Set<String>
    public let excludedExtensions: Set<String>

    public init(
        minimumFileSize: Int64 = 1024,
        excludedDirectoryNames: Set<String> = [
            ".git", ".svn", ".hg", "node_modules", ".Trash", ".build", "DerivedData", "Library"
        ],
        excludedExtensions: Set<String> = [
            "app", "bundle", "framework", "kext", "plugin", "photoslibrary", "xcodeproj", "xcworkspace", "pkg"
        ]
    ) {
        self.minimumFileSize = max(1, minimumFileSize)
        self.excludedDirectoryNames = excludedDirectoryNames
        self.excludedExtensions = excludedExtensions
    }

    public static func defaultScanDirectories(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> [URL] {
        ["Downloads", "Desktop", "Documents", "Pictures"]
            .map { homeDirectory.appendingPathComponent($0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    public func scan(
        directories: [URL],
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> [DuplicateGroup] {
        // Stage 1: Group files by exact byte size
        onProgress?("Etapa 1/3: Agrupando arquivos por tamanho…")
        let sizeCandidates = collectCandidatesBySize(directories: directories)
        guard !sizeCandidates.isEmpty else { return [] }

        // Stage 2: Partial hash (first 4 KB + last 4 KB)
        onProgress?("Etapa 2/3: Comparação rápida de cabeçalho e final…")
        var byPartialHash: [String: [DuplicateFile]] = [:]

        for bucket in sizeCandidates {
            if Task.isCancelled { return [] }
            for file in bucket {
                if Task.isCancelled { return [] }
                if let partial = partialHash(for: file.url, fileSize: file.size) {
                    let key = "\(file.size):\(partial)"
                    byPartialHash[key, default: []].append(file)
                }
            }
        }

        let partialCandidates = byPartialHash.values.filter { $0.count > 1 }
        guard !partialCandidates.isEmpty else { return [] }

        // Stage 3: Full streaming SHA-256 hash
        onProgress?("Etapa 3/3: Verificando hash SHA-256 completo…")
        var byFullHash: [String: [DuplicateFile]] = [:]

        for bucket in partialCandidates {
            if Task.isCancelled { return [] }
            for file in bucket {
                if Task.isCancelled { return [] }
                if let full = fullSHA256(for: file.url) {
                    byFullHash[full, default: []].append(file)
                }
            }
        }

        var groups: [DuplicateGroup] = []
        for (hash, files) in byFullHash where files.count > 1 {
            let sortedFiles = files.sorted { lhs, rhs in
                let lDate = lhs.modificationDate ?? .distantPast
                let rDate = rhs.modificationDate ?? .distantPast
                if lDate != rDate {
                    return lDate < rDate
                }
                return lhs.url.path < rhs.url.path
            }
            if let size = sortedFiles.first?.size {
                groups.append(
                    DuplicateGroup(
                        sha256: hash,
                        fileSize: size,
                        files: sortedFiles
                    )
                )
            }
        }

        return groups.sorted { $0.reclaimableSize > $1.reclaimableSize }
    }

    private func collectCandidatesBySize(directories: [URL]) -> [[DuplicateFile]] {
        let fm = FileManager.default
        let keys: [URLResourceKey] = [
            .isRegularFileKey,
            .isDirectoryKey,
            .isSymbolicLinkKey,
            .fileSizeKey,
            .contentModificationDateKey
        ]

        var bySize: [Int64: [DuplicateFile]] = [:]
        var seenPaths = Set<String>()

        for root in directories {
            if Task.isCancelled { return [] }
            guard fm.fileExists(atPath: root.path) else { continue }

            guard let enumerator = fm.enumerator(
                at: root,
                includingPropertiesForKeys: keys,
                options: [.skipsHiddenFiles, .skipsPackageDescendants],
                errorHandler: { _, _ in true }
            ) else { continue }

            for case let fileURL as URL in enumerator {
                if Task.isCancelled { return [] }
                guard let rv = try? fileURL.resourceValues(forKeys: Set(keys)) else { continue }

                if rv.isSymbolicLink == true {
                    continue
                }

                if rv.isDirectory == true {
                    let name = fileURL.lastPathComponent
                    let ext = fileURL.pathExtension.lowercased()
                    if excludedDirectoryNames.contains(name) || excludedExtensions.contains(ext) {
                        enumerator.skipDescendants()
                    }
                    continue
                }

                guard rv.isRegularFile == true else { continue }
                let fileSize = Int64(rv.fileSize ?? 0)
                guard fileSize >= minimumFileSize else { continue }

                let path = fileURL.standardizedFileURL.path
                guard !seenPaths.contains(path) else { continue }
                seenPaths.insert(path)

                bySize[fileSize, default: []].append(
                    DuplicateFile(
                        url: fileURL,
                        size: fileSize,
                        modificationDate: rv.contentModificationDate
                    )
                )
            }
        }

        return bySize.values.filter { $0.count > 1 }
    }

    private func partialHash(for url: URL, fileSize: Int64) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }

        let sampleSize = 4096
        var hasher = SHA256()

        if let head = try? handle.read(upToCount: sampleSize) {
            hasher.update(data: head)
        } else {
            return nil
        }

        if fileSize > Int64(sampleSize) {
            let tailOffset = UInt64(max(0, fileSize - Int64(sampleSize)))
            do {
                try handle.seek(toOffset: tailOffset)
                if let tail = try handle.read(upToCount: sampleSize) {
                    hasher.update(data: tail)
                }
            } catch {
                return nil
            }
        }

        let digest = hasher.finalize()
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func fullSHA256(for url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }

        var hasher = SHA256()
        let chunkSize = 65_536

        while true {
            do {
                guard let chunk = try handle.read(upToCount: chunkSize), !chunk.isEmpty else {
                    break
                }
                hasher.update(data: chunk)
            } catch {
                return nil
            }
        }

        let digest = hasher.finalize()
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
