import SwiftUI
import WashMyMacCore

struct DuplicatesView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            foldersBar
            Divider().overlay(Color.white.opacity(0.08))

            if viewModel.duplicateGroups.isEmpty && !viewModel.isScanning {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.duplicateGroups) { group in
                            duplicateGroupCard(group)
                        }
                    }
                    .padding(20)
                }
            }

            bottomActionBar
        }
    }

    private var headerBar: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.t("dups.title"))
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(viewModel.t("dups.desc"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.68))
            }

            Spacer()

            HStack(spacing: 6) {
                Text(viewModel.t("dups.min"))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
                Picker("", selection: $viewModel.duplicateMinSizeKB) {
                    Text("1 KB").tag(1)
                    Text("64 KB").tag(64)
                    Text("1 MB").tag(1024)
                    Text("10 MB").tag(10_240)
                }
                .labelsHidden()
                .frame(width: 90)
            }

            Button {
                viewModel.scanDuplicates()
            } label: {
                Label(
                    viewModel.isScanning ? viewModel.t("dups.scanning") : viewModel.t("dups.scan"),
                    systemImage: "arrow.clockwise"
                )
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(viewModel.isScanning || viewModel.isDeleting || viewModel.duplicateDirectories.isEmpty)
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }

    private var foldersBar: some View {
        HStack(spacing: 8) {
            Text(viewModel.t("dups.folders"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(viewModel.duplicateDirectories, id: \.self) { dir in
                        HStack(spacing: 4) {
                            Image(systemName: "folder.fill")
                                .font(.caption2)
                                .foregroundStyle(.cyan)
                            Text(dir.lastPathComponent)
                                .font(.caption)
                                .foregroundStyle(.white)
                            Button {
                                viewModel.removeDuplicateFolder(dir)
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
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.09)))
                    }
                }
            }

            Button {
                viewModel.addDuplicateFolder()
            } label: {
                Label(viewModel.t("dups.addFolder"), systemImage: "plus")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func duplicateGroupCard(_ group: DuplicateGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "doc.on.doc.fill")
                    .foregroundStyle(.mint)
                Text(group.displayName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(viewModel.f("dups.copies", group.files.count))
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.mint.opacity(0.2)))
                    .foregroundStyle(.mint)
                Spacer()
                Text(viewModel.f(
                    "dups.eachReclaim",
                    FileSystemHelpers.formatBytes(group.fileSize),
                    FileSystemHelpers.formatBytes(group.reclaimableSize)
                ))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.white.opacity(0.75))
            }

            Divider().overlay(Color.white.opacity(0.08))

            ForEach(group.files) { file in
                let isSelected = viewModel.selectedDuplicateFileIDs.contains(file.id)
                let selectedInGroup = group.files.filter { viewModel.selectedDuplicateFileIDs.contains($0.id) }.count
                let isLastUnselected = !isSelected && (selectedInGroup + 1 >= group.files.count)

                HStack(spacing: 10) {
                    Button {
                        viewModel.toggleDuplicateFile(file, in: group)
                    } label: {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : (isLastUnselected ? "shield.fill" : "circle"))
                            .font(.body)
                            .foregroundStyle(isSelected ? .pink : (isLastUnselected ? .green : .white.opacity(0.35)))
                            .padding(2)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(isLastUnselected)
                    .help(isLastUnselected ? viewModel.t("dups.protectedHelp") : viewModel.t("dups.selectHelp"))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(file.url.lastPathComponent)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(file.url.deletingLastPathComponent().path)
                            .font(.caption2.monospaced())
                            .foregroundStyle(.white.opacity(0.55))
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }

                    Spacer()

                    if !isSelected {
                        ExplainedBadge(
                            text: viewModel.t("badge.keep"),
                            explanation: viewModel.t("badge.keep.desc"),
                            color: .green
                        )
                    } else {
                        ExplainedBadge(
                            text: viewModel.t("badge.remove"),
                            explanation: viewModel.t("badge.remove.desc"),
                            color: .red
                        )
                    }

                    if let modDate = file.modificationDate {
                        Text(modDate.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.55))
                    }

                    Button {
                        viewModel.revealInFinder(file.url)
                    } label: {
                        Image(systemName: "folder")
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(viewModel.t("common.revealFinder"))
                }
                .padding(.vertical, 3)
            }
        }
        .padding(16)
        .glassCard(cornerRadius: 14)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.on.doc")
                .font(.system(size: 44))
                .foregroundStyle(.white.opacity(0.35))
            Text(viewModel.t("dups.empty.title"))
                .font(.headline)
                .foregroundStyle(.white)
            Text(viewModel.t("dups.empty.desc"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.65))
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
                Button(viewModel.t("dups.keepOldest")) {
                    viewModel.autoSelectDuplicates(keepOldest: true)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(viewModel.t("dups.keepNewest")) {
                    viewModel.autoSelectDuplicates(keepOldest: false)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(viewModel.t("caches.clearSelection")) {
                    viewModel.selectedDuplicateFileIDs.removeAll()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(viewModel.f("caches.selected", FileSystemHelpers.formatBytes(viewModel.selectedDuplicatesBytes)))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text(viewModel.f("dups.copiesSelected", viewModel.selectedDuplicateFileIDs.count))
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.65))
            }

            Button {
                viewModel.requestDeleteSelectedDuplicates()
            } label: {
                Label(viewModel.t("dups.deleteBtn"), systemImage: "trash.fill")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(WashTheme.dangerGradient))
                    .foregroundStyle(.white)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(viewModel.selectedDuplicateFileIDs.isEmpty || viewModel.isDeleting || viewModel.isScanning)
            .opacity(viewModel.selectedDuplicateFileIDs.isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.28))
    }
}
