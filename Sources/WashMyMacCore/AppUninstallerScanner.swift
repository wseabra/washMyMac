import CoreServices
import Foundation

public struct AppUninstallerScanner: Sendable {
    public let applicationDirectories: [URL]
    public let homeDirectory: URL

    public init(
        applicationDirectories: [URL]? = nil,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) {
        self.homeDirectory = homeDirectory
        self.applicationDirectories = applicationDirectories ?? [
            URL(fileURLWithPath: "/Applications"),
            homeDirectory.appendingPathComponent("Applications")
        ]
    }

    public func scan(
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> [InstalledApp] {
        let fm = FileManager.default
        let libraryIndex = indexUserLibrary(fileManager: fm)
        var apps: [InstalledApp] = []
        var seenPaths = Set<String>()

        for dir in applicationDirectories {
            guard fm.fileExists(atPath: dir.path) else { continue }
            guard let contents = try? fm.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey, .contentAccessDateKey, .contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for itemURL in contents {
                if Task.isCancelled { return apps }
                guard itemURL.pathExtension.lowercased() == "app" else { continue }
                let standardized = itemURL.standardizedFileURL.path
                guard !seenPaths.contains(standardized) else { continue }
                seenPaths.insert(standardized)

                let metadata = readBundleMetadata(at: itemURL)
                onProgress?("Analisando \(metadata.name)…")

                let appSize = FileSystemHelpers.exactSizeIncludingHidden(at: itemURL, fileManager: fm)
                let lastUsed = resolveLastUsedDate(for: itemURL)
                let associated = findAssociatedFiles(
                    appName: metadata.name,
                    bundleIdentifier: metadata.bundleIdentifier,
                    libraryIndex: libraryIndex,
                    fileManager: fm
                )
                let isSystem = standardized.hasPrefix("/System/")
                    || (metadata.bundleIdentifier?.lowercased().hasPrefix("com.apple.") ?? false)

                apps.append(
                    InstalledApp(
                        name: metadata.name,
                        bundleIdentifier: metadata.bundleIdentifier,
                        version: metadata.version,
                        url: itemURL,
                        appSize: appSize,
                        associatedFiles: associated,
                        lastUsedDate: lastUsed,
                        isSystemApp: isSystem
                    )
                )
            }
        }

        return apps.sorted { $0.totalSize > $1.totalSize }
    }

    private struct BundleMetadata {
        let name: String
        let bundleIdentifier: String?
        let version: String?
    }

    private func readBundleMetadata(at appURL: URL) -> BundleMetadata {
        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")
        let fallbackName = appURL.deletingPathExtension().lastPathComponent
        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            return BundleMetadata(name: fallbackName, bundleIdentifier: nil, version: nil)
        }

        let displayName = (plist["CFBundleDisplayName"] as? String)
            ?? (plist["CFBundleName"] as? String)
            ?? fallbackName
        let bundleID = plist["CFBundleIdentifier"] as? String
        let version = (plist["CFBundleShortVersionString"] as? String)
            ?? (plist["CFBundleVersion"] as? String)

        return BundleMetadata(name: displayName, bundleIdentifier: bundleID, version: version)
    }

    private func resolveLastUsedDate(for appURL: URL) -> Date? {
        if let mdItem = MDItemCreateWithURL(kCFAllocatorDefault, appURL as CFURL),
           let rawDate = MDItemCopyAttribute(mdItem, kMDItemLastUsedDate) as? Date {
            return rawDate
        }
        if let values = try? appURL.resourceValues(forKeys: [.contentAccessDateKey]) {
            return values.contentAccessDate
        }
        return nil
    }

    private struct LibraryEntry {
        let url: URL
        let name: String
        let lowerName: String
        let normalizedName: String
        let kind: String
    }

    private func indexUserLibrary(fileManager: FileManager) -> [LibraryEntry] {
        let locations: [(relativePath: String, kind: String)] = [
            ("Library/Application Support", "Application Support"),
            ("Library/Caches", "Cache"),
            ("Library/Preferences", "Preferências"),
            ("Library/Containers", "Container"),
            ("Library/Saved Application State", "Estado Salvo"),
            ("Library/Logs", "Logs"),
            ("Library/HTTPStorages", "HTTP Storage"),
            ("Library/WebKit", "WebKit"),
            ("Library/LaunchAgents", "LaunchAgent")
        ]

        var entries: [LibraryEntry] = []
        for location in locations {
            let dirURL = homeDirectory.appendingPathComponent(location.relativePath)
            guard let items = try? fileManager.contentsOfDirectory(
                at: dirURL,
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else { continue }

            for item in items {
                let name = item.lastPathComponent
                entries.append(
                    LibraryEntry(
                        url: item,
                        name: name,
                        lowerName: name.lowercased(),
                        normalizedName: FileSystemHelpers.normalizedToken(name),
                        kind: location.kind
                    )
                )
            }
        }
        return entries
    }

    private func findAssociatedFiles(
        appName: String,
        bundleIdentifier: String?,
        libraryIndex: [LibraryEntry],
        fileManager: FileManager
    ) -> [AssociatedFile] {
        let normalizedAppName = FileSystemHelpers.normalizedToken(appName)
        let lowerBundleID = bundleIdentifier?.lowercased()
        let bundleTail = lowerBundleID?.split(separator: ".").last.map(String.init)

        var matched: [AssociatedFile] = []
        var seen = Set<String>()

        for entry in libraryIndex {
            var isMatch = false

            if let bid = lowerBundleID, !bid.isEmpty {
                if entry.lowerName == bid
                    || entry.lowerName == "\(bid).plist"
                    || entry.lowerName == "\(bid).savedstate"
                    || entry.lowerName.hasPrefix("\(bid).") {
                    isMatch = true
                }
            }

            if !isMatch, normalizedAppName.count >= 4 {
                if entry.normalizedName == normalizedAppName {
                    isMatch = true
                }
            }

            if !isMatch, let tail = bundleTail, tail.count >= 5, entry.normalizedName == tail {
                isMatch = true
            }

            guard isMatch else { continue }
            let path = entry.url.standardizedFileURL.path
            guard !seen.contains(path) else { continue }
            seen.insert(path)

            let size = FileSystemHelpers.exactSizeIncludingHidden(at: entry.url, fileManager: fileManager)
            matched.append(
                AssociatedFile(
                    url: entry.url,
                    kind: entry.kind,
                    size: size
                )
            )
        }

        return matched.sorted { $0.size > $1.size }
    }
}
