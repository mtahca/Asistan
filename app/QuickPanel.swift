import SwiftUI
import AppKit

struct PanelState: Equatable {
    var status = "Asistan hazır"
    var mode: AnswerMode = .ask
    var connected = 0
    var mobile = false
    var active = false
    var takeover = false
    var lastNote = false
    var clock = ""
    var autoLive = true
    var login = false
}

final class PanelModel: ObservableObject {
    @Published var state = PanelState()
    var recent: [RecentNote] = []
}

struct PhoneMark: View {
    var body: some View {
        Image(systemName: "phone.fill")
            .font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
            .frame(width: 38, height: 38)
            .background(LinearGradient(colors: [.blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}

struct PanelButton: ButtonStyle {
    var selected = false
    var tint = Color.accentColor
    func makeBody(configuration: Configuration) -> some View {
        Surface(label: configuration.label, selected: selected, tint: tint, pressed: configuration.isPressed)
    }
    private struct Surface: View {
        let label: ButtonStyleConfiguration.Label
        let selected: Bool
        let tint: Color
        let pressed: Bool
        private final class Hover: ObservableObject {
            @Published var active = false
        }
        @StateObject private var hover = Hover()
        var body: some View {
            label.contentShape(Rectangle())
                .foregroundColor(selected ? tint : .primary)
                .background(RoundedRectangle(cornerRadius: 9)
                    .fill(selected ? tint.opacity(pressed ? 0.24 : 0.15) : Color.primary.opacity(pressed ? 0.13 : hover.active ? 0.07 : 0)))
                .onHover { hover.active = $0 }
        }
    }
}

private extension View {
    func panelCard() -> some View {
        background(RoundedRectangle(cornerRadius: 13).fill(Color.primary.opacity(0.045)))
            .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(Color.primary.opacity(0.09)))
    }
}

struct QuickPanel: View {
    @ObservedObject var model: PanelModel
    let app: AppDelegate
    private var state: PanelState { model.state }
    private var modes: [(AnswerMode, String, String)] {
        [(.off, "pause.fill", "Kapalı"), (.ask, "hand.raised.fill", "Bana sor"),
         (.focus, "moon.fill", "Odak"), (.always, "phone.fill", "Otomatik")]
    }
    private var hint: String {
        switch state.mode {
        case .off: return "Gelen aramaları Asistan karşılamaz."
        case .ask: return "Her aramada kararı siz verirsiniz."
        case .focus: return "Odak açıkken Asistan otomatik yanıtlar."
        case .always: return "Tüm aramaları Asistan otomatik yanıtlar."
        }
    }
    private func run(_ action: () -> Void) {
        app.quickPopover.performClose(nil)
        action()
    }
    private func row(_ title: String, _ icon: String, detail: String = "", action: @escaping () -> Void) -> some View {
        Button { run(action) } label: {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 15, weight: .medium))
                    .foregroundColor(.accentColor).frame(width: 20)
                Text(title).fontWeight(.medium)
                Spacer()
                Text(detail).font(.caption).foregroundColor(.secondary)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundColor(.secondary)
            }.padding(.horizontal, 10).frame(height: 38)
        }.buttonStyle(PanelButton())
    }
    private var options: some View {
        Menu {
            Button(state.mode == .off ? "Sürdür" : "Duraklat") { app.togglePaused() }.keyboardShortcut("p")
            Button("Canlı görüşmeyi aç") { run(app.openLiveWindow) }
            Button("Son notu aç") { run(app.openLastNote) }.disabled(!state.lastNote)
            Menu("Son görüşmeler") {
                if model.recent.isEmpty { Text("Henüz görüşme yok") }
                ForEach(model.recent, id: \.url) { note in
                    Button(note.title) { run { app.openInTextEdit(note.url) } }
                }
            }
            Divider()
            Toggle("Canlı metni otomatik göster", isOn: Binding(get: { state.autoLive }, set: { _ in run(app.toggleLive) }))
            Toggle("Oturum açılışında başlat", isOn: Binding(get: { state.login }, set: { _ in run(app.toggleLogin) }))
            Menu("Teknik araçlar") {
                Button("Ses ajanını yeniden başlat") { run(app.restartFromMenu) }
                Button("Tanı bilgilerini 5 sn sonra kaydet") { run(app.dumpDiag) }
                Button("Kayıt dosyasını aç") { run(app.openLogFile) }
            }
        } label: { Image(systemName: "ellipsis.circle").font(.title2).frame(width: 28, height: 28) }
        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().help("Diğer seçenekler")
        .accessibilityLabel("Diğer seçenekler")
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 11) {
                PhoneMark()
                VStack(alignment: .leading, spacing: 3) {
                    Text("Asistan").font(.system(size: 19, weight: .bold, design: .rounded))
                    HStack(spacing: 6) {
                        Circle().fill(state.active ? Color.blue : state.status.hasPrefix("Asistan hazır") ? .green : .orange)
                            .frame(width: 8, height: 8)
                        Text(state.status == "Asistan hazır" ? "Hazır" : state.status)
                            .font(.caption).foregroundColor(.secondary).lineLimit(2).help(state.status)
                    }
                }
                Spacer()
                options
            }
            if state.active {
                VStack(spacing: 6) {
                    row("Canlı görüşme", "waveform", detail: state.clock, action: app.openLiveWindow)
                    HStack {
                        if state.takeover {
                            Button { run(app.takeOver) } label: {
                                Label("Devral", systemImage: "mic.fill").frame(maxWidth: .infinity, minHeight: 34)
                            }.buttonStyle(PanelButton(selected: true)).keyboardShortcut("d")
                        }
                        Button { run(app.endSession) } label: {
                            Label("Sonlandır", systemImage: "phone.down.fill").frame(maxWidth: .infinity, minHeight: 34)
                        }.buttonStyle(PanelButton(selected: true, tint: .red)).keyboardShortcut("e")
                    }
                }.padding(6).panelCard()
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Gelen aramalar").font(.headline)
                HStack(spacing: 3) {
                    ForEach(modes, id: \.0.rawValue) { mode, icon, title in
                        Button {
                            if mode == .focus && app.focusMonitor.active == nil { app.quickPopover.performClose(nil) }
                            app.chooseAnswerModeValue(mode)
                        } label: {
                            VStack(spacing: 5) {
                                Image(systemName: icon).font(.system(size: 16)).frame(height: 19)
                                Text(title).font(.system(size: 11, weight: .semibold))
                            }.frame(maxWidth: .infinity, minHeight: 54)
                        }.buttonStyle(PanelButton(selected: mode == state.mode))
                            .accessibilityAddTraits(mode == state.mode ? .isSelected : [])
                            .help(mode == .off && state.mode == .off ? "Önceki moda dön" : mode.title)
                    }
                }.padding(4).panelCard()
                Text(hint).font(.caption).foregroundColor(.secondary)
            }
            VStack(spacing: 0) {
                row("Görüşme geçmişi", "clock.arrow.circlepath", action: app.showHistory)
                Divider().padding(.leading, 40)
                row("Karşılama ve notlar", "text.bubble", action: app.showPersonalization)
                Divider().padding(.leading, 40)
                row("iPhone ve Odak", "iphone", detail: state.connected > 0 ? "\(state.connected) cihaz bağlı" : state.mobile ? "Bağlı cihaz yok" : "Kapalı", action: app.showMobileSettings)
            }.padding(4).panelCard()
            HStack {
                Button { run(app.showSetup) } label: {
                    Label("Ayarlar", systemImage: "gearshape").frame(maxWidth: .infinity, minHeight: 33)
                }.keyboardShortcut(",")
                Divider().frame(height: 16)
                Button { run { NSApp.terminate(nil) } } label: {
                    Label("Çık", systemImage: "power").frame(maxWidth: .infinity, minHeight: 33)
                }.keyboardShortcut("q")
            }.buttonStyle(PanelButton()).padding(3).panelCard()
        }.padding(16).frame(width: 344).fixedSize(horizontal: false, vertical: true)
    }
}

