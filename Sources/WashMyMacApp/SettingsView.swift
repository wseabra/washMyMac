import SwiftUI
import WashMyMacCore

struct SettingsView: View {
    @Bindable var viewModel: CleanerViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.t("settings.title"))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(viewModel.t("settings.desc"))
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.68))
                }

                languageCard
                permissionsCard
                scanPreferencesCard
            }
            .padding(28)
            .frame(maxWidth: 820, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var languageCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(viewModel.t("settings.lang.section"), systemImage: "globe")
                .font(.headline)
                .foregroundStyle(.white)

            Text(viewModel.t("settings.lang.desc"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.68))

            HStack(spacing: 10) {
                languageOption(.system, title: viewModel.t("settings.lang.auto"), icon: "sparkles")
                languageOption(.english, title: "English", icon: "character.book.closed")
                languageOption(.portuguese, title: "Português (BR)", icon: "character.book.closed.fill")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 16)
    }

    private func languageOption(_ option: AppLanguage, title: String, icon: String) -> some View {
        let isSelected = viewModel.language == option
        return Button {
            viewModel.language = option
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.subheadline.weight(isSelected ? .semibold : .medium))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(isSelected ? AnyShapeStyle(WashTheme.accentGradient) : AnyShapeStyle(Color.white.opacity(0.07)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(isSelected ? Color.white.opacity(0.35) : Color.white.opacity(0.08), lineWidth: 1)
            )
            .foregroundStyle(.white)
            .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var permissionsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(viewModel.t("settings.perm.section"), systemImage: "lock.shield.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                HStack(spacing: 6) {
                    Circle()
                        .fill(viewModel.hasFullDiskAccess ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(viewModel.hasFullDiskAccess ? viewModel.t("perm.status.granted") : viewModel.t("perm.status.missing"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(viewModel.hasFullDiskAccess ? .green : .orange)
                }
            }

            Text(viewModel.t("perm.subtitle"))
                .font(.caption)
                .foregroundStyle(.white.opacity(0.68))
                .fixedSize(horizontal: false, vertical: true)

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

                Button {
                    viewModel.showPermissionsGuide = true
                } label: {
                    Label(viewModel.t("settings.perm.openGuide"), systemImage: "list.number")
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(viewModel.t("perm.btn.recheck")) {
                    viewModel.refreshDiskInfo()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 16)
    }

    private var scanPreferencesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(viewModel.t("settings.scan.section"), systemImage: "slider.horizontal.3")
                .font(.headline)
                .foregroundStyle(.white)

            Toggle(viewModel.t("settings.scan.devCaches"), isOn: $viewModel.includeDeveloperCaches)
                .toggleStyle(.switch)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))

            Divider().overlay(Color.white.opacity(0.08))

            Toggle(viewModel.t("settings.scan.highOnly"), isOn: $viewModel.leftoversOnlyHighConfidence)
                .toggleStyle(.switch)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))

            Divider().overlay(Color.white.opacity(0.08))

            HStack {
                Text(viewModel.t("settings.scan.dupMin"))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                HStack(spacing: 6) {
                    minSizeChip(label: "1 KB", kb: 1)
                    minSizeChip(label: "64 KB", kb: 64)
                    minSizeChip(label: "1 MB", kb: 1024)
                    minSizeChip(label: "10 MB", kb: 10_240)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(cornerRadius: 16)
    }

    private func minSizeChip(label: String, kb: Int) -> some View {
        let isSelected = viewModel.duplicateMinSizeKB == kb
        return Button {
            viewModel.duplicateMinSizeKB = kb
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
}
