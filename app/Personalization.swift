import Cocoa

final class PersonalizationController: NSObject, SettingsPane, NSTextViewDelegate, NSTextFieldDelegate {
    let app: AppDelegate
    var window: NSWindow!
    var editors: [String: NSTextView] = [:]
    var ownerTitle: NSTextField!
    var feedback: NSTextField!
    var dateLabel: NSTextField!
    var loadedDate = ""
    var canSave = true
    var preferencesURL: URL { app.projectDir.appendingPathComponent("asistan_tercihleri.json") }

    init(app: AppDelegate) { self.app = app; super.init(); build() }
    private let keys = ["general", "today", "greeting", "aliases", "quick"]
    private let hints = [
        "Asistanın nasıl konuşacağını ve arayanlara hangi bilgileri iletebileceğini yazın.",
        "Bu not yalnızca bugün geçerli. Yarın yeni aramalarda kullanılmaz.",
        "Özel karşılamada yapay zekâ asistanı olduğunu belirtin. Boş bırakırsanız varsayılan karşılama kullanılır.",
        "Her satıra bir eşleşme yazın. Örneğin Deniz Kaya=Deniz Hanım. Yalnızca tam ad eşleşmeleri kullanılır.",
        "Her satıra en fazla 200 karakterlik bir not yazın. Notlar iPhone’da da görünür. Boş bırakırsanız varsayılanlar kullanılır."
    ]
    let sections = NSSegmentedControl(labels: ["Genel talimat", "Bugünün notu", "Karşılama", "Hitaplar", "Hazır notlar"],
                                      trackingMode: .selectOne, target: nil, action: nil)
    let counter = NSTextField(labelWithString: "")
    private let hint = NSTextField(wrappingLabelWithString: "")
    private let ownerRow = NSView()
    private let dateRow = NSView()

