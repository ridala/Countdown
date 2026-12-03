import AppKit
import Combine
import CountdownCore

@main
@MainActor
final class CountdownApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let store = CountdownStore()
    private var panel: CountdownPanel?
    private var statusItem: NSStatusItem?
    private var snapshotObservation: AnyCancellable?

    static func main() {
        let application = NSApplication.shared
        let delegate = CountdownApp()
        application.delegate = delegate
        withExtendedLifetime(delegate) {
            application.run()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        installMainMenu()

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem = item
        item.button?.target = self
        item.button?.action = #selector(togglePanel)
        item.button?.imagePosition = .imageLeft

        snapshotObservation = store.$snapshot.sink { [weak self] snapshot in
            self?.updateStatusItem(for: snapshot)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        store.commitOrRevertAllInputs()
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        panel?.close()
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu(title: "Countdown")
        appMenu.addItem(withTitle: "Quit Countdown", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)
        NSApp.mainMenu = mainMenu
    }

    private func updateStatusItem(for snapshot: CountdownSnapshot) {
        guard let button = statusItem?.button else { return }
        button.title = snapshot.menuBarTitle
        button.image = NSImage(
            systemSymbolName: snapshot.isCompleted ? "checkmark.circle" : "calendar",
            accessibilityDescription: nil
        )
        button.setAccessibilityLabel(snapshot.menuBarAccessibilityLabel)
    }

    @objc private func togglePanel() {
        if let panel {
            panel.close()
            return
        }
        guard let button = statusItem?.button else { return }
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) }
            ?? button.window?.screen
            ?? NSScreen.main
        guard let screen else { return }

        var statusBarInset = button.bounds.height
        if button.window?.screen?.frame == screen.frame, let buttonFrame = button.frameOnScreen {
            statusBarInset = max(statusBarInset, screen.frame.maxY - buttonFrame.minY)
        }

        let panel = CountdownPanel(screen: screen, statusBarInset: statusBarInset)
        panel.delegate = self
        self.panel = panel
        panel.show(store: store, statusButton: button)
    }

    func windowWillClose(_ notification: Notification) {
        guard let closingPanel = notification.object as? CountdownPanel, closingPanel === panel else { return }
        store.commitOrRevertAllInputs()
        panel = nil
    }
}
