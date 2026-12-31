import SwiftUI
import WashMyMacCore

struct LeftoversView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider().overlay(Color.white.opacity(0.08))

            if viewModel.leftoverItems.isEmpty && !viewModel.isScanning {
                emptyState
            } else {
                List {
                    ForEach(viewModel.filteredLeftovers) { item in
                        leftoverRow(item)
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
                Text(viewModel.t("leftovers.title"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(viewModel.t("leftovers.desc"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()

            BadgeLegendButton(
                buttonTitle: viewModel.t("legend.button"),
                popoverTitle: viewModel.t("legend.title"),
                entries: [
                    LegendEntry(
                        title: LeftoverConfidence.high.localizedLabel(lang: viewModel.language),
                        description: LeftoverConfidence.high.localizedDescription(lang: viewModel.language),
                        color: .green
                    ),
                    LegendEntry(
                        title: LeftoverConfidence.medium.localizedLabel(lang: viewModel.language),
                        description: LeftoverConfidence.medium.localizedDescription(lang: viewModel.language),
                        color: .orange
                    )
                ]
            )

            Toggle(viewModel.t("leftovers.onlyHigh"), isOn: $viewModel.leftoversOnlyHighConfidence)
                .toggleStyle(.switch)
                .font(.caption)

            Button {
                viewModel.scanLeftovers()
            } label: {
                Label(
                    viewModel.isScanning ? viewModel.t("leftovers.scanning") : viewModel.t("leftovers.scan"),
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

    private func leftoverRow(_ item: LeftoverItem) -> some View {
        let isChecked = viewModel.selectedLeftoverIDs.contains(item.id)
        return HStack(spacing: 12) {
            Button {
                if isChecked {
                    viewModel.selectedLeftoverIDs.remove(item.id)
                } else {
                    viewModel.selectedLeftoverIDs.insert(item.id)
                }
            } label: {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isChecked ? .pink : .white.opacity(0.35))
                    .padding(2)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(item.inferredAppName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(item.locationKind)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.cyan.opacity(0.18)))
                        .foregroundStyle(.cyan)
                    ExplainedBadge(
                        text: item.confidence.localizedLabel(lang: viewModel.language),
                        explanation: item.confidence.localizedDescription(lang: viewModel.language),
                        color: item.confidence == .high ? .green : .orange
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
            Image(systemName: "bandage")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.35))
            Text(viewModel.t("leftovers.empty.title"))
                .font(.headline)
                .foregroundStyle(.white)
            Text(viewModel.t("leftovers.empty.desc"))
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
                Button(viewModel.t("leftovers.selectHigh")) {
                    viewModel.selectedLeftoverIDs = Set(viewModel.leftoverItems.filter { $0.confidence == .high }.map(\.id))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(viewModel.t("caches.clearSelection")) {
                    viewModel.selectedLeftoverIDs.removeAll()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(viewModel.f("caches.selected", FileSystemHelpers.formatBytes(viewModel.selectedLeftoversBytes)))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(viewModel.f("caches.itemsCount", viewModel.selectedLeftoverIDs.count))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
            }

            Button {
                viewModel.requestDeleteSelectedLeftovers()
            } label: {
                Label(viewModel.t("leftovers.deleteBtn"), systemImage: "trash.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(WashTheme.dangerGradient))
                    .foregroundStyle(.white)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.selectedLeftoverIDs.isEmpty || viewModel.isDeleting || viewModel.isScanning)
            .opacity(viewModel.selectedLeftoverIDs.isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.28))
    }
}
