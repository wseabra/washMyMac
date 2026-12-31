import AppKit
import SwiftUI
import WashMyMacCore

struct ContentView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        ZStack {
            WashTheme.backgroundGradient.ignoresSafeArea()

            HStack(spacing: 0) {
                sidebar
                    .frame(width: 256)

                Divider()
                    .overlay(Color.white.opacity(0.08))

                VStack(spacing: 0) {
                    if !viewModel.hasFullDiskAccess {
                        fullDiskAccessBanner
                    }

                    if let report = viewModel.lastDeletionReport {
                        deletionResultBanner(report: report)
                    }

                    mainContent
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .overlay {
                            if viewModel.isScanning || viewModel.isDeleting {
                                ActivityAnimationOverlay(
                                    mode: viewModel.isDeleting ? .cleaning : .scanning,
                                    title: viewModel.isDeleting
                                        ? viewModel.t("anim.cleaning.title")
                                        : viewModel.t("anim.scanning.title"),
                                    subtitle: viewModel.statusMessage.isEmpty
                                        ? viewModel.t("anim.cleaning.sub")
                                        : viewModel.statusMessage,
                                    cancelTitle: viewModel.isScanning ? viewModel.t("dash.cancel") : nil,
                                    onCancel: viewModel.isScanning ? { viewModel.cancelActiveScan() } : nil
                                )
                                .transition(.opacity.combined(with: .scale(scale: 0.97)))
                            }
                        }
                        .animation(.easeInOut(duration: 0.22), value: viewModel.isScanning)
                        .animation(.easeInOut(duration: 0.22), value: viewModel.isDeleting)
                }
            }
        }
        .sheet(item: $viewModel.pendingDeletion) { pending in
            PermanentDeletionConfirmSheet(
                pending: pending,
                viewModel: viewModel,
                onCancel: { viewModel.pendingDeletion = nil },
                onConfirm: { viewModel.confirmPendingDeletion() }
            )
        }
        .sheet(isPresented: $viewModel.showPermissionsGuide) {
            PermissionsGuideSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $viewModel.showErrorsSheet) {
            if let report = viewModel.lastDeletionReport {
                DeletionErrorsSheet(report: report, viewModel: viewModel)
            }
        }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                if let icon = NSApplication.shared.applicationIconImage {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 44, height: 44)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(WashTheme.accentGradient)
                            .frame(width: 40, height: 40)
                        Image(systemName: "sparkles")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("WashMyMac")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(viewModel.t("app.tagline"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .padding(.top, 26)
            .padding(.horizontal, 16)

            VStack(spacing: 6) {
                ForEach(CleanerSection.mainSections) { section in
                    sidebarButton(for: section)
                }
            }
            .padding(.horizontal, 10)

            Spacer()

            if viewModel.totalFreedThisSession > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    Label(viewModel.t("sidebar.freedSession"), systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 0.35, green: 0.92, blue: 0.65))
                    Text(FileSystemHelpers.formatBytes(viewModel.totalFreedThisSession))
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(cornerRadius: 14)
                .padding(.horizontal, 14)
            }

            Button {
                viewModel.startScreenAndKeyboardCleaner()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "keyboard.badge.eye")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 24, height: 24)
                        .foregroundStyle(.cyan)

                    Text(viewModel.t("sidebar.screenCleaner"))
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))

                    Spacer(minLength: 4)

                    Image(systemName: "lock.fill")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                )
                .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 10)

            sidebarButton(for: .settings)
                .padding(.horizontal, 10)

            diskMiniCard
                .padding(.horizontal, 14)
                .padding(.bottom, 16)
        }
        .background(Color.black.opacity(0.22))
    }

    private func sidebarButton(for section: CleanerSection) -> some View {
        let isSelected = viewModel.selectedSection == section
        let badgeBytes = badgeSize(for: section)

        return Button {
            viewModel.selectedSection = section
        } label: {
            HStack(spacing: 10) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 24, height: 24)
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.75))

                Text(section.title(lang: viewModel.language))
                    .font(.system(size: 13.5, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? .white : .white.opacity(0.82))

                Spacer(minLength: 4)

                if badgeBytes > 0 {
                    Text(FileSystemHelpers.formatBytes(badgeBytes))
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule().fill(isSelected ? Color.white.opacity(0.22) : Color.white.opacity(0.1))
                        )
                        .foregroundStyle(.white.opacity(0.95))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? AnyShapeStyle(WashTheme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.001)))
            )
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func badgeSize(for section: CleanerSection) -> Int64 {
        switch section {
        case .dashboard: return 0
        case .caches: return viewModel.totalCacheBytes
        case .uninstaller: return viewModel.unusedAppsBytes90Days
        case .leftovers: return viewModel.totalLeftoversBytes
        case .duplicates: return viewModel.totalReclaimableDuplicatesBytes
        case .activityLog, .settings: return 0
        }
    }

    private var diskMiniCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Macintosh HD", systemImage: "internaldrive.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text("\(Int(viewModel.diskInfo.usedFraction * 100))%")
                    .font(.caption2.monospacedDigit().weight(.bold))
                    .foregroundStyle(.white.opacity(0.7))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule()
                        .fill(WashTheme.cyanGradient)
                        .frame(width: max(6, geo.size.width * viewModel.diskInfo.usedFraction))
                }
            }
            .frame(height: 6)

            HStack {
                Text(viewModel.f("sidebar.free", FileSystemHelpers.formatBytes(viewModel.diskInfo.availableBytes)))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.75))
                Spacer()
                Text(FileSystemHelpers.formatBytes(viewModel.diskInfo.totalBytes))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(14)
        .glassCard(cornerRadius: 14)
    }

    private var fullDiskAccessBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.shield.fill")
                .foregroundStyle(.yellow)
            Text(viewModel.t("banner.fda.text"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.92))
            Spacer()
            Button(viewModel.t("banner.fda.howTo")) {
                viewModel.showPermissionsGuide = true
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            Button(viewModel.t("banner.fda.openSettings")) {
                viewModel.openFullDiskAccessSettings()
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .controlSize(.small)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.18))
    }

    private func deletionResultBanner(report: DeletionReport) -> some View {
        HStack(spacing: 12) {
            Image(systemName: report.failures.isEmpty ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(report.failures.isEmpty ? .green : .yellow)
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.f("banner.report.summary", FileSystemHelpers.formatBytes(report.freedBytes), report.deletedURLs.count))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                Button(viewModel.t("banner.report.viewLog")) {
                viewModel.selectedSection = .activityLog
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            if !report.failures.isEmpty {
                    Text(viewModel.f("banner.report.errorsShort", report.failures.count))
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            Spacer()

            Button(viewModel.t("banner.report.viewLog")) {
                viewModel.selectedSection = .activityLog
            }
            .buttonStyle(.bordered)
            .controlSize(.small)

            if !report.failures.isEmpty {
                Button(viewModel.f("banner.report.viewErrors", report.failures.count)) {
                    viewModel.showErrorsSheet = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .controlSize(.small)
            }

            Button {
                viewModel.lastDeletionReport = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .padding(4)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white.opacity(0.75))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(report.failures.isEmpty ? Color.green.opacity(0.18) : Color.yellow.opacity(0.18))
    }

    @ViewBuilder
    private var mainContent: some View {
        switch viewModel.selectedSection {
        case .dashboard:
            DashboardView(viewModel: viewModel)
        case .caches:
            CachesView(viewModel: viewModel)
        case .uninstaller:
            UninstallerView(viewModel: viewModel)
        case .leftovers:
            LeftoversView(viewModel: viewModel)
        case .duplicates:
            DuplicatesView(viewModel: viewModel)
        case .activityLog:
            ActivityLogView(viewModel: viewModel)
        case .settings:
            SettingsView(viewModel: viewModel)
        }
    }
}

struct PermanentDeletionConfirmSheet: View {
    let pending: PendingDeletion
    @Bindable var viewModel: CleanerViewModel
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.2))
                        .frame(width: 44, height: 44)
                    Image(systemName: "trash.slash.fill")
                        .font(.title3)
                        .foregroundStyle(.red)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(pending.title)
                        .font(.headline)
                    Text(viewModel.f("confirm.estimated", FileSystemHelpers.formatBytes(pending.estimatedBytes)))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.pink)
                }
            }

            Text(pending.subtitle)
                .font(.callout)
                .foregroundStyle(.secondary)

            Text(viewModel.t("confirm.warning"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.orange)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(pending.urls, id: \.self) { url in
                        HStack(spacing: 8) {
                            Image(systemName: "doc.fill")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(url.path)
                                .font(.system(.caption, design: .monospaced))
                                .lineLimit(1)
                                .truncationMode(.middle)
                        }
                    }
                }
                .padding(10)
            }
            .frame(maxHeight: 220)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.black.opacity(0.28)))

            HStack {
                Spacer()
                Button(viewModel.t("confirm.cancel"), role: .cancel, action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Button(viewModel.t("confirm.delete"), role: .destructive, action: onConfirm)
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
            }
        }
        .padding(24)
        .frame(width: 560)
    }
}
