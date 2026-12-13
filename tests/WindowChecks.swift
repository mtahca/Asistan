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
    NSColor(white: 0.16, alpha: 1).setFill()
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
modelsPane.choose(modelsPane.mode, id: "gemini-live|gemini-4-live")
modelsPane.updateMode()
precondition(modelsPane.backup.isEnabled)
modelsPane.choose(modelsPane.mode, id: "local")
modelsPane.updateMode()
precondition(!modelsPane.backup.isEnabled)
let perf = PerformancePane(app:demo)
perf.prepare()
precondition(perf.counts.stringValue.hasPrefix("0 "))
try Data(#"[{"model":"gemini-4-live","seconds":34,"first":1200,"error":false,"fallback":false,"usd":0.006},{"model":"gemini-4-live","seconds":48,"first":800,"error":true,"fallback":false,"usd":0.01},{"model":"gpt-live-1.1","seconds":65,"first":1025,"error":false,"fallback":true,"usd":0.054}]"#.utf8).write(to:output.appendingPathComponent("voice_stats.json"))
perf.prepare()
precondition(perf.table.arrangedSubviews.count == 2 && perf.counts.stringValue.contains("1 yedek"))
try capture(perf.window, "Performans")
try capture(modelsPane.window, "Modeller")
