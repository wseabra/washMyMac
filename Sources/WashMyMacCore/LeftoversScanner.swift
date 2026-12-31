import Foundation

public struct LeftoversScanner: Sendable {
    public let homeDirectory: URL
    public let installedAppDirectories: [URL]
    public let minimumItemBytes: Int64

    /// System & essential macOS directories/prefixes that must NEVER be flagged as leftovers.
    private static let protectedNames: Set<String> = [
        "addressbook", "animoji", "apptrackingtransparency", "askpermission",
        "assistant", "biomes", "bird", "caches", "callhistorydb", "callhistorytransactions",
        "cef", "clouddocs", "cloudkit", "contacts", "coredata", "coreduet",
        "corefollowup", "corespeech", "crashreporter", "dfr", "differentialprivacy",
        "diskimages", "dock", "familycircle", "fileprovider", "findmy", "fontcollections",
        "gamecenter", "geoservices", "group containers", "homekit", "icloud", "identityservices",
        "imcore", "intents", "keychains", "knowledge", "launchservices", "locationd",
        "loginwindow", "mail", "maps", "mediaanalysis", "messages", "metadata",
        "mobilesync", "networkextension", "notes", "notifications", "passkit",
        "personalizationportrait", "photos", "preferences", "preview", "proactiveeventtracker",
        "quicklook", "reminders", "routined", "safari", "screentime", "security",
        "sharing", "siri", "siritts", "spotlight", "stagedframeworks", "suggestions",
        "syncservices", "system", "tcc", "tips", "trial", "ubiquity", "userdefaults",
        "voice", "voicetrigger", "weather", "webkit", "windowserver", "byhost",
        "pbs", "loginwindow.plist", ".globalpreferences.plist", "mobilemeaccounts.plist",
        "contextstoreagent", "controlcenter", "diagnosticreports", "homebrew", "swiftpm",
        "pip", "npm", "yarn", "pnpm", "cargo", "rustup", "cocoapods", "gradle", "maven",
        "google", "mozilla", "microsoft", "adobe", "jetbrains", "apple"
    ]

    private static let protectedPrefixes: [String] = [
        "com.apple.",
        "apple.",
        "group.com.apple.",
        "system.",
        "org.macosforge.",
        "com.washmymac."
    ]

    private static let reverseDNSPrefixes: [String] = [
        "com.", "org.", "net.", "io.", "app.", "dev.", "me.", "co.", "ai.", "uk.", "de.", "br.", "fr.", "jp."
    ]

    public init(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        installedAppDirectories: [URL]? = nil,
        minimumItemBytes: Int64 = 1
    ) {
        self.homeDirectory = homeDirectory
        self.installedAppDirectories = installedAppDirectories ?? [
            URL(fileURLWithPath: "/Applications"),
            homeDirectory.appendingPathComponent("Applications"),
            URL(fileURLWithPath: "/System/Applications"),
            URL(fileURLWithPath: "/System/Applications/Utilities"),
            URL(fileURLWithPath: "/System/Library/CoreServices")
        ]
        self.minimumItemBytes = minimumItemBytes
    }

