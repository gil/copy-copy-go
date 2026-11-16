import AppKit
import SwiftUI

@MainActor
final class StatusBarController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()
    private var outsideClickMonitor: Any?

    var isBusy = false {
        didSet { updateIcon() }
    }

    init(content: some View) {
        super.init()
        popover.behavior = .transient
        popover.delegate = self
        let hostingController = NSHostingController(rootView: content)
        hostingController.sizingOptions = .preferredContentSize
        popover.contentViewController = hostingController

        updateIcon()
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(togglePopover)
        }
    }

    func show() {
        guard let button = statusItem.button else { return }
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func close() {
        popover.performClose(nil)
    }

    private func updateIcon() {
        statusItem.button?.image = NSImage(
            systemSymbolName: isBusy ? "hourglass" : "character.bubble",
            accessibilityDescription: "Copy Copy Go"
        )
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            show()
        }
    }
}

extension StatusBarController: NSPopoverDelegate {
    // `.transient` alone stops closing on outside clicks after the settings sheet has been shown.
    func popoverDidShow(_ notification: Notification) {
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.popover.performClose(nil) }
        }
    }

    func popoverDidClose(_ notification: Notification) {
        if let outsideClickMonitor {
            NSEvent.removeMonitor(outsideClickMonitor)
        }
        outsideClickMonitor = nil
    }
}
