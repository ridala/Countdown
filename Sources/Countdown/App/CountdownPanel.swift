import AppKit
import SwiftUI

@MainActor
final class CountdownPanel: NSPanel {
    private let display: NSScreen
    private let statusBarInset: CGFloat
    private var outsideClickMonitor: Any?

    override var canBecomeKey: Bool { true }

    init(screen: NSScreen, statusBarInset: CGFloat) {
        self.display = screen
        self.statusBarInset = statusBarInset
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        title = "Countdown"
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        isReleasedWhenClosed = false
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    }

    func show(store: CountdownStore, statusButton: NSStatusBarButton) {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let content = CountdownPopoverView(store: store)
            .background(.regularMaterial, in: shape)
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(.primary.opacity(0.12), lineWidth: 1)
                    .allowsHitTesting(false)
            }
            .onGeometryChange(for: CGSize.self, of: { $0.size }) { [weak self] size in
                self?.place(contentSize: size)
            }

        let controller = NSHostingController(rootView: content)
        controller.sizingOptions = []
        contentViewController = controller
        place(contentSize: controller.view.fittingSize)
        makeKeyAndOrderFront(nil)

        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self, weak statusButton] event in
            let point = event.window?.convertPoint(toScreen: event.locationInWindow) ?? event.locationInWindow
            // The status item handles its own toggle on mouse up.
            guard statusButton?.frameOnScreen?.contains(point) != true else { return }
            self?.close()
        }
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, event.charactersIgnoringModifiers == "\u{1B}" {
            close()
            return
        }
        super.sendEvent(event)
    }

    override func close() {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
            self.outsideClickMonitor = nil
        }
        super.close()
    }

    private func place(contentSize: CGSize) {
        guard contentSize.width > 0, contentSize.height > 0 else { return }

        let margin: CGFloat = 12
        let visibleFrame = display.visibleFrame
        // Reserve menu bar space even when macOS is configured to hide it.
        let menuBarHeight = max(statusBarInset, NSStatusBar.system.thickness, display.safeAreaInsets.top)
        let top = min(visibleFrame.maxY, display.frame.maxY - menuBarHeight) - margin
        let targetFrame = CGRect(
            x: visibleFrame.maxX - contentSize.width - margin,
            y: top - contentSize.height,
            width: contentSize.width,
            height: contentSize.height
        )

        guard frame != targetFrame else { return }
        setFrame(targetFrame, display: true)
        invalidateShadow()
    }
}

extension NSStatusBarButton {
    var frameOnScreen: CGRect? {
        window?.convertToScreen(convert(bounds, to: nil))
    }
}
