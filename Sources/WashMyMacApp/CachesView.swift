import SwiftUI
import WashMyMacCore

struct CachesView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            categoryBar
            Divider().overlay(Color.white.opacity(0.08))

            if viewModel.cacheItems.isEmpty && !viewModel.isScanning {
                emptyState
            } else {
                List {
                    ForEach(viewModel.filteredCacheItems) { item in
                        cacheRow(item)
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
                Text(viewModel.t("caches.title"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(viewModel.t("caches.desc"))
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

            Toggle(viewModel.t("caches.includeDev"), isOn: $viewModel.includeDeveloperCaches)
                .toggleStyle(.switch)
                .font(.caption)

            Button {
                viewModel.scanCaches()
            } label: {
                Label(
                    viewModel.isScanning ? viewModel.t("caches.scanning") : viewModel.t("caches.scan"),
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

    private var categoryBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                categoryChip(title: viewModel.t("caches.all"), category: nil)
                ForEach(CacheCategory.allCases) { category in
                    categoryChip(title: category.localizedName(lang: viewModel.language), category: category)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
        }
    }

    private func categoryChip(title: String, category: CacheCategory?) -> some View {
        let isSelected = viewModel.selectedCacheCategory == category
        return Button {
            viewModel.selectedCacheCategory = category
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

    private func cacheRow(_ item: CacheItem) -> some View {
        let isChecked = viewModel.selectedCacheIDs.contains(item.id)
        return HStack(spacing: 12) {
            Button {
                if isChecked {
                    viewModel.selectedCacheIDs.remove(item.id)
                } else {
                    viewModel.selectedCacheIDs.insert(item.id)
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
                .foregroundStyle(.cyan)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(item.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    ExplainedBadge(
                        text: item.safety.localizedLabel(lang: viewModel.language),
                        explanation: item.safety.localizedDescription(lang: viewModel.language),
                        color: item.safety == .safe ? .green : .orange
                    )
                }
                Text(item.url.path)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer()

            Text(FileSystemHelpers.formatBytes(item.size))
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .foregroundStyle(.white)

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
        .padding(.vertical, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "flame")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.35))
            Text(viewModel.t("caches.empty.title"))
                .font(.headline)
                .foregroundStyle(.white)
            Text(viewModel.t("caches.empty.desc"))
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
                Button(viewModel.t("caches.selectSafe")) {
                    viewModel.selectedCacheIDs = Set(viewModel.filteredCacheItems.filter { $0.safety == .safe }.map(\.id))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(viewModel.t("caches.clearSelection")) {
                    viewModel.selectedCacheIDs.removeAll()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(viewModel.f("caches.selected", FileSystemHelpers.formatBytes(viewModel.selectedCacheBytes)))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(viewModel.f("caches.itemsCount", viewModel.selectedCacheIDs.count))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
            }

            Button {
                viewModel.requestDeleteSelectedCaches()
            } label: {
                Label(viewModel.t("caches.cleanBtn"), systemImage: "trash.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(WashTheme.dangerGradient))
                    .foregroundStyle(.white)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.selectedCacheIDs.isEmpty || viewModel.isDeleting || viewModel.isScanning)
            .opacity(viewModel.selectedCacheIDs.isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.28))
    }
}
