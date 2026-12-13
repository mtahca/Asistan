import Cocoa

/// A settings area built by its own controller; its controls move into the shared window.
protocol SettingsPane: AnyObject {
    var window: NSWindow! { get set }
    /// Loads current values. Called once each time the window opens, when the tab is first shown,
    /// so unsaved edits survive switching tabs.
    func prepare()
    func paneClosed()
}

private final class SettingsDocument: NSView {
    override var isFlipped: Bool { true }
}

/// One window with a tab per settings area instead of five separate windows.
final class SettingsWindow: NSObject, NSWindowDelegate, NSTabViewDelegate {
    let window: NSWindow
    private let tabs: NSTabView
    private var panes: [String: SettingsPane] = [:]
    private var prepared: Set<String> = []

    override init() {
        let height = min(790, max(400, (NSScreen.main?.visibleFrame.height ?? 860) - 70))
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 674, height: height), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "Asistan — Ayarlar"; window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 674, height: 380)
        tabs = NSTabView(frame: window.contentView!.bounds.insetBy(dx: 6, dy: 6))
        tabs.autoresizingMask = [.width, .height]
        super.init()
        window.delegate = self
        window.contentView!.addSubview(tabs)
    }
    func add(_ id: String, _ label: String, _ pane: SettingsPane) {
        guard let content = pane.window.contentView else { return }
        pane.window.contentView = NSView()
        let container = NSScrollView(frame: tabs.contentRect)
        container.hasVerticalScroller = true
        container.autohidesScrollers = true
        container.drawsBackground = false
        let document = SettingsDocument(frame: NSRect(x: 0, y: 0, width: container.contentSize.width,
                                                       height: content.frame.height + 12))
        document.autoresizingMask = [.width]
        content.setFrameOrigin(NSPoint(x: (document.bounds.width - content.frame.width) / 2, y: 6))
        content.autoresizingMask = [.minXMargin, .maxXMargin]
        document.addSubview(content)
        container.documentView = document
        let item = NSTabViewItem(identifier: id); item.label = label; item.view = container
        tabs.addTabViewItem(item)
        pane.window = window
        panes[id] = pane
    }
    /// Delegate is set after all tabs exist so building the window prepares nothing.
    func finish() { tabs.delegate = self }
    func show(_ id: String) {
        if tabs.selectedTabViewItem?.identifier as? String != id { tabs.selectTabViewItem(withIdentifier: id) }
        prepareIfNeeded(id)
        if !window.isVisible { window.center() }
        window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
    }
    private func prepareIfNeeded(_ id: String) {
        guard !prepared.contains(id), let pane = panes[id] else { return }
        prepared.insert(id); pane.prepare()
    }
    func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        if let id = tabViewItem?.identifier as? String {
            if id != "performance" { (panes["performance"] as? PerformancePane)?.stopSample() }
            if id == "performance" { prepared.remove(id) }
            prepareIfNeeded(id)
        }
    }
    func windowWillClose(_ notification: Notification) {
        prepared.removeAll()
        for pane in panes.values { pane.paneClosed() }
    }
}
