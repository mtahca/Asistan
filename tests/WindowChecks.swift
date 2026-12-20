import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let demo = AppDelegate()
let output = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Preview")
demo.projectDir = output
let folder = output.appendingPathComponent("notlar")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for (i, name) in ["Deniz Yılmaz","Ayşe Kaya","Barış Aydın","Ece Aksoy"].enumerated() {
    let text = """
    # Asistan
    Arayan ekranı: \(name)

    ## Kullanıcının notları
    Toplantı saatini doğrula.

    ## Özet
    \(name), yarınki toplantıyı saat 15.00’e almak istedi. Yeni saat uygunsa kendisini arayarak teyit etmenizi rica etti.

    ## Döküm
    Arayan: Merhaba, yarınki toplantı için aradım.
    """
    try text.write(to: folder.appendingPathComponent("2026-12-\(13-i)_14-32-00_demo.md"),atomically:true,encoding:.utf8)
}
func capture(_ w: NSWindow, _ filename: String) throws {
    let view = w.contentView!
    view.layoutSubtreeIfNeeded()
    view.displayIfNeeded()
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    view.cacheDisplay(in: view.bounds, to: rep)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSColor(white: w.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .aqua ? 0.95 : 0.16, alpha: 1).setFill()
    NSRect(x:0,y:0,width:rep.pixelsWide,height:rep.pixelsHigh).fill(using: .destinationOver)
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(filename+".png"))
}
demo.buildLiveWindow()
demo.liveWindow.setContentSize(NSSize(width:590,height:600))
demo.sessionCaller = "Deniz Yılmaz"
demo.sessionStarted = Date()
demo.sessionID = "sample"
demo.busy = true
demo.inSession = true
demo.appendLive("Arayan", "Merhaba, yarınki toplantının saatini değiştirebilir miyiz?", color: .systemBlue, stamp: "14:32:08")
demo.appendLive("Asistan", "Hangi saat sizin için uygun olur?", color: .systemGreen, stamp: "14:32:12")
demo.appendLive("Arayan", "Saat üç uygun. Teyit için beni bu numaradan arayabilir.", color: .systemBlue, stamp: "14:32:19")
demo.updateLiveHeader(clock:"00:24",detail:"Telefon / FaceTime · Asistan görüşmede")
try capture(demo.liveWindow, "Canli")
demo.noteField.stringValue = String(repeating:"a",count:1001)
demo.updateNoteControls()
precondition(!demo.sendButton.isEnabled)
demo.noteField.stringValue = "Tamam"
demo.updateNoteControls()
precondition(demo.sendButton.isEnabled)
demo.liveWindow.setContentSize(NSSize(width:490,height:360))
try capture(demo.liveWindow,"Dar")
let history = HistoryWindowController(app:demo)
history.reload()
let deadline = Date().addingTimeInterval(5)
while history.table.numberOfRows < 4 && Date() < deadline {
    RunLoop.main.run(until:Date().addingTimeInterval(0.05))
}
precondition(history.table.numberOfRows == 4)
try capture(history.window, "Gecmis")
history.search.stringValue = "ayse"
history.filter()
precondition(history.table.numberOfRows == 1 && history.noteView.string.contains("Ayşe"))
history.tabs.selectedSegment = 1
history.showSelected()
precondition(history.noteView.string.contains("Merhaba"))
history.search.stringValue = "xxxx"
history.filter()
precondition(history.table.numberOfRows == 0 && !history.copyButton.isEnabled)
print("Örnek ekranlar ve denetimler tamamlandı.")
final class SamplePane: SettingsPane {
    var window: NSWindow! = NSWindow(contentRect: NSRect(x:0,y:0,width:620,height:715),styleMask:[.titled],backing:.buffered,defer:false)
    func prepare() {}
    func paneClosed() {}
}
let settings = SettingsWindow()
let samplePane = SamplePane()
let paneView = samplePane.window.contentView!
settings.add("test","Ayarlar",samplePane)
settings.finish()
settings.window.setContentSize(NSSize(width:674,height:380))
settings.window.contentView!.layoutSubtreeIfNeeded()
guard let scroll = paneView.enclosingScrollView, let doc = scroll.documentView else { fatalError("Missing settings scroll view") }
precondition(doc.frame.height > scroll.contentSize.height && doc.isFlipped)
doc.scroll(NSPoint(x:0,y:doc.frame.height))
precondition(scroll.contentView.bounds.maxY >= doc.frame.maxY - 1)
print("Kısa pencerede ayarların sonuna ulaşıldı.")
let modelsPane = ModelSettingsController(app: demo)
let flashID = "google:gemini-3.5-flash-lite"
precondition(modelsPane.conversation.itemArray.contains { $0.representedObject as? String == flashID })
precondition(!modelsPane.conversation.itemArray.contains { $0.representedObject as? String == "google:gemini-3.8-flash" })
precondition(!modelsPane.summary.itemArray.contains { $0.representedObject as? String == "google:gemini-3.8-flash" })
modelsPane.choose(modelsPane.conversation, id: flashID)
modelsPane.updateModelHint()
precondition(modelsPane.modelHint.stringValue.contains("Kişisel veri") && modelsPane.modelHint.stringValue.contains("ek ücret"))
precondition(modelsPane.modelHint.cell!.cellSize(forBounds: modelsPane.modelHint.bounds).height <= modelsPane.modelHint.bounds.height)
precondition(!modelsPane.transcription.itemArray.contains { $0.title.contains("Small") })
for id in ["gemini-live|gemini-4-live", "gemini-live|gemini-live-1", "gpt-live"] {
    precondition(modelsPane.mode.itemArray.contains { $0.representedObject as? String == id })
}
modelsPane.choose(modelsPane.mode, id: "gemini-live|gemini-4-live")
modelsPane.updateMode()
precondition(modelsPane.backup.isEnabled)
modelsPane.choose(modelsPane.mode, id: "local")
modelsPane.updateMode()
precondition(!modelsPane.backup.isEnabled)
let perf = PerformancePane(app:demo)
perf.prepare()
precondition(perf.counts.stringValue.hasPrefix("0 "))
try Data(#"[{"model":"gemini-4-live","seconds":34,"interruptions":[220,260,null],"first":1200,"error":false,"fallback":false,"usd":0.006},{"model":"gemini-4-live","seconds":48,"first":800,"error":true,"fallback":false,"usd":0.01},{"model":"gpt-live-1.1","seconds":65,"first":1025,"error":false,"fallback":true,"usd":0.054}]"#.utf8).write(to:output.appendingPathComponent("voice_stats.json"))
perf.prepare()
precondition(perf.table.arrangedSubviews.count == 2 && perf.counts.stringValue.contains("1 yedek"))
let statRows = try JSONDecoder().decode([VoiceStat].self, from: Data(contentsOf:output.appendingPathComponent("voice_stats.json")))
precondition(VoiceStat.cuts(statRows) == "2/3 · 240 ms")
precondition(VoiceStat.cuts([statRows[1]]) == "—")
try capture(perf.window, "Performans")
try capture(modelsPane.window, "Modeller")

import SwiftUI
let previewSettings = SettingsWindow()
previewSettings.add("models", "Modeller", modelsPane)
previewSettings.add("performance", "Performans", perf)
let personal = PersonalizationController(app: demo)
let setupPreview = SetupController(app: demo)
previewSettings.add("personal", "Kişiselleştirme", personal)
previewSettings.add("status", "Durum", setupPreview)
previewSettings.add("setup", "Kurulum", setupPreview.installation)
previewSettings.finish()
previewSettings.select("models")
modelsPane.owner.stringValue = "Deneme"
previewSettings.select("personal")
previewSettings.select("models")
precondition(modelsPane.owner.stringValue == "Deneme")
let snapshot = PanelModel()
for (name, appearance) in [("Koyu", NSAppearance.Name.darkAqua), ("Acik", NSAppearance.Name.aqua)] {
    previewSettings.window.appearance = NSAppearance(named: appearance)
    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
    try capture(previewSettings.window, "Ayarlar-" + name)
    snapshot.state = PanelState(mode: .ask, connected: 1, mobile: true)
    for active in [false, true] {
        if active {
            snapshot.state.active = true
            snapshot.state.takeover = true
            snapshot.state.status = "Asistan görüşmede"
            snapshot.state.clock = "00:24"
        }
        let view = NSHostingView(rootView: QuickPanel(model: snapshot, app: demo)
            .background(Color(nsColor: .windowBackgroundColor)))
        let panel = NSWindow(contentRect: NSRect(origin: .zero, size: view.fittingSize),
                             styleMask: [.borderless], backing: .buffered, defer: false)
        panel.appearance = NSAppearance(named: appearance)
        panel.contentView = view
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        precondition(view.bounds.width >= 340 && view.bounds.height < 600)
        try capture(panel, (active ? "Gorusme-" : "Menu-") + name)
    }
}
let selector = modelsPane.mode.superview!.superview!.subviews.compactMap { $0 as? NSSegmentedControl }.first!
selector.selectedSegment = 1
modelsPane.changeSection()
precondition(!modelsPane.googleKey.isHiddenOrHasHiddenAncestor && modelsPane.mode.isHiddenOrHasHiddenAncestor)
try capture(previewSettings.window, "Anahtarlar")
selector.selectedSegment = 0
modelsPane.changeSection()
precondition(modelsPane.googleKey.isHiddenOrHasHiddenAncestor && !modelsPane.mode.isHiddenOrHasHiddenAncestor)
previewSettings.select("personal")
try capture(previewSettings.window, "Kisisellestirme")
let general = personal.editors["general"]!
general.string = "Arayanı kısa ve doğal bir cümleyle karşıla.\n\nToplantı saati değişirse yeni saati teyit et. Mesajı kimin adına iletmek istediğini koru."
personal.textDidChange(Notification(name: NSText.didChangeNotification))
let initial = general.enclosingScrollView!.frame.size
print("Editör", initial)
precondition(initial.width > 540 && initial.height > 400)
for (theme, name) in [(NSAppearance.Name.darkAqua,"Koyu"),(.aqua,"Acik")] {
    previewSettings.window.appearance = NSAppearance(named: theme)
    for id in ["status","setup","personal"] {
        previewSettings.select(id)
        if id == "status" {
            setupPreview.timer?.invalidate()
            setupPreview.labels["version"]?.stringValue = "Asistan · Önizleme"
            setupPreview.labels["status"]?.textColor = .systemGreen
            setupPreview.labels["status"]?.stringValue = "Asistan hazır"
            setupPreview.labels["models"]?.stringValue = "Ses: Gemini 4 Live (Kore) · Arka plan: Gemini 3.5 Flash-Lite\nÖzet: Gemini 4 Hydrogen"
            setupPreview.labels["keys"]?.stringValue = "Google Gemini ve OpenAI anahtarları kayıtlı."
            setupPreview.finishButton.title = "Kapat"
            setupPreview.finishButton.isEnabled = true
            setupPreview.testButton.isEnabled = true
            setupPreview.labels["detail"]?.stringValue = "Gelen aramaları karşılamaya hazır."
        }
        RunLoop.main.run(until: Date().addingTimeInterval(0.06))
        try capture(previewSettings.window, id + "-" + name)
        if id == "setup" {
            setupPreview.installSections.selectedSegment = 1
            setupPreview.switchInstallationPage()
            precondition(!setupPreview.localCheckButton.isHiddenOrHasHiddenAncestor)
            try capture(previewSettings.window, "Yerel-" + name)
            setupPreview.installSections.selectedSegment = 0
            setupPreview.switchInstallationPage()
        }
    }
}
previewSettings.window.setContentSize(NSSize(width: 1120, height: 860))
previewSettings.window.contentView!.layoutSubtreeIfNeeded()
precondition(general.enclosingScrollView!.frame.width > initial.width + 150)
previewSettings.window.setContentSize(NSSize(width: 864, height: 420))
for i in 0..<5 {
    personal.sections.selectedSegment = i
    personal.changeSection()
    let visible = personal.editors.values.filter { !$0.isHiddenOrHasHiddenAncestor }
    precondition(visible.count == 1 && visible[0].enclosingScrollView!.bounds.height > 60)
    if i == 3 { try capture(previewSettings.window, "Kisa") }
}
personal.editors["quick"]!.string = String(repeating: "ç", count: 201)
personal.textDidChange(Notification(name: NSText.didChangeNotification))
precondition(personal.counter.stringValue.contains("200"))
personal.sections.selectedSegment = 0
personal.changeSection()
precondition(general.string.hasPrefix("Arayanı") && personal.counter.stringValue.contains("8000"))
setupPreview.paneClosed()
