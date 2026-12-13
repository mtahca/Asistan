import Cocoa
import SwiftUI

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

private final class NavigationState: ObservableObject {
    @Published var selected = "status"
}

private struct SettingsSidebar: View {
    @ObservedObject var navigation: NavigationState
    let select: (String) -> Void
    private func entry(_ id: String, _ title: String, _ icon: String) -> some View {
        let selected = navigation.selected == id
        return Button { select(id) } label: {
            HStack(spacing: 10) {
                Image(systemName: icon).frame(width: 20).foregroundColor(.accentColor)
                Text(title).fontWeight(selected ? .semibold : .regular).lineLimit(1).minimumScaleFactor(0.9)
                Spacer()
            }.padding(.horizontal, 10).frame(height: 35)
        }.buttonStyle(PanelButton(selected: selected))
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
    private func heading(_ title: String) -> some View {
        Text(title).font(.system(size: 11, weight: .semibold)).foregroundColor(.secondary)
            .padding(.leading, 10).padding(.top, 12).padding(.bottom, 2)
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 10) {
                PhoneMark()
                VStack(alignment: .leading, spacing: 1) {
                    Text("Asistan").font(.system(size: 18, weight: .bold, design: .rounded))
                    Text("Ayarlar").font(.caption).foregroundColor(.secondary)
                }
            }.padding(.horizontal, 8).padding(.vertical, 6)
            heading("Genel")
            entry("status", "Durum", "checkmark.circle")
            entry("mobile", "iPhone ve Odak", "iphone")
            heading("Görüşmeler")
            entry("personal", "Kişiselleştirme", "text.bubble")
            entry("models", "Modeller", "cpu")
            entry("sound", "Ses aygıtları", "speaker.wave.2")
            entry("performance", "Performans", "chart.bar")
            Spacer(minLength: 0)
            Divider().padding(.horizontal, 8)
            entry("setup", "Kurulum", "shippingbox")
        }.padding(12).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private final class SettingsCard: NSView {
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 16, yRadius: 16)
        NSColor.controlBackgroundColor.withAlphaComponent(0.65).setFill()
        path.fill()
        NSColor.separatorColor.setStroke()
        path.stroke()
    }
}

/// Keep the existing pane controllers alive across navigation and window resizing.
final class SettingsWindow: NSObject, NSWindowDelegate, NSTabViewDelegate {
    let window: NSWindow
    private let tabs: NSTabView
    private let navigation = NavigationState()
    private let heading = NSTextField(labelWithString: "")
    private let sidebarWidth: CGFloat = 204
    private var panes: [String: SettingsPane] = [:]
    private var prepared: Set<String> = []

    override init() {
        let height = min(790, max(400, (NSScreen.main?.visibleFrame.height ?? 860) - 70))
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: height), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "Asistan — Ayarlar"; window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 864, height: 420)
        let root = window.contentView!
        tabs = NSTabView(frame: NSRect(x: sidebarWidth, y: 0, width: root.bounds.width - sidebarWidth,
                                       height: height - 55))
        tabs.tabViewType = .noTabsNoBorder
        tabs.drawsBackground = false
        tabs.autoresizingMask = [.width, .height]
        super.init()
        window.delegate = self
        let rail = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: sidebarWidth, height: height))
        rail.material = .sidebar
        rail.autoresizingMask = [.height]
        let sidebar = NSHostingView(rootView: SettingsSidebar(navigation: navigation) { [weak self] id in
            self?.select(id)
        })
        sidebar.frame = rail.bounds
        sidebar.autoresizingMask = [.width, .height]
        rail.addSubview(sidebar)
        root.addSubview(rail)
        heading.frame = NSRect(x: sidebarWidth + (tabs.bounds.width - 620) / 2, y: height - 48, width: 580, height: 30)
        heading.font = .systemFont(ofSize: 22, weight: .bold)
        heading.autoresizingMask = [.minYMargin, .minXMargin, .maxXMargin]
        root.addSubview(heading)
        root.addSubview(tabs)
    }
    func add(_ id: String, _ label: String, _ pane: SettingsPane) {
        guard let content = pane.window.contentView else { return }
        pane.window.contentView = NSView()
        if id == "personal" {
            let area = NSView(frame: tabs.contentRect)
            let card = SettingsCard(frame: area.bounds.insetBy(dx: 20, dy: 10))
            card.autoresizingMask = [.width, .height]
            content.frame = card.bounds
            content.autoresizingMask = [.width, .height]
            card.addSubview(content)
            area.addSubview(card)
            let item = NSTabViewItem(identifier: id)
            item.label = label
            item.view = area
            tabs.addTabViewItem(item)
            pane.window = window
            panes[id] = pane
            return
        }
        let container = NSScrollView(frame: tabs.contentRect)
        container.hasVerticalScroller = true
        container.autohidesScrollers = true
        container.drawsBackground = false
        let document = SettingsDocument(frame: NSRect(x: 0, y: 0, width: container.contentSize.width,
                                                       height: content.frame.height + 34))
        document.autoresizingMask = [.width]
        let card = SettingsCard(frame: NSRect(x: (document.bounds.width - 620) / 2, y: 8,
                                               width: 620, height: content.frame.height + 4))
        card.autoresizingMask = [.minXMargin, .maxXMargin]
        content.setFrameOrigin(NSPoint(x: (card.bounds.width - content.frame.width) / 2, y: 2))
        card.addSubview(content)
        document.addSubview(card)
        container.documentView = document
        let item = NSTabViewItem(identifier: id); item.label = label; item.view = container
        tabs.addTabViewItem(item)
        pane.window = window
        panes[id] = pane
    }
    /// Delegate is set after all tabs exist so building the window prepares nothing.
    func finish() { tabs.delegate = self }
    func select(_ id: String) {
        if tabs.selectedTabViewItem?.identifier as? String != id { tabs.selectTabViewItem(withIdentifier: id) }
        if navigation.selected != id { navigation.selected = id }
        heading.stringValue = tabs.selectedTabViewItem?.label ?? ""
        heading.frame.origin.x = sidebarWidth + (id == "personal" ? 20 : (tabs.bounds.width - 620) / 2)
        prepareIfNeeded(id)
    }
    func show(_ id: String) {
        select(id)
        if !window.isVisible { window.center() }
        window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
    }
    private func prepareIfNeeded(_ id: String) {
        guard !prepared.contains(id), let pane = panes[id] else { return }
        prepared.insert(id); pane.prepare()
    }
    func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        if let id = tabViewItem?.identifier as? String {
            navigation.selected = id
            heading.stringValue = tabViewItem?.label ?? ""
            if id != "performance" { (panes["performance"] as? PerformancePane)?.stopSample() }
            if id == "performance" { prepared.remove(id) }
            prepareIfNeeded(id)
        }
    }
    func windowDidResize(_ notification: Notification) {
        heading.frame.origin.x = sidebarWidth + (navigation.selected == "personal" ? 20 : (tabs.bounds.width - 620) / 2)
    }
    func windowWillClose(_ notification: Notification) {
        prepared.removeAll()
        for pane in panes.values { pane.paneClosed() }
    }
}
