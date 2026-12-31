import Foundation
import Testing
@testable import WashMyMacCore

struct WashMyMacCoreTests {

    private func makeTempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("WashMyMacTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func writeFile(_ url: URL, bytes: Int, fill: UInt8 = 0x41) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = Data(repeating: fill, count: bytes)
        try data.write(to: url)
    }

    private func makeFakeApp(in dir: URL, name: String, bundleID: String, version: String = "1.0") throws -> URL {
        let appURL = dir.appendingPathComponent("\(name).app", isDirectory: true)
        let contentsURL = appURL.appendingPathComponent("Contents", isDirectory: true)
        try FileManager.default.createDirectory(at: contentsURL, withIntermediateDirectories: true)

        let plist: [String: Any] = [
            "CFBundleDisplayName": name,
            "CFBundleName": name,
            "CFBundleIdentifier": bundleID,
            "CFBundleShortVersionString": version
        ]
        let plistData = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try plistData.write(to: contentsURL.appendingPathComponent("Info.plist"))
        try writeFile(contentsURL.appendingPathComponent("MacOS/\(name)"), bytes: 4096)
        return appURL
    }

    @Test func cacheScannerFindsUserBrowserDevCachesAndSkipsProtected() async throws {
        let home = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: home) }

        try writeFile(home.appendingPathComponent("Library/Caches/com.example.App/data.cache"), bytes: 8192)
        try writeFile(home.appendingPathComponent("Library/Caches/Google/Chrome/cache.bin"), bytes: 16_384)
        try writeFile(home.appendingPathComponent("Library/Caches/CloudKit/protected.db"), bytes: 8192)
        try writeFile(home.appendingPathComponent("Library/Logs/ExampleApp/app.log"), bytes: 4096)
        try writeFile(home.appendingPathComponent("Library/Developer/Xcode/DerivedData/Proj/build.o"), bytes: 12_288)

        let scanner = CacheScanner(homeDirectory: home, includeDeveloperCaches: true, minimumItemBytes: 1)
        let items = await scanner.scan()

        #expect(items.contains { $0.name == "com.example.App" && $0.category == .userCaches })
        #expect(items.contains { $0.name == "Google Chrome Cache" && $0.category == .browserCaches })
        #expect(items.contains { $0.name == "ExampleApp" && $0.category == .logs })
        #expect(items.contains { $0.name == "Xcode DerivedData" && $0.category == .developerCaches })
        #expect(!items.contains { $0.name.lowercased() == "cloudkit" })
    }

    @Test func appUninstallerFindsAppAndAssociatedFiles() async throws {
        let root = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: root) }

        let appsDir = root.appendingPathComponent("Applications", isDirectory: true)
        let home = root.appendingPathComponent("Home", isDirectory: true)
        try FileManager.default.createDirectory(at: appsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)

        _ = try makeFakeApp(in: appsDir, name: "SketchyTool", bundleID: "com.acme.sketchytool", version: "2.4")
        try writeFile(home.appendingPathComponent("Library/Application Support/SketchyTool/db.sqlite"), bytes: 8192)
        try writeFile(home.appendingPathComponent("Library/Preferences/com.acme.sketchytool.plist"), bytes: 2048)
        try writeFile(home.appendingPathComponent("Library/Caches/com.acme.sketchytool/img.cache"), bytes: 4096)

        let scanner = AppUninstallerScanner(applicationDirectories: [appsDir], homeDirectory: home)
        let apps = await scanner.scan()

        #expect(apps.count == 1)
        let app = try #require(apps.first)
        #expect(app.name == "SketchyTool")
        #expect(app.bundleIdentifier == "com.acme.sketchytool")
        #expect(app.version == "2.4")
        #expect(app.associatedFiles.count == 3)
        #expect(app.totalSize > app.appSize)
    }

    @Test func leftoversScannerDetectsOrphansAndSkipsInstalledAndApple() async throws {
        let root = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: root) }

        let appsDir = root.appendingPathComponent("Applications", isDirectory: true)
        let home = root.appendingPathComponent("Home", isDirectory: true)
        try FileManager.default.createDirectory(at: appsDir, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)

        // Installed app
        _ = try makeFakeApp(in: appsDir, name: "StillHere", bundleID: "com.keep.stillhere")
        try writeFile(home.appendingPathComponent("Library/Application Support/com.keep.stillhere/state.dat"), bytes: 4096)

        // Protected Apple / system items
        try writeFile(home.appendingPathComponent("Library/Preferences/com.apple.finder.plist"), bytes: 4096)
        try writeFile(home.appendingPathComponent("Library/Application Support/Dock/desktoppicture.db"), bytes: 4096)

        // True leftovers from uninstalled app
        try writeFile(home.appendingPathComponent("Library/Application Support/com.oldvendor.ghostapp/cache.bin"), bytes: 8192)
        try writeFile(home.appendingPathComponent("Library/Saved Application State/com.oldvendor.ghostapp.savedState/window.data"), bytes: 4096)

        let scanner = LeftoversScanner(homeDirectory: home, installedAppDirectories: [appsDir], minimumItemBytes: 1)
        let leftovers = await scanner.scan()

        #expect(leftovers.count == 2)
        #expect(leftovers.allSatisfy { $0.confidence == .high })
        #expect(!leftovers.contains { $0.name.contains("stillhere") })
        #expect(!leftovers.contains { $0.name.contains("apple") })
        #expect(!leftovers.contains { $0.name == "Dock" })
    }

    @Test func duplicateScannerUsesThreeStageVerification() async throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Create two truly identical 20 KB files
        let sharedPayload = Data((0..<20_480).map { UInt8($0 % 251) })
        let dup1 = dir.appendingPathComponent("a/photo.jpg")
        let dup2 = dir.appendingPathComponent("b/photo_copy.jpg")
        try FileManager.default.createDirectory(at: dup1.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: dup2.deletingLastPathComponent(), withIntermediateDirectories: true)
        try sharedPayload.write(to: dup1)
        try sharedPayload.write(to: dup2)

        // Create a same-size file with IDENTICAL first 4 KB and last 4 KB, but different middle byte
        // This specifically tests Stage 3 (full SHA-256) catching a Stage 2 partial-hash collision!
        var almostIdentical = sharedPayload
        almostIdentical[10_000] = almostIdentical[10_000] ^ 0xFF
        let decoy = dir.appendingPathComponent("c/almost_same.jpg")
        try FileManager.default.createDirectory(at: decoy.deletingLastPathComponent(), withIntermediateDirectories: true)
        try almostIdentical.write(to: decoy)

        // Create a unique file of different size
        try writeFile(dir.appendingPathComponent("unique.txt"), bytes: 5000, fill: 0x55)

        let scanner = DuplicateScanner(minimumFileSize: 1024)
        let groups = await scanner.scan(directories: [dir])

        #expect(groups.count == 1)
        let group = try #require(groups.first)
        #expect(group.files.count == 2)
        #expect(group.fileSize == 20_480)
        #expect(group.reclaimableSize == 20_480)
        #expect(!group.files.contains { $0.url.lastPathComponent == "almost_same.jpg" })
    }

    @Test func deletionEngineDeletesSafelyAndBlocksProtectedPaths() async throws {
        let home = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: home) }

        let targetFile = home.appendingPathComponent("Library/Caches/com.test.temp/file.tmp")
        try writeFile(targetFile, bytes: 8192)

        let engine = DeletionEngine(homeDirectory: home)

        // Protected paths must be rejected
        #expect(engine.validateTarget(URL(fileURLWithPath: "/")) != nil)
        #expect(engine.validateTarget(URL(fileURLWithPath: "/System/Library")) != nil)
        #expect(engine.validateTarget(home) != nil)
        #expect(engine.validateTarget(home.appendingPathComponent("Library")) != nil)
        #expect(engine.validateTarget(URL(fileURLWithPath: "/Applications")) != nil)

        // Valid target must be permanently removed
        let report = await engine.permanentlyDelete(urls: [
            targetFile,
            home.appendingPathComponent("Library")
        ])

        #expect(report.deletedURLs.count == 1)
        #expect(report.failures.count == 1)
        #expect(report.freedBytes > 0)
        #expect(!FileManager.default.fileExists(atPath: targetFile.path))
    }

    @Test func localizationSupportsEnglishAndPortuguese() {
        #expect(SafetyLevel.safe.localizedLabel(lang: .english) == "Safe")
        #expect(SafetyLevel.safe.localizedLabel(lang: .portuguese) == "Seguro")
        #expect(SafetyLevel.caution.localizedLabel(lang: .english) == "Caution")
        #expect(SafetyLevel.caution.localizedLabel(lang: .portuguese) == "Atenção")
        #expect(LeftoverConfidence.high.localizedLabel(lang: .english) == "High confidence")
        #expect(LeftoverConfidence.high.localizedLabel(lang: .portuguese) == "Alta confiança")
        #expect(!SafetyLevel.safe.localizedDescription(lang: .english).isEmpty)
        #expect(!SafetyLevel.safe.localizedDescription(lang: .portuguese).isEmpty)
    }

    @Test func activityLoggerPersistsAndExportsTextAndJSON() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let logFile = dir.appendingPathComponent("history.json")
        let logger = ActivityLogger(storageURL: logFile)

        let report = DeletionReport(
            deletedItems: [
                DeletedItem(url: URL(fileURLWithPath: "/Applications/OldApp.app"), size: 52_428_800),
                DeletedItem(url: URL(fileURLWithPath: "/Users/test/Library/Caches/com.old.app"), size: 1_048_576)
            ],
            freedBytes: 53_477_376,
            failures: [
                DeletionFailure(url: URL(fileURLWithPath: "/Library/Protected/file"), reason: "Permission denied")
            ]
        )

        logger.append(category: .uninstaller, summary: "Uninstalled: OldApp", report: report)

        let reloaded = logger.loadEntries()
        #expect(reloaded.count == 1)
        let entry = try #require(reloaded.first)
        #expect(entry.category == .uninstaller)
        #expect(entry.deletedCount == 2)
        #expect(entry.failedCount == 1)
        #expect(entry.items.count == 3)

        let textPT = ActivityLogger.formatTextExport(entries: reloaded, language: .portuguese)
        #expect(textPT.contains("/Applications/OldApp.app"))
        #expect(textPT.contains("[OK]"))
        #expect(textPT.contains("[ERROR]"))
        #expect(textPT.contains("Permission denied"))

        let jsonData = try #require(ActivityLogger.formatJSONExport(entries: reloaded))
        #expect(!jsonData.isEmpty)
    }

    @Test func downloadsScannerFindsInstallersLargeFilesAndOldArchives() async throws {
        let downloads = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: downloads) }

        let oldDate = Date().addingTimeInterval(-45 * 86_400) // 45 days ago
        let recentDate = Date().addingTimeInterval(-2 * 86_400) // 2 days ago

        let dmgURL = downloads.appendingPathComponent("ChromeInstaller.dmg")
        let pkgURL = downloads.appendingPathComponent("ToolSetup.pkg")
        let largeVideoURL = downloads.appendingPathComponent("recording.mov")
        let oldZipURL = downloads.appendingPathComponent("backup.zip")
        let smallNoteURL = downloads.appendingPathComponent("notes.txt")

        try writeFile(dmgURL, bytes: 12_000)
        try writeFile(pkgURL, bytes: 8_000)
        try writeFile(largeVideoURL, bytes: 60_000) // above 50 KB threshold in test
        try writeFile(oldZipURL, bytes: 4_000)
        try writeFile(smallNoteURL, bytes: 500)

        try FileManager.default.setAttributes([.modificationDate: oldDate], ofItemAtPath: dmgURL.path)
        try FileManager.default.setAttributes([.modificationDate: recentDate], ofItemAtPath: pkgURL.path)
        try FileManager.default.setAttributes([.modificationDate: oldDate], ofItemAtPath: oldZipURL.path)

        let scanner = DownloadsScanner(
            downloadsDirectory: downloads,
            largeFileThresholdBytes: 50_000,
            oldArchiveDaysThreshold: 30
        )
        let items = await scanner.scan()

        #expect(items.contains { $0.name == "ChromeInstaller.dmg" && $0.category == .installer && $0.safety == .safe })
        #expect(items.contains { $0.name == "ToolSetup.pkg" && $0.category == .installer })
        #expect(items.contains { $0.name == "recording.mov" && $0.category == .largeFile && $0.isLargeFile })
        #expect(items.contains { $0.name == "backup.zip" && $0.category == .oldArchive })
        #expect(!items.contains { $0.name == "notes.txt" })
    }

    @Test func devCleanupScannerFindsWorktreesBuildOutputsAndVenvs() async throws {
        let home = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: home) }

        let repos = home.appendingPathComponent("repos", isDirectory: true)

        // 1. Global Claude Code worktree
        try writeFile(home.appendingPathComponent(".claude/worktrees/experiment-1/file.bin"), bytes: 8192)

        // 2. Embedded project Claude worktree + node_modules + source code
        let webApp = repos.appendingPathComponent("web-app", isDirectory: true)
        try writeFile(webApp.appendingPathComponent("src/index.ts"), bytes: 4096)
        try writeFile(webApp.appendingPathComponent("node_modules/pkg/bundle.js"), bytes: 16_384)
        try writeFile(webApp.appendingPathComponent(".claude/worktrees/refactor-ui/tmp.dat"), bytes: 8192)

        // 3. Rust project with Cargo.toml + target
        let rustApp = repos.appendingPathComponent("rust-cli", isDirectory: true)
        try writeFile(rustApp.appendingPathComponent("Cargo.toml"), bytes: 128)
        try writeFile(rustApp.appendingPathComponent("target/debug/app"), bytes: 32_768)

        // 4. Python project with .venv
        let pyApp = repos.appendingPathComponent("ml-service", isDirectory: true)
        try writeFile(pyApp.appendingPathComponent(".venv/pyvenv.cfg"), bytes: 64)
        try writeFile(pyApp.appendingPathComponent(".venv/lib/site-packages/pkg.py"), bytes: 12_288)

        let scanner = DevCleanupScanner(
            homeDirectory: home,
            projectDirectories: [repos],
            minimumItemBytes: 1024,
            includeDocker: false
        )
        let items = await scanner.scan()

        #expect(items.contains { $0.name == "experiment-1" && $0.category == .agentWorktree })
        #expect(items.contains { $0.name == "refactor-ui" && $0.category == .agentWorktree })
        #expect(items.contains { $0.name == "node_modules" && $0.category == .buildOutput })
        #expect(items.contains { $0.name == "target" && $0.category == .buildOutput })
        #expect(items.contains { $0.name == ".venv" && $0.category == .virtualEnv })
        #expect(!items.contains { $0.url.path.contains("src/index.ts") })
    }

    @Test func dockerScannerParsersExtractUnusedVolumesCacheImagesAndContainers() {
        #expect(DockerScanner.parseDockerSize("1.5GB") == 1_500_000_000)
        #expect(DockerScanner.parseDockerSize("350MB") == 350_000_000)
        #expect(DockerScanner.parseDockerSize("12.5kB") == 12_500)
        #expect(DockerScanner.parseDockerSize("0B") == 0)
        #expect(DockerScanner.parseDockerSize("4.2MB (virtual 120MB)") == 4_200_000)

        let dfVerbose = """
        Images space usage:

        REPOSITORY   TAG   IMAGE ID   CREATED   SIZE   SHARED SIZE   UNIQUE SIZE   CONTAINERS

        Local Volumes space usage:

        VOLUME NAME          LINKS     SIZE
        active_pg_data       1         2.4GB
        orphan_vol_old       0         1.25GB
        unused_cache_vol     0         420MB

        Build cache usage: 3.1GB
        """
        let unusedVols = DockerScanner.parseUnusedVolumes(fromSystemDFVerbose: dfVerbose)
        #expect(unusedVols.count == 2)
        #expect(unusedVols.contains { $0.name == "orphan_vol_old" && $0.sizeBytes == 1_250_000_000 })
        #expect(unusedVols.contains { $0.name == "unused_cache_vol" && $0.sizeBytes == 420_000_000 })
        #expect(!unusedVols.contains { $0.name == "active_pg_data" })

        let dfSummary = """
        Images\t5.2GB\t2.1GB (40%)
        Containers\t120MB\t50MB (41%)
        Local Volumes\t4.07GB\t1.67GB (41%)
        Build Cache\t3.1GB\t3.1GB
        """
        #expect(DockerScanner.parseBuildCacheBytes(fromSystemDFSummary: dfSummary) == 3_100_000_000)

        let danglingOut = "sha256:abc123\t<none>:<none>\t640MB\n"
        let images = DockerScanner.parseDanglingImages(danglingOut)
        #expect(images.count == 1)
        #expect(images.first?.id == "sha256:abc123")
        #expect(images.first?.sizeBytes == 640_000_000)

        let psOut = "deadbeef01\told_worker\tpython:3.12\t18MB (virtual 210MB)\n"
        let containers = DockerScanner.parseStoppedContainers(psOut)
        #expect(containers.count == 1)
        #expect(containers.first?.name == "old_worker")
        #expect(containers.first?.sizeBytes == 18_000_000)
    }
}
