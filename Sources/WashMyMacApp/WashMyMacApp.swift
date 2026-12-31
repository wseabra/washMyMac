import SwiftUI
import AppKit

@main
struct WashMyMacApp: App {
    @State private var viewModel = CleanerViewModel()

    init() {
        // Ensure the app activates cleanly even when launched directly via `swift run`
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
                .preferredColorScheme(.dark)
                .frame(minWidth: 1020, minHeight: 680)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1180, height: 760)
    }
}
