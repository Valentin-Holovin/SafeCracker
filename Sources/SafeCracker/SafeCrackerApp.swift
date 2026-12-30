import AppKit
import SwiftUI

@main
struct SafeCrackerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var engine = SafeGameEngine()

    var body: some Scene {
        WindowGroup {
            ContentView(engine: engine)
                .background(WindowAccessor(isPinnedOnTop: engine.isPinnedOnTop))
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

/// Configures the compact macOS gadget window once and only updates floating level on actual toggle.
struct WindowAccessor: NSViewRepresentable {
    let isPinnedOnTop: Bool

    final class Coordinator {
        var isConfigured = false
        var lastPinned: Bool?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            if let window = view.window {
                configureWindowOnce(window, coordinator: context.coordinator)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let window = nsView.window {
            configureWindowOnce(window, coordinator: context.coordinator)
        }
    }

    private func configureWindowOnce(_ window: NSWindow, coordinator: Coordinator) {
        if !coordinator.isConfigured {
            coordinator.isConfigured = true
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isMovableByWindowBackground = true
            window.backgroundColor = NSColor(red: 0.09, green: 0.11, blue: 0.16, alpha: 1.0)
            window.standardWindowButton(.zoomButton)?.isEnabled = false
            window.isOpaque = true
        }
        if coordinator.lastPinned != isPinnedOnTop {
            coordinator.lastPinned = isPinnedOnTop
            window.level = isPinnedOnTop ? .floating : .normal
        }
    }
}
