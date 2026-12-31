import SwiftUI
import WashMyMacCore

struct ActivityLogView: View {
    @Bindable var viewModel: CleanerViewModel
    @State private var expandedIDs: Set<UUID> = []
    @State private var showClearAlert = false

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            filterBar

            if let feedback = viewModel.exportFeedbackMessage {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(feedback)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    Button {
                        viewModel.exportFeedbackMessage = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2.weight(.bold))
                            .padding(4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white.opacity(0.7))
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 8)
                .background(Color.green.opacity(0.18))
            }

            Divider().overlay(Color.white.opacity(0.08))

            if viewModel.filteredActivityLogs.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.filteredActivityLogs) { entry in
                            logCard(entry)
                        }
                    }
                    .padding(20)
                }
            }
        }
        .alert(viewModel.t("log.clearConfirm.title"), isPresented: $showClearAlert) {
            Button(viewModel.t("confirm.cancel"), role: .cancel) {}
            Button(viewModel.t("log.clear"), role: .destructive) {
                viewModel.clearActivityLogs()
            }
        } message: {
            Text(viewModel.t("log.clearConfirm.desc"))
        }
    }

    private var headerBar: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.t("log.title"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(viewModel.t("log.desc"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()

            Button {
                viewModel.exportLogsAsText()
            } label: {
                Label(viewModel.t("log.exportLog"), systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(viewModel.filteredActivityLogs.isEmpty)

            Button {
                viewModel.exportLogsAsJSON()
            } label: {
                Label(viewModel.t("log.exportJSON"), systemImage: "curlybraces")
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.filteredActivityLogs.isEmpty)

            Button {
                showClearAlert = true
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.bordered)
            .disabled(viewModel.activityLogs.isEmpty)
            .help(viewModel.t("log.clear"))
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }

    private var filterBar: some View {
        HStack(spacing: 8) {
            categoryChip(title: viewModel.t("log.filter.all"), category: nil)
            ForEach(CleanupActionCategory.allCases) { category in
                categoryChip(title: category.localizedTitle(lang: viewModel.language), category: category)
            }

            Spacer()

            TextField(viewModel.t("log.search"), text: $viewModel.logSearchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 220)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func categoryChip(title: String, category: CleanupActionCategory?) -> some View {
        let isSelected = viewModel.logCategoryFilter == category
        return Button {
            viewModel.logCategoryFilter = category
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

    private func logCard(_ entry: ActivityLogEntry) -> some View {
        let isExpanded = expandedIDs.contains(entry.id)

        return VStack(alignment: .leading, spacing: 10) {
            Button {
                if isExpanded {
                    expandedIDs.remove(entry.id)
                } else {
                    expandedIDs.insert(entry.id)
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: icon(for: entry.category))
                        .font(.body)
                        .foregroundStyle(.cyan)
                        .frame(width: 26)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(entry.summary)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                            Text(entry.category.localizedTitle(lang: viewModel.language))
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.white.opacity(0.1)))
                                .foregroundStyle(.white.opacity(0.85))
                        }

                        HStack(spacing: 10) {
                            Text(entry.timestamp.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2)
                                .foregroundStyle(.white.opacity(0.55))
                            Text(viewModel.f("log.deletedCount", entry.deletedCount))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.green)
                            if entry.failedCount > 0 {
                                Text(viewModel.f("log.failedCount", entry.failedCount))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    Spacer()

                    Text(FileSystemHelpers.formatBytes(entry.freedBytes))
                        .font(.subheadline.monospacedDigit().weight(.bold))
                        .foregroundStyle(.white)

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                Divider().overlay(Color.white.opacity(0.08))

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(entry.items) { item in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: item.status == .deleted ? "checkmark.circle.fill" : "xmark.octagon.fill")
                                .font(.caption)
                                .foregroundStyle(item.status == .deleted ? .green : .red)
                                .padding(.top, 1)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.path)
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(.white.opacity(0.85))
                                    .textSelection(.enabled)
                                if let reason = item.errorReason, !reason.isEmpty {
                                    Text(reason)
                                        .font(.caption2)
                                        .foregroundStyle(.orange)
                                }
                            }

                            Spacer()

                            if item.status == .deleted {
                                Text(FileSystemHelpers.formatBytes(item.sizeBytes))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.white.opacity(0.65))
                            }
                        }
                    }

                    HStack {
                        Spacer()
                        Button {
                            viewModel.exportLogsAsText(entries: [entry])
                        } label: {
                            Label(viewModel.t("log.exportEntry"), systemImage: "square.and.arrow.up")
                                .font(.caption)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(.top, 4)
                }
            }
        }
        .padding(16)
        .glassCard(cornerRadius: 14)
    }

    private func icon(for category: CleanupActionCategory) -> String {
        switch category {
        case .caches: return "flame.fill"
        case .uninstaller: return "square.stack.3d.up.slash.fill"
        case .leftovers: return "bandage.fill"
        case .duplicates: return "doc.on.doc.fill"
        case .downloads: return "arrow.down.circle.fill"
        case .devArtifacts: return "terminal.fill"
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.35))
            Text(viewModel.t("log.empty.title"))
                .font(.headline)
                .foregroundStyle(.white)
            Text(viewModel.t("log.empty.desc"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
