import AppKit
import SwiftUI
import WashMyMacCore

struct UninstallerView: View {
    @Bindable var viewModel: CleanerViewModel
    @State private var expandedAppIDs: Set<UUID> = []

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            filterBar
            Divider().overlay(Color.white.opacity(0.08))

            if viewModel.installedApps.isEmpty && !viewModel.isScanning {
                emptyState
            } else {
                List {
                    ForEach(viewModel.filteredApps) { app in
                        appRow(app)
                            .listRowBackground(Color.clear)
                            .listRowSeparatorTint(Color.white.opacity(0.08))
                    }
                }
                .scrollContentBackground(.hidden)
            }

            bottomActionBar
        }
    }

    private var headerBar: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.t("apps.title"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(viewModel.t("apps.desc"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()

            Button {
                viewModel.scanApps()
            } label: {
                Label(
                    viewModel.isScanning ? viewModel.t("apps.scanning") : viewModel.t("apps.scan"),
                    systemImage: "arrow.clockwise"
                )
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(viewModel.isScanning || viewModel.isDeleting)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 14)
    }

    private var filterBar: some View {
        HStack(spacing: 10) {
            filterChip(label: viewModel.t("apps.filter.all"), days: 0)
            filterChip(label: viewModel.t("apps.filter.30"), days: 30)
            filterChip(label: viewModel.t("apps.filter.60"), days: 60)
            filterChip(label: viewModel.t("apps.filter.90"), days: 90)

            Spacer()

            TextField(viewModel.t("apps.search"), text: $viewModel.appSearchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 240)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func filterChip(label: String, days: Int) -> some View {
        let isSelected = viewModel.unusedDaysFilter == days
        return Button {
            viewModel.unusedDaysFilter = days
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(isSelected ? AnyShapeStyle(WashTheme.cyanGradient) : AnyShapeStyle(Color.white.opacity(0.08)))
                )
                .foregroundStyle(.white)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func appRow(_ app: InstalledApp) -> some View {
        let isChecked = viewModel.selectedAppIDs.contains(app.id)
        let isExpanded = expandedAppIDs.contains(app.id)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Button {
                    if isChecked {
                        viewModel.selectedAppIDs.remove(app.id)
                    } else {
                        viewModel.selectedAppIDs.insert(app.id)
                    }
                } label: {
                    Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isChecked ? .pink : .white.opacity(0.35))
                        .padding(2)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                    .resizable()
                    .frame(width: 34, height: 34)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(app.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        if let version = app.version {
                            Text("v\(version)")
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        if app.isUnused(forDays: 90) {
                            ExplainedBadge(
                                text: viewModel.t("badge.unused90"),
                                explanation: viewModel.t("badge.unused90.desc"),
                                color: .orange
                            )
                        }
                    }

                    HStack(spacing: 10) {
                        Text(lastUsedLabel(app.lastUsedDate))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.65))
                        if !app.associatedFiles.isEmpty {
                            Text(viewModel.f("apps.associatedCount", app.associatedFiles.count))
                                .font(.caption2)
                                .foregroundStyle(.cyan.opacity(0.85))
                        }
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(FileSystemHelpers.formatBytes(app.totalSize))
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.white)
                    if !app.associatedFiles.isEmpty {
                        Text(viewModel.f("apps.appSize", FileSystemHelpers.formatBytes(app.appSize)))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.55))
                    }
                }

                if !app.associatedFiles.isEmpty {
                    Button {
                        if isExpanded {
                            expandedAppIDs.remove(app.id)
                        } else {
                            expandedAppIDs.insert(app.id)
                        }
                    } label: {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    viewModel.revealInFinder(app.url)
                } label: {
                    Image(systemName: "folder")
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(viewModel.t("common.revealFinder"))
            }

            if isExpanded && !app.associatedFiles.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(app.associatedFiles) { file in
                        HStack {
                            Text(file.kind)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.cyan)
                                .frame(width: 120, alignment: .leading)
                            Text(file.url.path)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.white.opacity(0.65))
                                .lineLimit(1)
                                .truncationMode(.middle)
                            Spacer()
                            Text(FileSystemHelpers.formatBytes(file.size))
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.white.opacity(0.75))
                        }
                    }
                }
                .padding(.leading, 48)
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.04)))
            }
        }
        .padding(.vertical, 4)
    }

    private func lastUsedLabel(_ date: Date?) -> String {
        guard let date else { return viewModel.t("apps.lastUsed.unknown") }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = viewModel.language.locale
        formatter.unitsStyle = .full
        return viewModel.f("apps.lastUsed.prefix", formatter.localizedString(for: date, relativeTo: Date()))
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "square.stack.3d.up.slash")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.35))
            Text(viewModel.t("apps.empty.title"))
                .font(.headline)
                .foregroundStyle(.white)
            Text(viewModel.t("apps.empty.desc"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var bottomActionBar: some View {
        HStack(spacing: 14) {
            if viewModel.isScanning {
                ProgressView().controlSize(.small)
                Text(viewModel.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.78))
            } else {
                Button(viewModel.t("caches.clearSelection")) {
                    viewModel.selectedAppIDs.removeAll()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(viewModel.f("caches.selected", FileSystemHelpers.formatBytes(viewModel.selectedAppsBytes)))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(viewModel.f("apps.count", viewModel.selectedAppIDs.count))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
            }

            Button {
                viewModel.requestUninstallSelectedApps()
            } label: {
                Label(viewModel.t("apps.uninstallBtn"), systemImage: "trash.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(WashTheme.dangerGradient))
                    .foregroundStyle(.white)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.selectedAppIDs.isEmpty || viewModel.isDeleting || viewModel.isScanning)
            .opacity(viewModel.selectedAppIDs.isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.28))
    }
}
