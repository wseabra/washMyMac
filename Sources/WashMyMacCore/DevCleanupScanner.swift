import Foundation

public struct DevCleanupScanner: Sendable {
    public let homeDirectory: URL
    public let projectDirectories: [URL]
    public let minimumItemBytes: Int64
    public let maxSearchDepth: Int
    public let includeDocker: Bool
    public let referenceDate: Date

    private static let buildDirKinds: [String: String] = [
        "node_modules": "Node.js Dependencies",
        ".build": "SwiftPM Build",
        "DerivedData": "Xcode DerivedData",
        ".next": "Next.js Build",
        ".nuxt": "Nuxt Build",
        ".svelte-kit": "SvelteKit Build",
        ".turbo": "Turborepo Cache",
        ".parcel-cache": "Parcel Cache",
        ".gradle": "Gradle Build",
        ".dart_tool": "Dart / Flutter Build",
        ".pytest_cache": "Pytest Cache",
        ".mypy_cache": "Mypy Cache",
        ".ruff_cache": "Ruff Cache",
        "__pycache__": "Python Bytecode"
    ]

    private static let virtualEnvDirNames: Set<String> = [
        ".venv", "venv", ".virtualenv", "virtualenv"
    ]

    private static let skippedTraversalDirs: Set<String> = [
        ".git", ".svn", ".hg", "Library", ".Trash", "Applications", "Pictures", "Music", "Movies"
    ]