    func build() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 660, height: 700), styleMask: [.titled, .closable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let content = window.contentView!
        sections.frame = NSRect(x: 20, y: 648, width: 620, height: 32)
        sections.autoresizingMask = [.width, .minYMargin]
        sections.segmentDistribution = .fillProportionally
        sections.target = self
        sections.action = #selector(changeSection)
        sections.selectedSegment = 0
        content.addSubview(sections)
        hint.frame = NSRect(x: 24, y: 596, width: 612, height: 42)
        hint.textColor = .secondaryLabelColor
        hint.autoresizingMask = [.width, .minYMargin]
        content.addSubview(hint)

        for (index, key) in keys.enumerated() {
            let bottom: CGFloat = key == "aliases" || key == "today" ? 152 : 108
            let scroll = NSScrollView(frame: NSRect(x: 22, y: bottom, width: 616, height: 590 - bottom))
            scroll.autoresizingMask = [.width, .height]
            scroll.hasVerticalScroller = true
            scroll.autohidesScrollers = true
            scroll.wantsLayer = true
            scroll.layer?.cornerRadius = 10
            scroll.layer?.masksToBounds = true
            scroll.layer?.borderWidth = 1
            scroll.layer?.borderColor = NSColor.gray.withAlphaComponent(0.28).cgColor
            let editor = NSTextView(frame: NSRect(origin: .zero, size: scroll.contentSize))
            editor.isRichText = false
            editor.font = .systemFont(ofSize: 15)
            editor.allowsUndo = true
            editor.isAutomaticQuoteSubstitutionEnabled = false
            editor.isAutomaticDashSubstitutionEnabled = false
            editor.isVerticallyResizable = true
            editor.textContainer?.widthTracksTextView = true
            editor.autoresizingMask = [.width]
            editor.textContainerInset = NSSize(width: 13, height: 14)
            editor.setAccessibilityLabel(sections.label(forSegment: index))
            editor.delegate = self
            scroll.documentView = editor
            content.addSubview(scroll)
            editors[key] = editor
        }
        for row in [ownerRow, dateRow] {
            row.frame = NSRect(x: 22, y: 103, width: 616, height: 36)
            row.autoresizingMask = [.width]
            content.addSubview(row)
        }
        let title = NSTextField(labelWithString: "Benden bahsederken")
        title.frame = NSRect(x: 0, y: 6, width: 160, height: 22)
        ownerRow.addSubview(title)
        ownerTitle = NSTextField(frame: NSRect(x: 164, y: 5, width: 452, height: 26))
        ownerTitle.delegate = self
        ownerTitle.autoresizingMask = [.width]
        ownerTitle.placeholderString = "Örneğin Deniz Hanım"
        ownerRow.addSubview(ownerTitle)
        dateLabel = NSTextField(labelWithString: "")
        dateLabel.frame = NSRect(x: 0, y: 6, width: 305, height: 22)
        dateRow.addSubview(dateLabel)
        let clear = NSButton(title: "Bugünün notunu temizle", target: self, action: #selector(clearToday))
        clear.frame = NSRect(x: 406, y: 3, width: 210, height: 30)
        clear.autoresizingMask = [.minXMargin]
        dateRow.addSubview(clear)
        counter.frame = NSRect(x: 22, y: 77, width: 616, height: 20)
        counter.autoresizingMask = [.width]
        counter.alignment = .right
        counter.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        content.addSubview(counter)
        feedback = NSTextField(wrappingLabelWithString: "")
        feedback.frame = NSRect(x: 22, y: 10, width: 460, height: 52)
        feedback.autoresizingMask = [.width]
        feedback.textColor = .secondaryLabelColor
        content.addSubview(feedback)
        let save = NSButton(title: "Kaydet", target: self, action: #selector(save))
        save.keyEquivalent = "s"
        save.keyEquivalentModifierMask = .command
        save.bezelColor = .controlAccentColor
        save.frame = NSRect(x: 508, y: 26, width: 130, height: 32)
        save.autoresizingMask = [.minXMargin]
        content.addSubview(save)
        changeSection()
    }

    @objc func changeSection() {
        let index = sections.selectedSegment
        let selected = keys[index]
        for (key, editor) in editors {
            editor.enclosingScrollView?.isHidden = key != selected
        }
        ownerRow.isHidden = selected != "aliases"
        dateRow.isHidden = selected != "today"
        hint.stringValue = hints[index]
        updateCounter()
    }

    func controlTextDidChange(_ notification: Notification) {
        if canSave { feedback.stringValue = "Kaydedilmemiş değişiklikler var." }
    }

    func textDidChange(_ notification: Notification) {
        if canSave { feedback.stringValue = "Kaydedilmemiş değişiklikler var." }
        updateCounter()
    }

    private func updateCounter() {
        let key = keys[sections.selectedSegment]
        let text = editors[key]!.string.trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let limit = ["general": 8000, "today": 4000, "greeting": 500, "aliases": 30, "quick": QuickNotes.maxCount][key]!
        let unit = key == "aliases" ? "hitap" : key == "quick" ? "not" : "karakter"
        let count = unit == "karakter" ? text.unicodeScalars.count : lines.count
        let tooLong = key == "quick" && lines.contains { $0.unicodeScalars.count > QuickNotes.maxLength }
        counter.stringValue = (tooLong ? "Bir not 200 karakteri aşıyor.   " : "") + "\(count) / \(limit) \(unit)"
        counter.textColor = tooLong || count > limit ? .systemRed : .secondaryLabelColor
    }

    func paneClosed() {}
    func prepare() {
        for editor in editors.values { editor.undoManager?.removeAllActions(withTarget: editor) }
        do {
            let prefs = try AssistantPreferences.load(from: preferencesURL)
            editors["general"]?.string = prefs.general
            editors["today"]?.string = prefs.todayDate == AssistantPreferences.dateKey() ? prefs.today : ""
            editors["greeting"]?.string = prefs.greeting
            ownerTitle.stringValue = prefs.ownerTitle
            editors["aliases"]?.string = prefs.aliases.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: "\n")
            editors["quick"]?.string = QuickNotes.load().joined(separator: "\n")
            loadedDate = AssistantPreferences.dateKey(); dateLabel.stringValue = "Geçerli tarih: " + loadedDate
            canSave = true
            updateCounter()
            feedback.stringValue = "Değişiklikler bir sonraki aramada uygulanır."
        } catch {
            canSave = false; feedback.stringValue = "Ayarlar okunamadı; mevcut dosya korunuyor: " + error.localizedDescription
        }
    }
    @objc func clearToday() { editors["today"]?.string = ""; updateCounter(); feedback.stringValue = "Temizlemeyi uygulamak için Kaydet’e basın." }
    @objc func save() {
        guard canSave else { return }
        guard loadedDate == AssistantPreferences.dateKey() else {
            feedback.stringValue = "Tarih değişti. Pencereyi yeniden açıp bugünün notunu kontrol edin."; return
        }
        do {
            var prefs = AssistantPreferences()
            prefs.general = editors["general"]!.string.trimmingCharacters(in: .whitespacesAndNewlines)
            prefs.today = editors["today"]!.string.trimmingCharacters(in: .whitespacesAndNewlines)
            prefs.todayDate = prefs.today.isEmpty ? "" : loadedDate
            prefs.greeting = editors["greeting"]!.string.trimmingCharacters(in: .whitespacesAndNewlines)
            prefs.ownerTitle = ownerTitle.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            prefs.aliases = try AssistantPreferences.parseAliases(editors["aliases"]!.string)
            let quick = try QuickNotes.parse(editors["quick"]!.string)
            try prefs.save(to: preferencesURL)
            QuickNotes.save(quick); app.quickNotesChanged()
            feedback.stringValue = "Kaydedildi. Bir sonraki aramada uygulanacak."
        } catch { feedback.stringValue = error.localizedDescription }
    }
}
