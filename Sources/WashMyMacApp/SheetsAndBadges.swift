import AppKit
import SwiftUI
import WashMyMacCore

// MARK: - Interactive Badge Pill with Tooltip & Explanation Popover

struct ExplainedBadge: View {
    let text: String
    let explanation: String
    let color: Color
    @State private var showPopover = false

    var body: some View {
        Button {
            showPopover.toggle()
        } label: {
            HStack(spacing: 4) {
                Text(text)
                    .font(.caption2.weight(.semibold))
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 9, weight: .semibold))
                    .opacity(0.8)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(Capsule().fill(color.opacity(0.22)))
            .foregroundStyle(color)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(explanation)
        .popover(isPresented: $showPopover, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                Text(text)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(color)
                Text(explanation)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(width: 260)
        }
    }
}

struct LegendEntry: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let color: Color
}

struct BadgeLegendButton: View {
    let buttonTitle: String
    let popoverTitle: String
    let entries: [LegendEntry]
    @State private var showLegend = false

    var body: some View {
        Button {
            showLegend.toggle()
        } label: {
            Label(buttonTitle, systemImage: "info.circle")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.white.opacity(0.09)))
                .foregroundStyle(.white.opacity(0.85))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showLegend, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 12) {
                Text(popoverTitle)
                    .font(.headline)

                ForEach(entries) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.title)
                            .font(.caption.weight(.bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(entry.color.opacity(0.22)))
                            .foregroundStyle(entry.color)
                        Text(entry.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(16)
            .frame(width: 320)
        }
    }
}

// MARK: - Full Errors Report Sheet

struct DeletionErrorsSheet: View {
    let report: DeletionReport
    @Bindable var viewModel: CleanerViewModel
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.2))
                        .frame(width: 44, height: 44)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.t("errors.title"))
                        .font(.headline)
                    HStack(spacing: 10) {
                        Text(viewModel.f("errors.freed", FileSystemHelpers.formatBytes(report.freedBytes), report.deletedURLs.count))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                        Text("•")
                            .foregroundStyle(.secondary)
                        Text(viewModel.f("errors.failedCount", report.failures.count))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }
            }

            HStack(spacing: 10) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(.yellow)
                Text(viewModel.t("errors.permissionHint"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button(viewModel.t("errors.btn.permissionsGuide")) {
                    viewModel.showErrorsSheet = false
                    viewModel.showPermissionsGuide = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .controlSize(.small)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.orange.opacity(0.12)))

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(report.failures) { failure in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "xmark.octagon.fill")
                                .font(.caption)
                                .foregroundStyle(.red)
                                .padding(.top, 2)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(failure.url.path)
                                    .font(.system(.caption, design: .monospaced).weight(.semibold))
                                    .textSelection(.enabled)
                                Text(failure.reason)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Spacer()

                            Button {
                                viewModel.revealInFinder(failure.url)
                            } label: {
                                Image(systemName: "folder")
                                    .foregroundStyle(.secondary)
                                    .padding(4)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .help(viewModel.t("common.revealFinder"))
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.05)))
                    }
                }
            }
            .frame(minHeight: 220, maxHeight: 340)

            HStack {
                Button {
                    let text = report.failures
                        .map { "\($0.url.path)\n  -> \($0.reason)" }
                        .joined(separator: "\n\n")
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                    copied = true
                } label: {
                    Label(
                        copied ? viewModel.t("errors.btn.copied") : viewModel.t("errors.btn.copy"),
                        systemImage: copied ? "checkmark" : "doc.on.doc"
                    )
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(viewModel.t("errors.btn.close")) {
                    viewModel.showErrorsSheet = false
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(24)
        .frame(width: 640)
    }
}

// MARK: - Permissions Guide Sheet

struct PermissionsGuideSheet: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.22))
                        .frame(width: 44, height: 44)
                    Image(systemName: "lock.shield.fill")
                        .font(.title3)
                        .foregroundStyle(.cyan)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.t("perm.title"))
                        .font(.headline)
                    HStack(spacing: 6) {
                        Circle()
                            .fill(viewModel.hasFullDiskAccess ? Color.green : Color.orange)
                            .frame(width: 8, height: 8)
                        Text(viewModel.hasFullDiskAccess ? viewModel.t("perm.status.granted") : viewModel.t("perm.status.missing"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(viewModel.hasFullDiskAccess ? .green : .orange)
                    }
                }
            }

            Text(viewModel.t("perm.subtitle"))
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 12) {
                stepCard(title: viewModel.t("perm.step1.title"), desc: viewModel.t("perm.step1.desc"), icon: "gearshape.fill")
                stepCard(title: viewModel.t("perm.step2.title"), desc: viewModel.t("perm.step2.desc"), icon: "plus.app.fill")
                stepCard(title: viewModel.t("perm.step3.title"), desc: viewModel.t("perm.step3.desc"), icon: "switch.2")
            }

            VStack(alignment: .leading, spacing: 4) {
                Label(viewModel.t("perm.note.title"), systemImage: "info.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.orange)
                Text(viewModel.t("perm.note.desc"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.orange.opacity(0.1)))

            HStack(spacing: 10) {
                Button {
                    viewModel.openFullDiskAccessSettings()
                } label: {
                    Label(viewModel.t("perm.btn.openSettings"), systemImage: "arrow.up.forward.app")
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)

                Button {
                    viewModel.revealSelfAppInFinder()
                } label: {
                    Label(viewModel.t("perm.btn.revealApp"), systemImage: "folder")
                }
                .buttonStyle(.bordered)

                Button(viewModel.t("perm.btn.recheck")) {
                    viewModel.refreshDiskInfo()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(viewModel.t("perm.btn.close")) {
                    viewModel.showPermissionsGuide = false
                }
                .keyboardShortcut(.cancelAction)
            }
        }
        .padding(24)
        .frame(width: 620)
    }

    private func stepCard(title: String, desc: String, icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.cyan)
                .frame(width: 24, height: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.05)))
    }
}
