import AppKit
import SwiftUI
import WashMyMacCore

private final class CleanerLockWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func keyDown(with event: NSEvent) {
        // Swallow all key events while cleaning
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        // Swallow Command shortcuts (Cmd+Q, Cmd+W, Cmd+H, etc.)
        return true
    }
}

@MainActor
final class ScreenKeyboardCleanerController {
    private var lockWindows: [NSWindow] = []
    private var keyEventMonitor: Any?
    private var previousPresentationOptions: NSApplication.PresentationOptions = []
    private(set) var isActive: Bool = false

    func start(language: AppLanguage, onFinish: @escaping @MainActor () -> Void) {
        guard !isActive else { return }
        isActive = true

        previousPresentationOptions = NSApp.presentationOptions
        NSApp.presentationOptions = [
            .hideDock,
            .hideMenuBar,
            .disableProcessSwitching,
            .disableHideApplication,
            .disableSessionTermination
        ]

        keyEventMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .keyUp, .flagsChanged, .systemDefined]
        ) { _ in
            return nil
        }

        let screens = NSScreen.screens
        let primaryScreen = NSScreen.main ?? screens.first

        for screen in screens {
            let window = CleanerLockWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            // CRITICAL: Prevent AppKit from over-releasing the window when closed/dismissed under ARC!
            window.isReleasedWhenClosed = false
            window.setFrame(screen.frame, display: true)
            window.backgroundColor = .black
            window.isOpaque = true
            window.hasShadow = false
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.ignoresMouseEvents = false

            if screen == primaryScreen {
                let unlockView = SlideToUnlockCleanerView(
                    slideText: L10n.t("screenCleaner.slideToUnlock", lang: language),
                    hintText: L10n.t("screenCleaner.hint", lang: language),
                    onUnlock: { [weak self] in
                        // Defer teardown to the next runloop turn so the gesture & SwiftUI view finish cleanly
                        DispatchQueue.main.async {
                            self?.stop()
                            onFinish()
                        }
                    }
                )
                window.contentView = NSHostingView(rootView: unlockView)
            } else {
                window.contentView = NSHostingView(rootView: Color.black.ignoresSafeArea())
            }

            lockWindows.append(window)
            window.makeKeyAndOrderFront(nil)
        }

        NSApp.activate(ignoringOtherApps: true)
        lockWindows.first?.makeKeyAndOrderFront(nil)
    }

    func stop() {
        guard isActive else { return }
        isActive = false

        if let monitor = keyEventMonitor {
            NSEvent.removeMonitor(monitor)
            keyEventMonitor = nil
        }

        NSApp.presentationOptions = previousPresentationOptions

        let windowsToDismiss = lockWindows
        lockWindows.removeAll()

        for window in windowsToDismiss {
            window.orderOut(nil)
            window.contentView = nil
        }

        NSApp.activate(ignoringOtherApps: true)
        if let mainWindow = NSApp.windows.first(where: { !($0 is CleanerLockWindow) && $0.canBecomeKey }) {
            mainWindow.makeKeyAndOrderFront(nil)
        }
    }
}

struct SlideToUnlockCleanerView: View {
    let slideText: String
    let hintText: String
    let onUnlock: () -> Void

    @State private var dragOffset: CGFloat = 0
    @State private var isDragging: Bool = false
    @State private var didTriggerUnlock: Bool = false

    private let trackWidth: CGFloat = 330
    private let trackHeight: CGFloat = 62
    private let knobDiameter: CGFloat = 52
    private let trackPadding: CGFloat = 5

    private var maxTravel: CGFloat {
        trackWidth - knobDiameter - (trackPadding * 2)
    }

    private var progress: CGFloat {
        guard maxTravel > 0 else { return 0 }
        return min(1, max(0, dragOffset / maxTravel))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack {
                Spacer()

                VStack(spacing: 16) {
                    Text(hintText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.white.opacity(isDragging ? 0.45 : 0.22))
                        .animation(.easeInOut(duration: 0.2), value: isDragging)

                    slideTrack
                }
                .padding(.bottom, 58)
            }
        }
    }

    private var slideTrack: some View {
        ZStack(alignment: .leading) {
            Capsule()
                .fill(Color.white.opacity(isDragging ? 0.11 : 0.07))
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(isDragging ? 0.26 : 0.15), lineWidth: 1)
                )
                .frame(width: trackWidth, height: trackHeight)

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.08),
                            Color.white.opacity(0.22)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(
                    width: max(knobDiameter, knobDiameter + dragOffset + trackPadding),
                    height: trackHeight - 6
                )
                .padding(.leading, 3)
                .opacity(progress > 0.01 ? 1 : 0)

            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let shimmerPhase = CGFloat((t * 0.55).truncatingRemainder(dividingBy: 1.0))

                Text(slideText)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .tracking(0.3)
                    .foregroundStyle(
                        LinearGradient(
                            stops: [
                                .init(color: Color.white.opacity(0.28), location: max(0, shimmerPhase - 0.22)),
                                .init(color: Color.white.opacity(0.88), location: shimmerPhase),
                                .init(color: Color.white.opacity(0.28), location: min(1, shimmerPhase + 0.22))
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: trackWidth, alignment: .center)
                    .padding(.leading, 22)
                    .opacity(Double(max(0, 1.0 - progress * 2.2)))
            }
            .allowsHitTesting(false)

            ZStack {
                Circle()
                    .fill(Color.white.opacity(isDragging ? 0.34 : 0.22))
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white.opacity(isDragging ? 0.72 : 0.42), lineWidth: 1.5)
                    )
                    .shadow(color: Color.white.opacity(isDragging ? 0.25 : 0.08), radius: 8)

                Image(systemName: "chevron.right.2")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(isDragging ? 0.95 : 0.72))
            }
            .frame(width: knobDiameter, height: knobDiameter)
            .contentShape(Circle())
            .offset(x: trackPadding + dragOffset)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard !didTriggerUnlock else { return }
                        isDragging = true
                        dragOffset = min(maxTravel, max(0, value.translation.width))
                    }
                    .onEnded { _ in
                        guard !didTriggerUnlock else { return }
                        if progress >= 0.88 {
                            didTriggerUnlock = true
                            dragOffset = maxTravel
                            onUnlock()
                        } else {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                                dragOffset = 0
                                isDragging = false
                            }
                        }
                    }
            )
        }
        .frame(width: trackWidth, height: trackHeight)
    }
}
