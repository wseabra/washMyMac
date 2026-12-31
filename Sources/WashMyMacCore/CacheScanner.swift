import Foundation

public struct CacheScanner: Sendable {
    public let homeDirectory: URL
    public let includeDeveloperCaches: Bool
    public let minimumItemBytes: Int64

    private static let excludedUserCacheNames: Set<String> = [
        "cloudkit",
        "com.apple.homekit",
        "com.apple.accountsd",
        "com.apple.icloud.fmfd",
        "com.apple.bird",
        "familycircle",
        "passkit",
        "geoServices".lowercased()
    ]

    public init(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        includeDeveloperCaches: Bool = true,
        minimumItemBytes: Int64 = 1024
    ) {
        self.homeDirectory = homeDirectory
        self.includeDeveloperCaches = includeDeveloperCaches
        self.minimumItemBytes = minimumItemBytes
    }

    public func scan(
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> [CacheItem] {
        let fm = FileManager.default
        var results: [CacheItem] = []
        var seenPaths = Set<String>()

        func addItem(
            name: String,
            url: URL,
            category: CacheCategory,
            safety: SafetyLevel,
            detail: String
        ) {
            let standardized = url.standardizedFileURL.path
            guard !seenPaths.contains(standardized) else { return }
            guard fm.fileExists(atPath: standardized) else { return }

            let size = FileSystemHelpers.exactSizeIncludingHidden(at: url, fileManager: fm)
            guard size >= minimumItemBytes else { return }

            seenPaths.insert(standardized)
            results.append(
                CacheItem(
                    name: name,
                    url: url,
                    size: size,
                    category: category,
                    safety: safety,
                    detail: detail
                )
            )
        }

        // 1. Browser caches (explicit safe cache subdirectories only — never cookies/profiles)
        onProgress?("Verificando caches de navegadores…")
        let browserTargets: [(name: String, relativePath: String, detail: String)] = [
            ("Google Chrome Cache", "Library/Caches/Google/Chrome", "Cache de páginas e mídia do Chrome"),
            ("Brave Browser Cache", "Library/Caches/BraveSoftware/Brave-Browser", "Cache de páginas do Brave"),
            ("Microsoft Edge Cache", "Library/Caches/Microsoft Edge", "Cache de páginas do Edge"),
            ("Arc Browser Cache", "Library/Caches/company.thebrowser.Browser", "Cache de navegação do Arc"),
            ("Firefox Cache", "Library/Caches/Firefox", "Cache de páginas do Firefox"),
            ("Safari Cache", "Library/Caches/com.apple.Safari", "Cache de navegação do Safari")
        ]
        for target in browserTargets {
            if Task.isCancelled { return results }
            let url = homeDirectory.appendingPathComponent(target.relativePath)
            addItem(
                name: target.name,
                url: url,
                category: .browserCaches,
                safety: .safe,
                detail: target.detail
            )
        }

        // 2. Developer caches (optional)
        if includeDeveloperCaches {
            onProgress?("Verificando caches de desenvolvimento…")
            let devTargets: [(name: String, relativePath: String, safety: SafetyLevel, detail: String)] = [
                ("Xcode DerivedData", "Library/Developer/Xcode/DerivedData", .safe, "Artefatos intermediários de compilação do Xcode"),
                ("Xcode Caches", "Library/Caches/com.apple.dt.Xcode", .safe, "Cache interno do Xcode"),
                ("SwiftPM Cache", "Library/Caches/org.swift.swiftpm", .safe, "Cache de pacotes Swift Package Manager"),
                ("Homebrew Cache", "Library/Caches/Homebrew", .safe, "Pacotes baixados pelo Homebrew"),
                ("CocoaPods Cache", "Library/Caches/CocoaPods", .safe, "Cache local de pods"),
                ("npm Cache", ".npm/_cacache", .safe, "Cache de pacotes npm"),
                ("Yarn Cache", "Library/Caches/Yarn", .safe, "Cache de pacotes Yarn"),
                ("Gradle Cache", ".gradle/caches", .caution, "Cache de builds Gradle (será baixado novamente se usado)"),
                ("Cargo Registry Cache", ".cargo/registry/cache", .caution, "Crates Rust baixados em cache")
            ]
            for target in devTargets {
                if Task.isCancelled { return results }
                let url = homeDirectory.appendingPathComponent(target.relativePath)
                addItem(
                    name: target.name,
                    url: url,
                    category: .developerCaches,
                    safety: target.safety,
                    detail: target.detail
                )
            }
        }

        // 3. User Caches (~/Library/Caches)
        onProgress?("Verificando ~/Library/Caches…")
        let userCachesURL = homeDirectory.appendingPathComponent("Library/Caches")
        if let entries = try? fm.contentsOfDirectory(
            at: userCachesURL,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles]
        ) {
            for entry in entries {
                if Task.isCancelled { return results }
                let lowerName = entry.lastPathComponent.lowercased()
                if Self.excludedUserCacheNames.contains(lowerName) {
                    continue
                }
                // Skip if a child inside this folder was already added (e.g., Google/Chrome)
                let entryPath = entry.standardizedFileURL.path
                if seenPaths.contains(where: { $0 == entryPath || $0.hasPrefix(entryPath + "/") }) {
                    continue
                }
                let isApple = lowerName.hasPrefix("com.apple.")
                addItem(
                    name: entry.lastPathComponent,
                    url: entry,
                    category: .userCaches,
                    safety: isApple ? .caution : .safe,
                    detail: isApple ? "Cache de serviço Apple/macOS" : "Cache de aplicativo do usuário"
                )
            }
        }

        // 4. User Logs (~/Library/Logs)
        onProgress?("Verificando logs de aplicativos…")
        let userLogsURL = homeDirectory.appendingPathComponent("Library/Logs")
        if let entries = try? fm.contentsOfDirectory(
            at: userLogsURL,
            includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
            options: [.skipsHiddenFiles]
        ) {
            for entry in entries {
                if Task.isCancelled { return results }
                addItem(
                    name: entry.lastPathComponent,
                    url: entry,
                    category: .logs,
                    safety: .safe,
                    detail: "Arquivos de log em ~/Library/Logs"
                )
            }
        }

        // 5. User temporary files (~/Library/Application Support/CrashReporter, etc.)
        onProgress?("Verificando arquivos temporários e relatórios de falha…")
        let tempTargets: [(name: String, relativePath: String, detail: String)] = [
            ("Relatórios de Falha (DiagnosticReports)", "Library/Logs/DiagnosticReports", "Crash logs antigos de aplicativos"),
            ("Saved Application State", "Library/Saved Application State", "Estados de janelas salvos de aplicativos")
        ]
        for target in tempTargets {
            if Task.isCancelled { return results }
            let url = homeDirectory.appendingPathComponent(target.relativePath)
            addItem(
                name: target.name,
                url: url,
                category: .temporaryFiles,
                safety: .safe,
                detail: target.detail
            )
        }

        return results.sorted { $0.size > $1.size }
    }
}
