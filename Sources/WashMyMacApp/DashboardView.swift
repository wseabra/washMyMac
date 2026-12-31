import SwiftUI
import WashMyMacCore

struct DashboardView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                headerHero

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                    moduleCard(
                        section: .caches,
                        metric: FileSystemHelpers.formatBytes(viewModel.totalCacheBytes),
                        detail: viewModel.f("dash.caches.detail", viewModel.cacheItems.count),
                        gradient: WashTheme.accentGradient
                    )
                    moduleCard(
                        section: .uninstaller,
                        metric: FileSystemHelpers.formatBytes(viewModel.unusedAppsBytes90Days),
                        detail: viewModel.f(
                            "dash.apps.detail",
                            viewModel.unusedAppsCount90Days,
                            viewModel.installedApps.filter { !$0.isSystemApp }.count
                        ),
                        gradient: WashTheme.cyanGradient
                    )
                    moduleCard(
                        section: .leftovers,
                        metric: FileSystemHelpers.formatBytes(viewModel.totalLeftoversBytes),
                        detail: viewModel.f("dash.leftovers.detail", viewModel.leftoverItems.count),
                        gradient: LinearGradient(colors: [.orange, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    moduleCard(
                        section: .duplicates,
                        metric: FileSystemHelpers.formatBytes(viewModel.totalReclaimableDuplicatesBytes),
                        detail: viewModel.f("dash.duplicates.detail", viewModel.duplicateGroups.count),
                        gradient: LinearGradient(colors: [.mint, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    moduleCard(
                        section: .downloads,
                        metric: FileSystemHelpers.formatBytes(viewModel.totalDownloadsBytes),
                        detail: viewModel.f("dash.downloads.detail", viewModel.downloadItems.count),
                        gradient: LinearGradient(colors: [.indigo, .blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    moduleCard(
                        section: .devCleanup,
                        metric: FileSystemHelpers.formatBytes(viewModel.totalDevArtifactsBytes),
                        detail: viewModel.f("dash.dev.detail", viewModel.devArtifacts.count),
                        gradient: LinearGradient(colors: [.purple, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                }
            }
            .padding(28)
        }
    }

    private var headerHero: some View {
        HStack(spacing: 28) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 14)
                    .frame(width: 148, height: 148)

                Circle()
                    .trim(from: 0, to: viewModel.diskInfo.usedFraction)
                    .stroke(WashTheme.accentGradient, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 148, height: 148)

                VStack(spacing: 4) {
                    Text(FileSystemHelpers.formatBytes(viewModel.diskInfo.availableBytes))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(viewModel.t("dash.free"))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(viewModel.t("dash.title"))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text(viewModel.t("dash.desc"))
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)

                if viewModel.totalReclaimableAllModules > 0 {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(.pink)
                        Text(viewModel.f("dash.reclaimable", FileSystemHelpers.formatBytes(viewModel.totalReclaimableAllModules)))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                    }
                }

                HStack(spacing: 12) {
                    if viewModel.isScanning {
                        ProgressView()
                            .controlSize(.small)
                        Text(viewModel.statusMessage)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                        Button(viewModel.t("dash.cancel")) {
                            viewModel.cancelActiveScan()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    } else {
                        Button {
                            viewModel.runSmartScan()
                        } label: {
                            Label(viewModel.t("dash.start"), systemImage: "sparkles")
                                .font(.system(size: 14, weight: .semibold))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(WashTheme.accentGradient))
                                .foregroundStyle(.white)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.isDeleting)

                        Button {
                            viewModel.selectedSection = .screenCleaner
                        } label: {
                            Label(viewModel.t("screenCleaner.button"), systemImage: "keyboard.badge.eye")
                                .font(.system(size: 13, weight: .semibold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Color.white.opacity(0.1)))
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.16), lineWidth: 1))
                                .foregroundStyle(.white)
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.isDeleting)
                    }
                }
                .padding(.top, 4)
            }

            Spacer()
        }
        .padding(26)
        .glassCard(cornerRadius: 20)
    }

    private func moduleCard(
        section: CleanerSection,
        metric: String,
        detail: String,
        gradient: LinearGradient
    ) -> some View {
        Button {
            viewModel.selectedSection = section
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(gradient)
                            .frame(width: 40, height: 40)
                        Image(systemName: section.systemImage)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.45))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(section.title(lang: viewModel.language))
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(section.subtitle(lang: viewModel.language))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(2)
                }

                Spacer(minLength: 4)

                HStack(alignment: .firstTextBaseline) {
                    Text(metric)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, minHeight: 168, alignment: .leading)
            .glassCard(cornerRadius: 18)
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