    public func scan(
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> [LeftoverItem] {
        let fm = FileManager.default
        onProgress?("Catalogando aplicativos instalados…")
        let installed = collectInstalledIdentifiers(fileManager: fm)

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

        var results: [LeftoverItem] = []

        for location in locations {
            if Task.isCancelled { return results }
            onProgress?("Verificando restos em \(location.kind)…")

            let dirURL = homeDirectory.appendingPathComponent(location.relativePath)
            guard let items = try? fm.contentsOfDirectory(
                at: dirURL,
                includingPropertiesForKeys: [.isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for item in items {
                if Task.isCancelled { return results }

                if let rv = try? item.resourceValues(forKeys: [.isSymbolicLinkKey]),
                   rv.isSymbolicLink == true {
                    continue
                }

                let name = item.lastPathComponent
                let lower = name.lowercased()

                if isProtected(lowerName: lower) {
                    continue
                }

                if matchesInstalledApp(name: name, lowerName: lower, installed: installed) {
                    continue
                }

                let size = FileSystemHelpers.exactSizeIncludingHidden(at: item, fileManager: fm)
                guard size >= minimumItemBytes else { continue }

                let looksReverseDNS = Self.reverseDNSPrefixes.contains { lower.hasPrefix($0) }
                let isSavedState = lower.hasSuffix(".savedstate")
                let confidence: LeftoverConfidence = (looksReverseDNS || isSavedState) ? .high : .medium

                results.append(
                    LeftoverItem(
                        name: name,
                        inferredAppName: inferDisplayName(from: name),
                        url: item,
                        locationKind: location.kind,
                        size: size,
                        confidence: confidence
                    )
                )
            }
        }

        return results.sorted { lhs, rhs in
            if lhs.confidence != rhs.confidence {
                return lhs.confidence == .high
            }
            return lhs.size > rhs.size
        }
    }

    private struct InstalledIndex {
        var bundleIDs: Set<String> = []
        var bundlePrefixes: Set<String> = []
        var normalizedNames: Set<String> = []
    }

    private func collectInstalledIdentifiers(fileManager: FileManager) -> InstalledIndex {
        var index = InstalledIndex()

        for dir in installedAppDirectories {
            guard fileManager.fileExists(atPath: dir.path) else { continue }
            guard let entries = try? fileManager.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for entry in entries {
                if entry.pathExtension.lowercased() == "app" {
                    registerAppBundle(at: entry, into: &index)
                } else {
                    // Also check 1 level deep (e.g., /Applications/Utilities/Foo.app)
                    if let subEntries = try? fileManager.contentsOfDirectory(
                        at: entry,
                        includingPropertiesForKeys: nil,
                        options: [.skipsHiddenFiles]
                    ) {
                        for sub in subEntries where sub.pathExtension.lowercased() == "app" {
                            registerAppBundle(at: sub, into: &index)
                        }
                    }
                }
            }
        }

        return index
    }

    private func registerAppBundle(at appURL: URL, into index: inout InstalledIndex) {
        let folderName = appURL.deletingPathExtension().lastPathComponent
        let normFolder = FileSystemHelpers.normalizedToken(folderName)
        if !normFolder.isEmpty {
            index.normalizedNames.insert(normFolder)
        }

        let plistURL = appURL.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            return
        }

        if let bid = (plist["CFBundleIdentifier"] as? String)?.lowercased(), !bid.isEmpty {
            index.bundleIDs.insert(bid)
            let parts = bid.split(separator: ".")
            if parts.count >= 2 {
                index.bundlePrefixes.insert("\(parts[0]).\(parts[1])")
            }
            if let last = parts.last, last.count >= 3 {
                index.normalizedNames.insert(FileSystemHelpers.normalizedToken(String(last)))
            }
        }

        for key in ["CFBundleDisplayName", "CFBundleName", "CFBundleExecutable"] {
            if let str = plist[key] as? String {
                let norm = FileSystemHelpers.normalizedToken(str)
                if !norm.isEmpty {
                    index.normalizedNames.insert(norm)
                }
            }
        }
    }

    private func isProtected(lowerName: String) -> Bool {
        if Self.protectedPrefixes.contains(where: { lowerName.hasPrefix($0) }) {
            return true
        }
        let stripped = lowerName
            .replacingOccurrences(of: ".plist", with: "")
            .replacingOccurrences(of: ".savedstate", with: "")
        if Self.protectedNames.contains(lowerName) || Self.protectedNames.contains(stripped) {
            return true
        }
        // Skip generic Apple / macOS system preference files without vendor domain
        if lowerName.hasSuffix(".plist") && !lowerName.contains(".") {
            return true
        }
        return false
    }

    private func matchesInstalledApp(name: String, lowerName: String, installed: InstalledIndex) -> Bool {
        let stripped = lowerName
            .replacingOccurrences(of: ".plist", with: "")
            .replacingOccurrences(of: ".savedstate", with: "")

        if installed.bundleIDs.contains(stripped) {
            return true
        }

        for bid in installed.bundleIDs {
            if stripped.hasPrefix(bid + ".") || bid.hasPrefix(stripped + ".") {
                return true
            }
        }

        let parts = stripped.split(separator: ".")
        if parts.count >= 2 {
            let vendorPrefix = "\(parts[0]).\(parts[1])"
            if installed.bundlePrefixes.contains(vendorPrefix) {
                return true
            }
        }

        let norm = FileSystemHelpers.normalizedToken(name)
        if !norm.isEmpty && installed.normalizedNames.contains(norm) {
            return true
        }

        if let tail = parts.last {
            let normTail = FileSystemHelpers.normalizedToken(String(tail))
            if normTail.count >= 4 && installed.normalizedNames.contains(normTail) {
                return true
            }
        }

        return false
    }

    private func inferDisplayName(from rawName: String) -> String {
        let cleaned = rawName
            .replacingOccurrences(of: ".savedState", with: "", options: .caseInsensitive)
            .replacingOccurrences(of: ".plist", with: "", options: .caseInsensitive)

        let parts = cleaned.split(separator: ".")
        if parts.count >= 3,
           Self.reverseDNSPrefixes.contains(where: { cleaned.lowercased().hasPrefix($0) }) {
            return String(parts.last ?? Substring(cleaned))
        }
        return cleaned
    }
}
