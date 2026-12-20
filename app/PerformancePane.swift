import Cocoa
import AVFoundation

struct VoiceStat: Decodable {
    let model: String
    let seconds: Int
    let first: Int?
    let fallback: Bool
    let error: Bool
    let usd: Double?
    let interruptions: [Int?]?

    static func cuts(_ group: [VoiceStat]) -> String {
        let samples = group.compactMap(\.interruptions)
        guard !samples.isEmpty else { return "—" }
        let cuts = samples.flatMap { $0 }
        let measured = cuts.compactMap { $0 }
        let count = measured.count == cuts.count ? String(cuts.count) : "\(measured.count)/\(cuts.count)"
        return count + " · " + median(measured)
    }

    var title: String {
        ["gemini-live-1":"Gemini Live 1", "gpt-live-1.2":"GPT-Live 1.2",
         "gemini-4-live":"Gemini 4 Live", "gpt-live-1.1":"GPT-Live 1.1",
         "gemini-3.8-live":"Gemini 3.8 Live"][model] ?? model
    }

    static func median(_ group: [VoiceStat]) -> String {
        median(group.compactMap(\.first))
    }

    private static func median(_ times: [Int]) -> String {
        let ms = times.sorted()
        guard !ms.isEmpty else { return "—" }
        let mid = ms.count / 2
        return "\((ms[mid] + ms[(ms.count-1)/2]) / 2) ms"
    }
}

final class PerformancePane: NSObject, SettingsPane {
    unowned let app: AppDelegate
    var window: NSWindow!
    let table = NSStackView()
    let counts = NSTextField(labelWithString: "")
    let status = NSTextField(labelWithString: "")
    let examples = [("Gemini 4 Live", "Kore", "kore"), ("GPT-Live 1.1", "Marin", "marin"), ("Yerel ses", "EMA Lightning", "ema")]
    var player: AVAudioPlayer?

