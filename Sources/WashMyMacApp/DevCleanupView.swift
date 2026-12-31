import SwiftUI
import WashMyMacCore

struct DevCleanupView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            foldersBar
            filterBar
            Divider().overlay(Color.white.opacity(0.08))

            if viewModel.devArtifacts.isEmpty && !viewModel.isScanning {
                emptyState
            } else {
                List {
                    ForEach(viewModel.filteredDevArtifacts) { item in
                        artifactRow(item)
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
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.t("dev.title"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(viewModel.t("dev.desc"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()

            BadgeLegendButton(
                buttonTitle: viewModel.t("legend.button"),
                popoverTitle: viewModel.t("legend.title"),
                entries: [
                    LegendEntry(
                        title: SafetyLevel.safe.localizedLabel(lang: viewModel.language),
                        description: SafetyLevel.safe.localizedDescription(lang: viewModel.language),
                        color: .green
                    ),
                    LegendEntry(
                        title: SafetyLevel.caution.localizedLabel(lang: viewModel.language),
                        description: SafetyLevel.caution.localizedDescription(lang: viewModel.language),
                        color: .orange
                    )
                ]
            )

            Button {
                viewModel.scanDevArtifacts()
            } label: {
                Label(
                    viewModel.isScanning ? viewModel.t("dev.scanning") : viewModel.t("dev.scan"),
                    systemImage: "arrow.clockwise"
                )
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(viewModel.isScanning || viewModel.isDeleting)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 10)
    }

    private var foldersBar: some View {
        HStack(spacing: 8) {
            Text(viewModel.t("dev.folders"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(viewModel.devProjectDirectories, id: \.self) { dir in
                        HStack(spacing: 4) {
                            Image(systemName: "folder.fill")
                                .font(.caption2)
                                .foregroundStyle(.cyan)
                            Text(dir.lastPathComponent)
                                .font(.caption)
                                .foregroundStyle(.white)
                            Button {
                                viewModel.removeDevProjectFolder(dir)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.55))
                                    .padding(2)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.white.opacity(0.09)))
                    }
                }
            }

            Button {
                viewModel.addDevProjectFolder()
            } label: {
                Label(viewModel.t("dev.addFolder"), systemImage: "plus")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 10)
    }

    private var filterBar: some View {
        HStack(spacing: 8) {
            categoryChip(title: viewModel.t("dev.all"), category: nil)
            ForEach(DevArtifactCategory.allCases) { cat in
                categoryChip(title: cat.localizedName(lang: viewModel.language), category: cat)
            }

            Spacer()

            ageChip(title: viewModel.t("downloads.age.any"), days: 0)
            ageChip(title: viewModel.t("downloads.age.7"), days: 7)
            ageChip(title: viewModel.t("downloads.age.30"), days: 30)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func categoryChip(title: String, category: DevArtifactCategory?) -> some View {
        let isSelected = viewModel.devCategoryFilter == category
        return Button {
            viewModel.devCategoryFilter = category
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule().fill(isSelected ? AnyShapeStyle(WashTheme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.08)))
                )
                .foregroundStyle(.white)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func ageChip(title: String, days: Int) -> some View {
        let isSelected = viewModel.devMinAgeDays == days
        return Button {
            viewModel.devMinAgeDays = days
        } label: {
            Text(title)
                .font(.caption2.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(isSelected ? AnyShapeStyle(WashTheme.cyanGradient) : AnyShapeStyle(Color.white.opacity(0.08)))
                )
                .foregroundStyle(.white)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func artifactRow(_ item: DevArtifactItem) -> some View {
        let isChecked = viewModel.selectedDevArtifactIDs.contains(item.id)
        return HStack(spacing: 12) {
            Button {
                if isChecked {
                    viewModel.selectedDevArtifactIDs.remove(item.id)
                } else {
                    viewModel.selectedDevArtifactIDs.insert(item.id)
                }
            } label: {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isChecked ? .pink : .white.opacity(0.35))
                    .padding(2)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Image(systemName: item.category.systemImage)
                .font(.body)
                .foregroundStyle(iconColor(for: item.category))
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text("\(item.projectName) / \(item.name)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.middle)

                    Text(item.kindLabel)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(iconColor(for: item.category).opacity(0.2)))
                        .foregroundStyle(iconColor(for: item.category))

                    ExplainedBadge(
                        text: item.safety.localizedLabel(lang: viewModel.language),
                        explanation: item.safety.localizedDescription(lang: viewModel.language),
                        color: item.safety == .safe ? .green : .orange
                    )
                }

                HStack(spacing: 10) {
                    if item.dockerTarget == nil {
                        Text(item.ageInDays == 0 ? viewModel.t("downloads.today") : viewModel.f("downloads.ageDays", item.ageInDays))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.62))
                    }
                    Text(item.dockerTarget?.displayPath ?? item.url.path)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.white.opacity(0.45))
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            Spacer()

            Text(FileSystemHelpers.formatBytes(item.size))
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(.white)

            if item.dockerTarget == nil {
                Button {
                    viewModel.revealInFinder(item.url)
                } label: {
                    Image(systemName: "folder")
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(viewModel.t("common.revealFinder"))
            }
        }
        .padding(.vertical, 4)
    }

    private func iconColor(for category: DevArtifactCategory) -> Color {
        switch category {
        case .agentWorktree: return .pink
        case .buildOutput: return .cyan
        case .virtualEnv: return .mint
        case .toolCache: return .orange
        case .docker: return .blue
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "terminal")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.35))
            Text(viewModel.t("dev.empty.title"))
                .font(.headline)
                .foregroundStyle(.white)
            Text(viewModel.t("dev.empty.desc"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var bottomActionBar: some View {
        HStack(spacing: 12) {
            if viewModel.isScanning {
                ProgressView().controlSize(.small)
                Text(viewModel.statusMessage)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.78))
            } else {
                Button(viewModel.t("dev.selectSafe")) {
                    viewModel.selectedDevArtifactIDs = Set(
                        viewModel.filteredDevArtifacts.filter { $0.safety == .safe }.map(\.id)
                    )
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(viewModel.t("caches.clearSelection")) {
                    viewModel.selectedDevArtifactIDs.removeAll()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(viewModel.f("caches.selected", FileSystemHelpers.formatBytes(viewModel.selectedDevArtifactsBytes)))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(viewModel.f("caches.itemsCount", viewModel.selectedDevArtifactIDs.count))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
            }

            Button {
                viewModel.requestDeleteSelectedDevArtifacts()
            } label: {
                Label(viewModel.t("dev.deleteBtn"), systemImage: "trash.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(WashTheme.dangerGradient))
                    .foregroundStyle(.white)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.selectedDevArtifactIDs.isEmpty || viewModel.isDeleting || viewModel.isScanning)
            .opacity(viewModel.selectedDevArtifactIDs.isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.28))
    }
}