    public static func defaultProjectDirectories(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> [URL] {
        ["repos", "Projects", "Developer", "Code", "src", "workspace", "Documents/Projects"]
            .map { homeDirectory.appendingPathComponent($0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    public init(
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser,
        projectDirectories: [URL]? = nil,
        minimumItemBytes: Int64 = 1024 * 1024, // 1 MB default
        maxSearchDepth: Int = 5,
        includeDocker: Bool = true,
        referenceDate: Date = Date()
    ) {
        self.homeDirectory = homeDirectory
        self.projectDirectories = projectDirectories ?? Self.defaultProjectDirectories(homeDirectory: homeDirectory)
        self.minimumItemBytes = max(1, minimumItemBytes)
        self.maxSearchDepth = max(1, maxSearchDepth)
        self.includeDocker = includeDocker
        self.referenceDate = referenceDate
    }

    public func scan(
        onProgress: (@Sendable (String) -> Void)? = nil
    ) async -> [DevArtifactItem] {
        let fm = FileManager.default
        var results: [DevArtifactItem] = []
        var seenPaths = Set<String>()

        func appendItem(
            name: String,
            projectName: String,
            kindLabel: String,
            url: URL,
            category: DevArtifactCategory,
            safety: SafetyLevel
        ) {
            let standardized = url.standardizedFileURL.path
            guard !seenPaths.contains(standardized) else { return }
            guard fm.fileExists(atPath: standardized) else { return }

            let size = FileSystemHelpers.exactSizeIncludingHidden(at: url, fileManager: fm)
            guard size >= minimumItemBytes else { return }

            let rv = try? url.resourceValues(forKeys: [.contentModificationDateKey])
            let modDate = rv?.contentModificationDate
            let ageDays: Int
            if let modDate {
                ageDays = max(0, Calendar.current.dateComponents([.day], from: modDate, to: referenceDate).day ?? 0)
            } else {
                ageDays = 0
            }

            seenPaths.insert(standardized)
            results.append(
                DevArtifactItem(
                    name: name,
                    projectName: projectName,
                    kindLabel: kindLabel,
                    url: url,
                    size: size,
                    category: category,
                    safety: safety,
                    modifiedDate: modDate,
                    ageInDays: ageDays
                )
            )
        }

        // 1. Known AI coding agent worktree roots (Claude Code, Cursor, Codex, Antigravity)
        onProgress?("Verificando worktrees de agentes de IA…")
        let agentWorktreeRoots: [(relativePath: String, agentName: String)] = [
            (".claude/worktrees", "Claude Code Worktree"),
            (".cursor/worktrees", "Cursor Worktree"),
            (".codex/worktrees", "Codex Worktree"),
            (".gemini/antigravity/worktrees", "Antigravity Worktree")
        ]

        for root in agentWorktreeRoots {
            if Task.isCancelled { return results }
            let dirURL = homeDirectory.appendingPathComponent(root.relativePath)
            guard let children = try? fm.contentsOfDirectory(
                at: dirURL,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for child in children {
                if Task.isCancelled { return results }
                let rv = try? child.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                guard rv?.isDirectory == true, rv?.isSymbolicLink != true else { continue }
                appendItem(
                    name: child.lastPathComponent,
                    projectName: root.agentName,
                    kindLabel: root.agentName,
                    url: child,
                    category: .agentWorktree,
                    safety: .caution
                )
            }
        }

        // 2. Global dev & agent tool caches (Playwright, uv, pnpm, bun, pip, huggingface)
        onProgress?("Verificando caches de ambientes e ferramentas de dev…")
        let toolCacheTargets: [(relativePath: String, name: String, kind: String, safety: SafetyLevel)] = [
            ("Library/Caches/ms-playwright", "Playwright Browsers", "Playwright Cache", .safe),
            (".cache/ms-playwright", "Playwright Browsers", "Playwright Cache", .safe),
            (".cache/puppeteer", "Puppeteer Browsers", "Puppeteer Cache", .safe),
            (".cache/uv", "uv Python Cache", "uv Cache", .safe),
            ("Library/Caches/pip", "pip Cache", "Python pip Cache", .safe),
            (".cache/pip", "pip Cache", "Python pip Cache", .safe),
            ("Library/pnpm/store", "pnpm Store", "pnpm Global Store", .caution),
            (".bun/install/cache", "Bun Package Cache", "Bun Cache", .safe),
            (".cache/pre-commit", "pre-commit Environments", "pre-commit Cache", .safe)
        ]

        for target in toolCacheTargets {
            if Task.isCancelled { return results }
            let url = homeDirectory.appendingPathComponent(target.relativePath)
            appendItem(
                name: target.name,
                projectName: "Global",
                kindLabel: target.kind,
                url: url,
                category: .toolCache,
                safety: target.safety
            )
        }

        // 3. Project directories: build outputs, virtualenvs, and embedded/sibling worktrees
        onProgress?("Varrendo build outputs, venvs e worktrees em projetos…")
        let discovered = scanProjectDirectoriesSync()
        for item in discovered {
            if Task.isCancelled { return results }
            appendItem(
                name: item.name,
                projectName: item.projectName,
                kindLabel: item.kindLabel,
                url: item.url,
                category: item.category,
                safety: item.safety
            )
        }

        // 4. Docker unused volumes, build cache, dangling images & stopped containers
        if includeDocker && !Task.isCancelled {
            let dockerItems = await DockerScanner().scan(onProgress: onProgress)
            results.append(contentsOf: dockerItems)
        }

        return results.sorted { $0.size > $1.size }
    }

    private struct RawMatch {
        let name: String
        let projectName: String
        let kindLabel: String
        let url: URL
        let category: DevArtifactCategory
        let safety: SafetyLevel
    }

    private func scanProjectDirectoriesSync() -> [RawMatch] {
        let fm = FileManager.default
        var matches: [RawMatch] = []

        func walk(_ dir: URL, depth: Int) {
            if Task.isCancelled || depth > maxSearchDepth { return }
            guard let entries = try? fm.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                options: []
            ) else { return }

            for entry in entries {
                if Task.isCancelled { return }
                let rv = try? entry.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                guard rv?.isDirectory == true, rv?.isSymbolicLink != true else { continue }

                let name = entry.lastPathComponent
                let lower = name.lowercased()
                let parentName = dir.lastPathComponent

                if Self.skippedTraversalDirs.contains(name) {
                    continue
                }

                // Skip macOS bundles (.app, .xcodeproj, etc.)
                if ["app", "xcodeproj", "xcworkspace", "framework", "bundle", "pkg"].contains(entry.pathExtension.lowercased()) {
                    continue
                }

                // A. Embedded agent worktree directories (e.g., <repo>/.claude/worktrees/* or <repo>-worktrees/*)
                if name == ".claude" || name == ".cursor" || name == ".codex" {
                    let wtDir = entry.appendingPathComponent("worktrees")
                    if let wts = try? fm.contentsOfDirectory(at: wtDir, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) {
                        for wt in wts {
                            matches.append(RawMatch(
                                name: wt.lastPathComponent,
                                projectName: parentName,
                                kindLabel: "\(name) Worktree",
                                url: wt,
                                category: .agentWorktree,
                                safety: .caution
                            ))
                        }
                    }
                    continue
                }

                if lower.hasSuffix("-worktrees") || lower == "worktrees" {
                    if let wts = try? fm.contentsOfDirectory(at: entry, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]) {
                        for wt in wts {
                            let isDir = (try? wt.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
                            if isDir {
                                matches.append(RawMatch(
                                    name: wt.lastPathComponent,
                                    projectName: name,
                                    kindLabel: "Git Worktree",
                                    url: wt,
                                    category: .agentWorktree,
                                    safety: .caution
                                ))
                            }
                        }
                    }
                    continue
                }

                // B. Known build output directories
                if let kind = Self.buildDirKinds[name] {
                    matches.append(RawMatch(
                        name: name,
                        projectName: parentName,
                        kindLabel: kind,
                        url: entry,
                        category: .buildOutput,
                        safety: .safe
                    ))
                    continue // Do not recurse into node_modules / .build / etc.
                }

                // Rust Cargo `target` directory (only when sibling Cargo.toml exists)
                if name == "target" && fm.fileExists(atPath: dir.appendingPathComponent("Cargo.toml").path) {
                    matches.append(RawMatch(
                        name: name,
                        projectName: parentName,
                        kindLabel: "Rust Cargo Target",
                        url: entry,
                        category: .buildOutput,
                        safety: .safe
                    ))
                    continue
                }

                // CocoaPods `Pods` directory (only when sibling Podfile exists)
                if name == "Pods" && fm.fileExists(atPath: dir.appendingPathComponent("Podfile").path) {
                    matches.append(RawMatch(
                        name: name,
                        projectName: parentName,
                        kindLabel: "CocoaPods",
                        url: entry,
                        category: .buildOutput,
                        safety: .safe
                    ))
                    continue
                }

                // C. Python virtual environments
                if Self.virtualEnvDirNames.contains(lower) {
                    let hasPyVenvCfg = fm.fileExists(atPath: entry.appendingPathComponent("pyvenv.cfg").path)
                        || fm.fileExists(atPath: entry.appendingPathComponent("bin/python").path)
                        || fm.fileExists(atPath: entry.appendingPathComponent("bin/python3").path)
                    if hasPyVenvCfg {
                        matches.append(RawMatch(
                            name: name,
                            projectName: parentName,
                            kindLabel: "Python VirtualEnv",
                            url: entry,
                            category: .virtualEnv,
                            safety: .safe
                        ))
                        continue
                    }
                }

                // Otherwise continue walking deeper (skip hidden dirs except already handled)
                if !name.hasPrefix(".") {
                    walk(entry, depth: depth + 1)
                }
            }
        }

        for root in projectDirectories where fm.fileExists(atPath: root.path) {
            walk(root, depth: 0)
        }

        return matches
    }
}