    init(app: AppDelegate) {
        self.app = app
        super.init()
        window = NSWindow(contentRect: NSRect(x:0,y:0,width:600,height:698),styleMask:[.titled],backing:.buffered,defer:false)
        window.isReleasedWhenClosed = false
        let view = window.contentView!
        func label(_ text: String, _ y: CGFloat, _ height: CGFloat = 24, title: Bool = false) {
            let f = NSTextField(wrappingLabelWithString: text)
            f.frame = NSRect(x:24,y:y,width:552,height:height)
            f.font = title ? .boldSystemFont(ofSize:17) : .systemFont(ofSize:12)
            f.textColor = title ? .labelColor : .secondaryLabelColor
            view.addSubview(f)
        }
        label("Görüşme performansı", 652, title:true)
        let refresh = NSButton(title:"Yenile",target:self,action:#selector(prepare))
        refresh.frame = NSRect(x:483,y:651,width:96,height:28)
        view.addSubview(refresh)
        counts.frame = NSRect(x:24,y:618,width:552,height:25)
        counts.font = .systemFont(ofSize:14,weight:.medium)
        view.addSubview(counts)
        let headers = row(["Ses modeli","Arama","İlk ses","Söz kesme","Hata","Ses (USD)"],header:true)
        headers.frame = NSRect(x:24,y:584,width:552,height:24)
        view.addSubview(headers)
        let scroll = NSScrollView(frame:NSRect(x:24,y:420,width:552,height:158))
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .bezelBorder
        table.orientation = .vertical
        table.alignment = .leading
        table.spacing = 6
        table.edgeInsets = NSEdgeInsets(top:8,left:0,bottom:8,right:0)
        scroll.documentView = table
        view.addSubview(scroll)
        label("Son 100 görüşme. İlk ses, karşılama gecikmesinin ortancasıdır. Söz kesme sütununda ölçülen/toplam kesinti sayısı ve konuşma başlangıcından Mac’te sesin durmasına kadar geçen ortanca süre görünür.", 357, 56)
        label("Tahmin yalnızca canlı sesi kapsar. Gemini için gönderilen ve alınan ses, GPT için bildirilen süre kullanılır. Metin, bağlam, döküm ve özet hariçtir. Kesin tutarı sağlayıcı gösterir.", 299, 55)
        label("Sesleri karşılaştır", 267, title:true)
        label("Aynı sipariş düzeltmesine verilen örnek yanıtlar. Çevrimdışı dinleyebilirsiniz.", 236, 26)
        for (i,item) in examples.enumerated() {
            let y = CGFloat(182 - i*50)
            let f = NSTextField(labelWithString:item.0 + "  ·  " + item.1)
            f.frame = NSRect(x:26,y:y,width:390,height:24)
            f.font = .systemFont(ofSize:14,weight:.medium)
            view.addSubview(f)
            let b = NSButton(title:"Dinle",target:self,action:#selector(play(_:)))
            b.image = NSImage(systemSymbolName:"play.fill",accessibilityDescription:nil)
            b.imagePosition = .imageLeading
            b.frame = NSRect(x:449,y:y-2,width:128,height:32)
            b.tag = i
            b.setAccessibilityLabel(item.1 + " örneğini dinle")
            view.addSubview(b)
        }
        status.frame = NSRect(x:24,y:26,width:420,height:22)
        view.addSubview(status)
        let stop = NSButton(title:"Durdur",target:self,action:#selector(stopSample))
        stop.frame = NSRect(x:449,y:22,width:128,height:32)
        view.addSubview(stop)
    }

    func row(_ cells: [String], header: Bool = false) -> NSStackView {
        let stack = NSStackView()
        stack.spacing = 0
        for (i,s) in cells.enumerated() {
            let f = NSTextField(labelWithString:s)
            f.widthAnchor.constraint(equalToConstant:[128,48,81,131,40,90][i]).isActive = true
            f.alignment = i == 0 ? .left : .right
            f.font = header ? .boldSystemFont(ofSize:12) : .monospacedDigitSystemFont(ofSize:12,weight:.regular)
            f.textColor = header ? .secondaryLabelColor : .labelColor
            stack.addArrangedSubview(f)
        }
        return stack
    }

    @objc func prepare() {
        let path = app.projectDir.appendingPathComponent("voice_stats.json")
        let data = (try? Data(contentsOf:path)) ?? Data()
        let stats = (try? JSONDecoder().decode([VoiceStat].self,from:data)) ?? []
        for v in table.arrangedSubviews { table.removeArrangedSubview(v); v.removeFromSuperview() }
        let total = stats.map(\.seconds).reduce(0,+)
        counts.stringValue = "\(stats.count) görüşme   ·   \(total/60) dk \(total%60) sn   ·   \(stats.filter(\.fallback).count) yedek bağlantı"
        let grouped = Dictionary(grouping:stats,by: \.title)
        for title in grouped.keys.sorted() {
            let items = grouped[title]!
            let costs = items.compactMap(\.usd)
            let cost = costs.isEmpty ? "—" : String(format:"%.4f",costs.reduce(0,+)) + (costs.count == items.count ? "" : "*")
            table.addArrangedSubview(row([title,String(items.count),VoiceStat.median(items),VoiceStat.cuts(items),String(items.filter(\.error).count),cost]))
        }
        if stats.isEmpty { table.addArrangedSubview(NSTextField(labelWithString:"  İlk görüşme tamamlandığında ölçümler burada görünecek.")) }
        table.setFrameSize(NSSize(width:528,height:max(155,table.fittingSize.height)))
        status.stringValue = "— Tahmin yok     * Kısmi tahmin"
    }
    @objc func play(_ button: NSButton) {
        stopSample()
        guard !app.busy, !app.humanCallActive else { status.stringValue = "Görüşme sırasında örnek çalınamaz."; return }
        let example = examples[button.tag]
        guard let url = Bundle.main.url(forResource:example.2,withExtension:"m4a"),
              let audio = try? AVAudioPlayer(contentsOf:url), audio.play() else {
            status.stringValue = "Ses örneği açılamadı."; return
        }
        player = audio
        status.stringValue = example.0 + " · " + example.1
    }
    @objc func stopSample() { player?.stop(); player = nil; status.stringValue = "" }
    func paneClosed() { stopSample() }
}