extension AppDelegate {
    func refreshQuickPanel(opening: Bool = false) {
        guard opening || quickPopover.isShown else { return }
        let state = PanelState(status: statusLine.title, mode: answerMode, connected: mobile.clientCount,
                               mobile: mobile.enabled, active: endItem.isEnabled, takeover: takeItem.isEnabled,
                               lastNote: lastNotePath != nil, clock: statusItem.button?.title ?? "",
                               autoLive: showLive, login: loginItem.state == .on)
        guard quickModel.state != state else { return }
        quickModel.state = state
        if !opening, let view = quickPopover.contentViewController?.view {
            view.layoutSubtreeIfNeeded()
            let size = view.fittingSize
            if quickPopover.contentSize != size { quickPopover.contentSize = size }
        }
    }

    @objc func toggleQuickPanel(_ button: NSStatusBarButton) {
        if quickPopover.isShown { quickPopover.performClose(nil); return }
        if NSApp.currentEvent?.type == .rightMouseUp || NSApp.currentEvent?.modifierFlags.contains(.control) == true {
            classicMenu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.maxY), in: button)
            return
        }
        refreshLoginItem()
        quickModel.recent = RecentNotes.list(in: projectDir.appendingPathComponent("notlar"))
        refreshQuickPanel(opening: true)
        quickPopover.behavior = .transient
        quickPopover.contentViewController = NSHostingController(rootView: QuickPanel(model: quickModel, app: self))
        quickPopover.contentSize = quickPopover.contentViewController!.view.fittingSize
        quickPopover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }
}
