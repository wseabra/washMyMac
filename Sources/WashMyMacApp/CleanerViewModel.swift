import AppKit
import Foundation
import Observation
import UniformTypeIdentifiers
import WashMyMacCore

enum CleanerSection: String, CaseIterable, Identifiable {
    case dashboard
    case caches
    case uninstaller
    case leftovers
    case duplicates
    case downloads
    case devCleanup
    case screenCleaner
    case activityLog
    case settings

    var id: String { rawValue }

    static var mainSections: [CleanerSection] {
        [.dashboard, .caches, .uninstaller, .leftovers, .duplicates, .downloads, .devCleanup, .screenCleaner, .activityLog]
    }

    var systemImage: String {
        switch self {
        case .dashboard: return "sparkles"
        case .caches: return "flame.fill"
        case .uninstaller: return "square.stack.3d.up.slash.fill"
        case .leftovers: return "bandage.fill"
        case .duplicates: return "doc.on.doc.fill"
        case .downloads: return "arrow.down.circle.fill"
        case .devCleanup: return "terminal.fill"
        case .screenCleaner: return "keyboard.badge.eye"
        case .activityLog: return "doc.text.fill"
        case .settings: return "gearshape.fill"
        }
    }

    func title(lang: AppLanguage) -> String {
        L10n.t("nav.\(rawValue)", lang: lang)
    }

    func subtitle(lang: AppLanguage) -> String {
        L10n.t("nav.\(rawValue).sub", lang: lang)
    }
}

struct PendingDeletion: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let logSummary: String
    let urls: [URL]
    let dockerTargets: [(target: DockerCleanupTarget, estimatedBytes: Int64)]
    let estimatedBytes: Int64
    let sourceSection: CleanerSection

    var allDisplayPaths: [String] {
        urls.map(\.path) + dockerTargets.map(\.target.displayPath)
    }

    init(
        title: String,
        subtitle: String,
        logSummary: String,
        urls: [URL],
        dockerTargets: [(target: DockerCleanupTarget, estimatedBytes: Int64)] = [],
        estimatedBytes: Int64,
        sourceSection: CleanerSection
    ) {
        self.title = title
        self.subtitle = subtitle
        self.logSummary = logSummary
        self.urls = urls
        self.dockerTargets = dockerTargets
        self.estimatedBytes = estimatedBytes
        self.sourceSection = sourceSection
    }
}

@MainActor
@Observable
final class CleanerViewModel {
    private static let languageDefaultsKey = "washmymac.language"

    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.languageDefaultsKey)
        }
    }

    var selectedSection: CleanerSection = .dashboard
    var diskInfo: DiskSpaceInfo = FileSystemHelpers.diskSpaceInfo()
    var hasFullDiskAccess: Bool = FileSystemHelpers.hasFullDiskAccess()

    // Sheets
    var showPermissionsGuide: Bool = false
    var showErrorsSheet: Bool = false
    var dismissedFullDiskBanner: Bool = false

    // Scanning state
    var isScanning: Bool = false
    var isDeleting: Bool = false
    var statusMessage: String = ""
    private var activeTask: Task<Void, Never>?

    // Module 1: Caches
    var cacheItems: [CacheItem] = []
    var selectedCacheIDs: Set<UUID> = []
    var includeDeveloperCaches: Bool = true
    var selectedCacheCategory: CacheCategory? = nil

    // Module 2: Uninstaller & Unused Apps
    var installedApps: [InstalledApp] = []
    var selectedAppIDs: Set<UUID> = []
    var unusedDaysFilter: Int = 0
    var appSearchText: String = ""

    // Module 3: Leftovers
    var leftoverItems: [LeftoverItem] = []
    var selectedLeftoverIDs: Set<UUID> = []
    var leftoversOnlyHighConfidence: Bool = false

    // Module 4: Duplicates
    var duplicateGroups: [DuplicateGroup] = []
    var selectedDuplicateFileIDs: Set<UUID> = []
    var duplicateDirectories: [URL] = DuplicateScanner.defaultScanDirectories()
    var duplicateMinSizeKB: Int = 64

    // Module 5: Downloads Cleaner
    var downloadItems: [DownloadItem] = []
    var selectedDownloadIDs: Set<UUID> = []
    var downloadsCategoryFilter: DownloadCategory? = nil
    var downloadsMinAgeDays: Int = 0
    var downloadsLargeThresholdMB: Int = 100

    // Module 6: Dev & AI Agent Cleanup
    var devArtifacts: [DevArtifactItem] = []
    var selectedDevArtifactIDs: Set<UUID> = []
    var devProjectDirectories: [URL] = DevCleanupScanner.defaultProjectDirectories()
    var devCategoryFilter: DevArtifactCategory? = nil
    var devMinAgeDays: Int = 0

    // Confirmation, reporting & persistent activity log
    var pendingDeletion: PendingDeletion? = nil
    var lastDeletionReport: DeletionReport? = nil
    var totalFreedThisSession: Int64 = 0
    var activityLogs: [ActivityLogEntry] = []
    var logCategoryFilter: CleanupActionCategory? = nil
    var logSearchText: String = ""
    var exportFeedbackMessage: String? = nil
    var isScreenCleanerActive: Bool = false
    private let activityLogger = ActivityLogger()
    private let screenCleaner = ScreenKeyboardCleanerController()

    init() {
        if let saved = UserDefaults.standard.string(forKey: Self.languageDefaultsKey),
           let parsed = AppLanguage(rawValue: saved) {
            self.language = parsed
        } else {
            self.language = .system
        }
        self.activityLogs = activityLogger.loadEntries()
    }

    func t(_ key: String) -> String {
        L10n.t(key, lang: language)
    }

    func f(_ key: String, _ args: CVarArg...) -> String {
        let format = L10n.t(key, lang: language)
        return String(format: format, locale: language.locale, arguments: args)
    }

    // MARK: - Computed totals

    var totalCacheBytes: Int64 {
        cacheItems.reduce(0) { $0 + $1.size }
    }

    var selectedCacheBytes: Int64 {
        cacheItems.filter { selectedCacheIDs.contains($0.id) }.reduce(0) { $0 + $1.size }
    }

    var unusedAppsCount90Days: Int {
        installedApps.filter { !$0.isSystemApp && $0.isUnused(forDays: 90) }.count
    }

    var unusedAppsBytes90Days: Int64 {
        installedApps
            .filter { !$0.isSystemApp && $0.isUnused(forDays: 90) }
            .reduce(0) { $0 + $1.totalSize }
    }

    var selectedAppsBytes: Int64 {
        installedApps.filter { selectedAppIDs.contains($0.id) }.reduce(0) { $0 + $1.totalSize }
    }

    var totalLeftoversBytes: Int64 {
        leftoverItems.reduce(0) { $0 + $1.size }
    }

    var selectedLeftoversBytes: Int64 {
        leftoverItems.filter { selectedLeftoverIDs.contains($0.id) }.reduce(0) { $0 + $1.size }
    }

    var totalReclaimableDuplicatesBytes: Int64 {
        duplicateGroups.reduce(0) { $0 + $1.reclaimableSize }
    }

    var selectedDuplicatesBytes: Int64 {
        duplicateGroups
            .flatMap(\.files)
            .filter { selectedDuplicateFileIDs.contains($0.id) }
            .reduce(0) { $0 + $1.size }
    }

    var totalDownloadsBytes: Int64 {
        downloadItems.reduce(0) { $0 + $1.size }
    }

    var selectedDownloadsBytes: Int64 {
        downloadItems.filter { selectedDownloadIDs.contains($0.id) }.reduce(0) { $0 + $1.size }
    }

    var totalDevArtifactsBytes: Int64 {
        devArtifacts.reduce(0) { $0 + $1.size }
    }

    var selectedDevArtifactsBytes: Int64 {
        devArtifacts.filter { selectedDevArtifactIDs.contains($0.id) }.reduce(0) { $0 + $1.size }
    }

    var totalReclaimableAllModules: Int64 {
        totalCacheBytes + unusedAppsBytes90Days + totalLeftoversBytes + totalReclaimableDuplicatesBytes + totalDownloadsBytes + totalDevArtifactsBytes
    }

    var filteredCacheItems: [CacheItem] {
        guard let cat = selectedCacheCategory else { return cacheItems }
        return cacheItems.filter { $0.category == cat }
    }

    var filteredApps: [InstalledApp] {
        installedApps.filter { app in
            if app.isSystemApp { return false }
            if unusedDaysFilter > 0 && !app.isUnused(forDays: unusedDaysFilter) {
                return false
            }
            if !appSearchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let query = appSearchText.lowercased()
                let matchesName = app.name.lowercased().contains(query)
                let matchesBundle = app.bundleIdentifier?.lowercased().contains(query) ?? false
                return matchesName || matchesBundle
            }
            return true
        }
    }

    var filteredLeftovers: [LeftoverItem] {
        if leftoversOnlyHighConfidence {
            return leftoverItems.filter { $0.confidence == .high }
        }
        return leftoverItems
    }

    var filteredDownloads: [DownloadItem] {
        downloadItems.filter { item in
            if downloadsMinAgeDays > 0 && item.ageInDays < downloadsMinAgeDays {
                return false
            }
            if let filter = downloadsCategoryFilter {
                if filter == .largeFile {
                    return item.isLargeFile || item.category == .largeFile
                }
                return item.category == filter
            }
            return true
        }
    }

    var filteredDevArtifacts: [DevArtifactItem] {
        devArtifacts.filter { item in
            if devMinAgeDays > 0 && item.ageInDays < devMinAgeDays {
                return false
            }
            if let cat = devCategoryFilter, item.category != cat {
                return false
            }
            return true
        }
    }

    var filteredActivityLogs: [ActivityLogEntry] {
        activityLogs.filter { entry in
            if let cat = logCategoryFilter, entry.category != cat {
                return false
            }
            let query = logSearchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !query.isEmpty {
                let matchesSummary = entry.summary.lowercased().contains(query)
                let matchesPath = entry.items.contains { $0.path.lowercased().contains(query) }
                return matchesSummary || matchesPath
            }
            return true
        }
    }

    // MARK: - Actions

    func refreshDiskInfo() {
        diskInfo = FileSystemHelpers.diskSpaceInfo()
        hasFullDiskAccess = FileSystemHelpers.hasFullDiskAccess()
    }

    func cancelActiveScan() {
        activeTask?.cancel()
        activeTask = nil
        isScanning = false
        statusMessage = t("status.cancelled")
    }

    func runSmartScan() {
        activeTask?.cancel()
        isScanning = true
        statusMessage = t("status.smartStart")
        lastDeletionReport = nil

        let includeDev = includeDeveloperCaches
        let dupDirs = duplicateDirectories
        let minDupBytes = Int64(max(1, duplicateMinSizeKB)) * 1024
        let largeDownloadBytes = Int64(max(1, downloadsLargeThresholdMB)) * 1024 * 1024
        let devDirs = devProjectDirectories

        activeTask = Task {
            let caches = await CacheScanner(includeDeveloperCaches: includeDev).scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.cacheItems = caches
            self.selectedCacheIDs = Set(caches.filter { $0.safety == .safe }.map(\.id))

            let apps = await AppUninstallerScanner().scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.installedApps = apps

            let leftovers = await LeftoversScanner().scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.leftoverItems = leftovers
            self.selectedLeftoverIDs = Set(leftovers.filter { $0.confidence == .high }.map(\.id))

            let duplicates = await DuplicateScanner(minimumFileSize: minDupBytes).scan(directories: dupDirs) { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.duplicateGroups = duplicates
            self.autoSelectDuplicates(keepOldest: true)

            let downloads = await DownloadsScanner(largeFileThresholdBytes: largeDownloadBytes).scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.downloadItems = downloads
            self.selectedDownloadIDs = Set(downloads.filter { $0.category == .installer && $0.ageInDays >= 30 }.map(\.id))

            let devItems = await DevCleanupScanner(projectDirectories: devDirs).scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.devArtifacts = devItems
            self.selectedDevArtifactIDs = Set(devItems.filter { $0.safety == .safe && $0.ageInDays >= 14 }.map(\.id))

            self.refreshDiskInfo()
            self.isScanning = false
            self.statusMessage = self.t("status.smartDone")
        }
    }

    func scanCaches() {
        activeTask?.cancel()
        isScanning = true
        statusMessage = t("status.cachesStart")
        let includeDev = includeDeveloperCaches

        activeTask = Task {
            let items = await CacheScanner(includeDeveloperCaches: includeDev).scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.cacheItems = items
            self.selectedCacheIDs = Set(items.filter { $0.safety == .safe }.map(\.id))
            self.refreshDiskInfo()
            self.isScanning = false
            self.statusMessage = self.f("status.cachesDone", items.count)
        }
    }

    func scanApps() {
        activeTask?.cancel()
        isScanning = true
        statusMessage = t("status.appsStart")

        activeTask = Task {
            let apps = await AppUninstallerScanner().scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.installedApps = apps
            self.selectedAppIDs.removeAll()
            self.refreshDiskInfo()
            self.isScanning = false
            self.statusMessage = self.f("status.appsDone", apps.filter { !$0.isSystemApp }.count)
        }
    }

    func scanLeftovers() {
        activeTask?.cancel()
        isScanning = true
        statusMessage = t("status.leftoversStart")

        activeTask = Task {
            let items = await LeftoversScanner().scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.leftoverItems = items
            self.selectedLeftoverIDs = Set(items.filter { $0.confidence == .high }.map(\.id))
            self.refreshDiskInfo()
            self.isScanning = false
            self.statusMessage = self.f("status.leftoversDone", items.count)
        }
    }

    func scanDuplicates() {
        activeTask?.cancel()
        isScanning = true
        statusMessage = t("status.dupsStart")
        let dirs = duplicateDirectories
        let minBytes = Int64(max(1, duplicateMinSizeKB)) * 1024

        activeTask = Task {
            let groups = await DuplicateScanner(minimumFileSize: minBytes).scan(directories: dirs) { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.duplicateGroups = groups
            self.autoSelectDuplicates(keepOldest: true)
            self.refreshDiskInfo()
            self.isScanning = false
            self.statusMessage = self.f("status.dupsDone", groups.count)
        }
    }

    func scanDownloads() {
        activeTask?.cancel()
        isScanning = true
        statusMessage = t("status.downloadsStart")
        let thresholdBytes = Int64(max(1, downloadsLargeThresholdMB)) * 1024 * 1024

        activeTask = Task {
            let items = await DownloadsScanner(largeFileThresholdBytes: thresholdBytes).scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.downloadItems = items
            self.selectedDownloadIDs = Set(items.filter { $0.category == .installer && $0.ageInDays >= 30 }.map(\.id))
            self.refreshDiskInfo()
            self.isScanning = false
            self.statusMessage = self.f("status.downloadsDone", items.count)
        }
    }

    func scanDevArtifacts() {
        activeTask?.cancel()
        isScanning = true
        statusMessage = t("status.devStart")
        let dirs = devProjectDirectories

        activeTask = Task {
            let items = await DevCleanupScanner(projectDirectories: dirs).scan { msg in
                Task { @MainActor in self.statusMessage = msg }
            }
            if Task.isCancelled { return }
            self.devArtifacts = items
            self.selectedDevArtifactIDs = Set(items.filter { $0.safety == .safe && $0.ageInDays >= 14 }.map(\.id))
            self.refreshDiskInfo()
            self.isScanning = false
            self.statusMessage = self.f("status.devDone", items.count)
        }
    }

    func addDevProjectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.prompt = t("dev.addFolder")
        if panel.runModal() == .OK {
            for url in panel.urls {
                if !devProjectDirectories.contains(where: { $0.standardizedFileURL == url.standardizedFileURL }) {
                    devProjectDirectories.append(url)
                }
            }
        }
    }

    func removeDevProjectFolder(_ url: URL) {
        devProjectDirectories.removeAll { $0.standardizedFileURL == url.standardizedFileURL }
    }

    // MARK: - Duplicate selection helpers

    func autoSelectDuplicates(keepOldest: Bool) {
        var selection = Set<UUID>()
        for group in duplicateGroups where group.files.count > 1 {
            let ordered = group.files.sorted { lhs, rhs in
                let l = lhs.modificationDate ?? .distantPast
                let r = rhs.modificationDate ?? .distantPast
                return keepOldest ? (l < r) : (l > r)
            }
            for file in ordered.dropFirst() {
                selection.insert(file.id)
            }
        }
        selectedDuplicateFileIDs = selection
    }

    enum DuplicateGroupMode {
        case keepAll
        case keepOne
        case deleteAll
        case custom
    }

    func duplicateGroupMode(for group: DuplicateGroup) -> DuplicateGroupMode {
        let deletedCount = group.files.filter { selectedDuplicateFileIDs.contains($0.id) }.count
        if deletedCount == 0 {
            return .keepAll
        } else if deletedCount == group.files.count {
            return .deleteAll
        } else if deletedCount == group.files.count - 1 {
            return .keepOne
        }
        return .custom
    }

    func setDuplicateGroupMode(_ mode: DuplicateGroupMode, for group: DuplicateGroup) {
        switch mode {
        case .keepAll:
            for file in group.files {
                selectedDuplicateFileIDs.remove(file.id)
            }
        case .keepOne:
            guard let first = group.files.first else { return }
            selectedDuplicateFileIDs.remove(first.id)
            for file in group.files.dropFirst() {
                selectedDuplicateFileIDs.insert(file.id)
            }
        case .deleteAll:
            for file in group.files {
                selectedDuplicateFileIDs.insert(file.id)
            }
        case .custom:
            break
        }
    }

    func toggleDuplicateFile(_ file: DuplicateFile, in group: DuplicateGroup) {
        let currentlyMarkedToDelete = selectedDuplicateFileIDs.contains(file.id)
        setDuplicateFileAction(file, in: group, delete: !currentlyMarkedToDelete)
    }

    func setDuplicateFileAction(_ file: DuplicateFile, in group: DuplicateGroup, delete: Bool) {
        let currentMode = duplicateGroupMode(for: group)
        let otherFiles = group.files.filter { $0.id != file.id }

        if !delete {
            // User clicked "Keep" on this file.
            // If the group was in "Keep 1" mode and this file was marked to delete,
            // swap so this file becomes the kept one and the others become Delete!
            if currentMode == .keepOne && selectedDuplicateFileIDs.contains(file.id) {
                selectedDuplicateFileIDs.remove(file.id)
                for other in otherFiles {
                    selectedDuplicateFileIDs.insert(other.id)
                }
            } else {
                selectedDuplicateFileIDs.remove(file.id)
            }
            return
        }

        // User clicked "Delete" on this file.
        // If this was the sole kept file (Keep 1 mode), swap so another copy becomes Keep.
        if currentMode == .keepOne && !selectedDuplicateFileIDs.contains(file.id) {
            if let replacementToKeep = otherFiles.first {
                selectedDuplicateFileIDs.remove(replacementToKeep.id)
            }
            selectedDuplicateFileIDs.insert(file.id)
        } else {
            selectedDuplicateFileIDs.insert(file.id)
        }
    }

    func keepOnlyDuplicateFile(_ file: DuplicateFile, in group: DuplicateGroup) {
        selectedDuplicateFileIDs.remove(file.id)
        for other in group.files where other.id != file.id {
            selectedDuplicateFileIDs.insert(other.id)
        }
    }

    func addDuplicateFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.prompt = t("dups.chooseFolder")
        if panel.runModal() == .OK {
            for url in panel.urls {
                if !duplicateDirectories.contains(where: { $0.standardizedFileURL == url.standardizedFileURL }) {
                    duplicateDirectories.append(url)
                }
            }
        }
    }

    func removeDuplicateFolder(_ url: URL) {
        duplicateDirectories.removeAll { $0.standardizedFileURL == url.standardizedFileURL }
    }

    // MARK: - Permanent Deletion Workflow

    func requestDeleteSelectedCaches() {
        let items = cacheItems.filter { selectedCacheIDs.contains($0.id) }
        guard !items.isEmpty else { return }
        pendingDeletion = PendingDeletion(
            title: f("confirm.caches.title", items.count),
            subtitle: t("confirm.caches.sub"),
            logSummary: f("log.summary.caches", items.count),
            urls: items.map(\.url),
            estimatedBytes: items.reduce(0) { $0 + $1.size },
            sourceSection: .caches
        )
    }

    func requestUninstallSelectedApps() {
        let apps = installedApps.filter { selectedAppIDs.contains($0.id) && !$0.isSystemApp }
        guard !apps.isEmpty else { return }
        let urls = apps.flatMap(\.allRemovableURLs)
        let appNames = apps.map(\.name).joined(separator: ", ")
        pendingDeletion = PendingDeletion(
            title: f("confirm.apps.title", apps.count),
            subtitle: f("confirm.apps.sub", appNames, urls.count),
            logSummary: f("log.summary.apps", appNames),
            urls: urls,
            estimatedBytes: apps.reduce(0) { $0 + $1.totalSize },
            sourceSection: .uninstaller
        )
    }

    func requestDeleteSelectedLeftovers() {
        let items = leftoverItems.filter { selectedLeftoverIDs.contains($0.id) }
        guard !items.isEmpty else { return }
        pendingDeletion = PendingDeletion(
            title: f("confirm.leftovers.title", items.count),
            subtitle: t("confirm.leftovers.sub"),
            logSummary: f("log.summary.leftovers", items.count),
            urls: items.map(\.url),
            estimatedBytes: items.reduce(0) { $0 + $1.size },
            sourceSection: .leftovers
        )
    }

    func requestDeleteSelectedDuplicates() {
        let files = duplicateGroups.flatMap(\.files).filter { selectedDuplicateFileIDs.contains($0.id) }
        guard !files.isEmpty else { return }
        let fullyDeletedGroups = duplicateGroups.filter { duplicateGroupMode(for: $0) == .deleteAll }.count
        let subtitle = fullyDeletedGroups > 0
            ? f("confirm.duplicates.subAllDeletedWarning", fullyDeletedGroups)
            : t("confirm.duplicates.sub")
        pendingDeletion = PendingDeletion(
            title: f("confirm.duplicates.title", files.count),
            subtitle: subtitle,
            logSummary: f("log.summary.duplicates", files.count),
            urls: files.map(\.url),
            estimatedBytes: files.reduce(0) { $0 + $1.size },
            sourceSection: .duplicates
        )
    }

    func requestDeleteSelectedDownloads() {
        let items = downloadItems.filter { selectedDownloadIDs.contains($0.id) }
        guard !items.isEmpty else { return }
        pendingDeletion = PendingDeletion(
            title: f("confirm.downloads.title", items.count),
            subtitle: t("confirm.downloads.sub"),
            logSummary: f("log.summary.downloads", items.count),
            urls: items.map(\.url),
            estimatedBytes: items.reduce(0) { $0 + $1.size },
            sourceSection: .downloads
        )
    }

    func requestDeleteSelectedDevArtifacts() {
        let items = devArtifacts.filter { selectedDevArtifactIDs.contains($0.id) }
        guard !items.isEmpty else { return }
        let fileURLs = items.filter { $0.dockerTarget == nil }.map(\.url)
        let dockerEntries: [(target: DockerCleanupTarget, estimatedBytes: Int64)] = items.compactMap { item in
            guard let target = item.dockerTarget else { return nil }
            return (target: target, estimatedBytes: item.size)
        }
        pendingDeletion = PendingDeletion(
            title: f("confirm.dev.title", items.count),
            subtitle: t("confirm.dev.sub"),
            logSummary: f("log.summary.dev", items.count),
            urls: fileURLs,
            dockerTargets: dockerEntries,
            estimatedBytes: items.reduce(0) { $0 + $1.size },
            sourceSection: .devCleanup
        )
    }

    func confirmPendingDeletion() {
        guard let pending = pendingDeletion else { return }
        pendingDeletion = nil
        isDeleting = true
        statusMessage = t("status.deleting")

        Task {
            let fileReport: DeletionReport
            if !pending.urls.isEmpty {
                fileReport = await DeletionEngine().permanentlyDelete(urls: pending.urls) { msg in
                    Task { @MainActor in self.statusMessage = msg }
                }
            } else {
                fileReport = DeletionReport(deletedItems: [], freedBytes: 0, failures: [])
            }

            let dockerReport: DeletionReport
            if !pending.dockerTargets.isEmpty {
                dockerReport = await DockerScanner().clean(targets: pending.dockerTargets) { msg in
                    Task { @MainActor in self.statusMessage = msg }
                }
            } else {
                dockerReport = DeletionReport(deletedItems: [], freedBytes: 0, failures: [])
            }

            let report = DeletionReport(
                deletedItems: fileReport.deletedItems + dockerReport.deletedItems,
                freedBytes: fileReport.freedBytes + dockerReport.freedBytes,
                failures: fileReport.failures + dockerReport.failures
            )

            let deletedFilePaths = Set(fileReport.deletedURLs.map { $0.standardizedFileURL.path })
            let deletedDockerPaths = Set(dockerReport.deletedURLs.map(\.absoluteString))

            self.cacheItems.removeAll { deletedFilePaths.contains($0.url.standardizedFileURL.path) }
            self.selectedCacheIDs = self.selectedCacheIDs.intersection(Set(self.cacheItems.map(\.id)))

            self.installedApps.removeAll { deletedFilePaths.contains($0.url.standardizedFileURL.path) }
            self.selectedAppIDs = self.selectedAppIDs.intersection(Set(self.installedApps.map(\.id)))

            self.leftoverItems.removeAll { deletedFilePaths.contains($0.url.standardizedFileURL.path) }
            self.selectedLeftoverIDs = self.selectedLeftoverIDs.intersection(Set(self.leftoverItems.map(\.id)))

            self.duplicateGroups = self.duplicateGroups.compactMap { group in
                let remaining = group.files.filter { !deletedFilePaths.contains($0.url.standardizedFileURL.path) }
                guard remaining.count > 1 else { return nil }
                return DuplicateGroup(id: group.id, sha256: group.sha256, fileSize: group.fileSize, files: remaining)
            }
            let validDupIDs = Set(self.duplicateGroups.flatMap(\.files).map(\.id))
            self.selectedDuplicateFileIDs = self.selectedDuplicateFileIDs.intersection(validDupIDs)

            self.downloadItems.removeAll { deletedFilePaths.contains($0.url.standardizedFileURL.path) }
            self.selectedDownloadIDs = self.selectedDownloadIDs.intersection(Set(self.downloadItems.map(\.id)))

            self.devArtifacts.removeAll { item in
                if let dockerTarget = item.dockerTarget {
                    return deletedDockerPaths.contains(dockerTarget.displayPath)
                }
                return deletedFilePaths.contains(item.url.standardizedFileURL.path)
            }
            self.selectedDevArtifactIDs = self.selectedDevArtifactIDs.intersection(Set(self.devArtifacts.map(\.id)))

            self.totalFreedThisSession += report.freedBytes
            self.lastDeletionReport = report

            let category: CleanupActionCategory
            switch pending.sourceSection {
            case .caches: category = .caches
            case .uninstaller: category = .uninstaller
            case .leftovers: category = .leftovers
            case .duplicates: category = .duplicates
            case .downloads: category = .downloads
            case .devCleanup: category = .devArtifacts
            default: category = .caches
            }
            let entry = self.activityLogger.append(
                category: category,
                summary: pending.logSummary,
                report: report
            )
            self.activityLogs.insert(entry, at: 0)

            self.refreshDiskInfo()
            self.isDeleting = false
            self.statusMessage = self.f("status.deleteDone", FileSystemHelpers.formatBytes(report.freedBytes))
        }
    }

    // MARK: - Activity Log Export

    func exportLogsAsText(entries: [ActivityLogEntry]? = nil) {
        let targetEntries = entries ?? filteredActivityLogs
        guard !targetEntries.isEmpty else { return }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = defaultLogFilename(ext: "log")
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            let content = ActivityLogger.formatTextExport(entries: targetEntries, language: language)
            do {
                try content.write(to: url, atomically: true, encoding: .utf8)
                exportFeedbackMessage = f("log.export.saved", url.path)
            } catch {
                exportFeedbackMessage = f("log.export.error", error.localizedDescription)
            }
        }
    }

    func exportLogsAsJSON(entries: [ActivityLogEntry]? = nil) {
        let targetEntries = entries ?? filteredActivityLogs
        guard !targetEntries.isEmpty else { return }

        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = defaultLogFilename(ext: "json")
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            guard let data = ActivityLogger.formatJSONExport(entries: targetEntries) else { return }
            do {
                try data.write(to: url, options: .atomic)
                exportFeedbackMessage = f("log.export.saved", url.path)
            } catch {
                exportFeedbackMessage = f("log.export.error", error.localizedDescription)
            }
        }
    }

    func clearActivityLogs() {
        activityLogger.clearAll()
        activityLogs.removeAll()
        exportFeedbackMessage = nil
    }

    private func defaultLogFilename(ext: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm"
        return "washmymac-log-\(formatter.string(from: Date())).\(ext)"
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func revealSelfAppInFinder() {
        let bundleURL = Bundle.main.bundleURL
        NSWorkspace.shared.activateFileViewerSelecting([bundleURL])
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    func startScreenAndKeyboardCleaner() {
        isScreenCleanerActive = true
        screenCleaner.start(language: language) { [weak self] in
            Task { @MainActor in
                self?.isScreenCleanerActive = false
            }
        }
    }
}
