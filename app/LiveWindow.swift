import Cocoa

extension AppDelegate: NSTextFieldDelegate {
    func buildLiveWindow() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 590, height: 600),
                         styleMask: [.titled, .closable, .resizable, .miniaturizable],
                         backing: .buffered, defer: false)
        w.title = "Canlı görüşme"
        w.level = .floating
        w.isReleasedWhenClosed = false
        w.collectionBehavior = [.canJoinAllSpaces]
        w.contentMinSize = NSSize(width: 490, height: 360)
        let content = w.contentView!, b = content.bounds
        func add(_ view: NSView, _ frame: NSRect, _ mask: NSView.AutoresizingMask = []) {
            view.frame = frame
            view.autoresizingMask = mask
            content.addSubview(view)
        }
        liveIcon.symbolConfiguration = .init(pointSize: 26, weight: .medium)
        add(liveIcon, NSRect(x: 16, y: b.height - 54, width: 38, height: 38), [.minYMargin])
        liveName.font = .systemFont(ofSize: 18, weight: .semibold)
        liveName.lineBreakMode = .byTruncatingTail
        add(liveName, NSRect(x: 64, y: b.height - 35, width: b.width - 186, height: 24), [.width, .minYMargin])
        liveStatus = NSTextField(labelWithString: "Görüşme bekleniyor")
        liveStatus.textColor = .secondaryLabelColor
        liveStatus.lineBreakMode = .byTruncatingTail
        add(liveStatus, NSRect(x: 64, y: b.height - 56, width: b.width - 180, height: 19), [.width, .minYMargin])
        liveTimer.font = .monospacedDigitSystemFont(ofSize: 21, weight: .medium)
        liveTimer.alignment = .right
        add(liveTimer, NSRect(x: b.width - 114, y: b.height - 48, width: 96, height: 28), [.minXMargin, .minYMargin])

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        add(scroll, NSRect(x: 0, y: 118, width: b.width, height: b.height - 188), [.width, .height])
        // TextKit 1 lays out the NSTextTableBlock margins used by the transcript.
        let tv = NSTextView(usingTextLayoutManager: false)
        tv.frame = scroll.bounds
        tv.isEditable = false
        tv.isRichText = true
        tv.isVerticallyResizable = true
        tv.autoresizingMask = [.width]
        tv.textContainerInset = NSSize(width: 16, height: 16)
        tv.textContainer?.widthTracksTextView = true
        scroll.documentView = tv
        liveText = tv
        liveEmpty.alignment = .center
        liveEmpty.font = .systemFont(ofSize: 15, weight: .medium)
        liveEmpty.textColor = .secondaryLabelColor
        add(liveEmpty, NSRect(x: 18, y: scroll.frame.midY - 12, width: b.width - 36, height: 24), [.width, .minYMargin, .maxYMargin])
        func button(_ title: String, _ symbol: String, _ action: Selector, _ x: CGFloat, _ width: CGFloat, right: Bool) -> NSButton {
            let button = NSButton(title: title, target: self, action: action)
            button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            button.imagePosition = .imageLeading
            add(button, NSRect(x: x, y: 78, width: width, height: 30), right ? [.minXMargin] : [])
            return button
        }
        liveCopy = button("Kopyala", "doc.on.doc", #selector(copyTranscript), 10, 102, right: false)
        _ = button("Geçmiş", "clock.arrow.circlepath", #selector(showHistory), 114, 96, right: false)
        takeButton = button("Devral", "mic.fill", #selector(takeOver), b.width - 241, 101, right: true)
        takeButton.toolTip = "Mac mikrofonuyla görüşmeye katıl"
        endButton = button("Sonlandır", "phone.down.fill", #selector(endSession), b.width - 138, 128, right: true)
        endButton.hasDestructiveAction = true
        quickNotePopup = NSPopUpButton(frame: .zero, pullsDown: true)
        rebuildQuickNotes()
        quickNotePopup.target = self
        quickNotePopup.action = #selector(chooseQuickNote(_:))
        add(quickNotePopup, NSRect(x: 10, y: 38, width: 126, height: 30))
        noteField = NSTextField()
        noteField.placeholderString = "Asistana talimat yaz"
        noteField.bezelStyle = .roundedBezel
        noteField.controlSize = .large
        noteField.font = .systemFont(ofSize: 14)
        noteField.target = self
        noteField.action = #selector(sendNote)
        noteField.delegate = self
        (noteField.cell as? NSTextFieldCell)?.sendsActionOnEndEditing = false
        add(noteField, NSRect(x: 142, y: 37, width: b.width - 252, height: 32), [.width])
        sendButton = NSButton(title: "Gönder", target: self, action: #selector(sendNote))
        sendButton.bezelColor = .controlAccentColor
        add(sendButton, NSRect(x: b.width - 102, y: 38, width: 92, height: 30), [.minXMargin])
        liveHint.font = .systemFont(ofSize: 12)
        liveHint.lineBreakMode = .byTruncatingTail
        add(liveHint, NSRect(x: 16, y: 10, width: b.width - 32, height: 18), [.width])
        if !w.setFrameUsingName("AsistanLiveV2"), let screen = NSScreen.main {
            let f = screen.visibleFrame
            w.setFrameTopLeftPoint(NSPoint(x: max(f.minX, f.maxX - w.frame.width - 18), y: f.maxY - 18))
        }
        w.setFrameAutosaveName("AsistanLiveV2")
        liveWindow = w
    }

    func controlTextDidChange(_ obj: Notification) { updateNoteControls() }

    func updateNoteControls() {
        let length = noteField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).unicodeScalars.count
        let enabled = busy && inSession && sessionID != nil && stoppingDeadline == nil
        noteField.isEnabled = enabled
        quickNotePopup.isEnabled = enabled
        sendButton.isEnabled = enabled && (1...1000).contains(length)
        liveHint.textColor = enabled && length > 1000 ? .systemRed : .secondaryLabelColor
        if !enabled { liveHint.stringValue = "Asistan görüşmedeyken talimat gönderebilirsiniz." }
        else if length > 1000 { liveHint.stringValue = "Talimat çok uzun (\(length)/1000). Göndermek için kısaltın." }
        else { liveHint.stringValue = "Enter ile gönderin. ! ile başlayan talimat arayana okunmaz." + (length > 800 ? "   \(length)/1000" : "") }
    }

    func updateLiveHeader(clock: String, detail: String) {
        let started = sessionStarted != nil
        liveName.stringValue = started ? (sessionCaller.isEmpty ? "Bilinmeyen arayan" : sessionCaller) : "Canlı görüşme"
        liveName.toolTip = liveName.stringValue
        liveTimer.stringValue = clock
        liveStatus.stringValue = detail
        liveStatus.toolTip = detail
        liveIcon.image = NSImage(systemSymbolName: started && liveSource == .whatsapp ? "message.circle.fill" : "phone.circle.fill", accessibilityDescription: nil)
        liveIcon.contentTintColor = humanCallActive ? .systemPurple : (inSession ? .systemGreen : .secondaryLabelColor)
        liveEmpty.isHidden = !liveText.string.isEmpty
        liveCopy.isEnabled = liveEmpty.isHidden
        updateNoteControls()
    }

    /// Notes are edited in Kişiselleştirme; the first item is the pull-down's title.
    func rebuildQuickNotes() {
        quickNotePopup.removeAllItems(); quickNotePopup.addItem(withTitle: "Hazır notlar")
        for text in QuickNotes.load() { quickNotePopup.addItem(withTitle: text); quickNotePopup.lastItem?.representedObject = text }
    }
    @objc func chooseQuickNote(_ sender: NSPopUpButton) {
        guard let text = sender.selectedItem?.representedObject as? String else { return }
        noteField.stringValue = text
        updateNoteControls()
        liveWindow.makeFirstResponder(noteField)
    }
    @objc func copyTranscript() {
        guard !liveText.string.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(liveText.string, forType: .string)
    }
    /// Follow new lines only while the reader is at the bottom; reading earlier lines must not jump.
    func liveAtBottom() -> Bool {
        guard let clip = liveText.enclosingScrollView?.contentView else { return true }
        return clip.bounds.maxY >= liveText.frame.height - 40
    }
    func scrollLiveIfFollowing() { if liveFollow { liveText.scrollToEndOfDocument(nil) } }

    func renderLiveTranscript() {
        var phoneRows: [(String, String, String)] = []
        if !liveCallerHeading.isEmpty { phoneRows.append(("note", "", liveCallerHeading)) }
        for row in liveRows {
            let speaker = row["speaker"] as? String ?? ""
            phoneRows.append((speaker == "Arayan" ? "caller" : "assistant", speaker, row["text"] as? String ?? ""))
        }
        for (speaker, text, color, _) in liveExtras { phoneRows.append((color == nil ? "note" : "you", speaker, text)) }
        mobile.replace(phoneRows)
        liveFollow = liveAtBottom()
        let offset = liveText.enclosingScrollView?.contentView.bounds.origin
        renderingLive = true
        defer {
            renderingLive = false
            if !liveFollow, let offset = offset, let scroll = liveText.enclosingScrollView {
                scroll.contentView.scroll(to: offset); scroll.reflectScrolledClipView(scroll.contentView)
            }
        }
        liveText.string = ""
        if !liveCallerHeading.isEmpty { appendLiveNote(liveCallerHeading) }
        for row in liveRows {
            let speaker = row["speaker"] as? String ?? ""
            appendLive(speaker, row["text"] as? String ?? "", color: speaker == "Arayan" ? .systemBlue : .systemGreen)
        }
        for (speaker, text, color, stamp) in liveExtras {
            if let color = color { appendLive(speaker, text, color: color, stamp: stamp) }
            else { appendLiveNote(text) }
        }
    }
    static let liveClock: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm:ss"; return f }()
    func appendLive(_ speaker: String, _ text: String, color: NSColor, stamp: String? = nil) {
        let stamp = stamp ?? (renderingLive ? "" : Self.liveClock.string(from: Date()))
        if !renderingLive {
            liveFollow = liveAtBottom()
            liveExtras.append((speaker, text, color, stamp))
            mobile.append(kind: speaker == "Arayan" ? "caller" : (speaker == "Asistan" ? "assistant" : "you"), speaker: speaker, text: text)
        }
        // A tinted block per message, like the phone: the caller on the left, everyone else on the right.
        // Without an explicit width a block shrinks to one character and the text runs vertically.
        // A block paints its tint over its margins too, so the right-hand bubble is a one-column table
        // whose margin leaves the left quarter empty; each message needs its own table.
        let block: NSTextBlock
        if speaker == "Arayan" {
            block = NSTextBlock()
            block.setValue(75, type: .percentageValueType, for: .width)
        } else {
            let table = NSTextTable(); table.numberOfColumns = 1
            table.setValue(100, type: .percentageValueType, for: .width)
            table.setWidth(25, type: .percentageValueType, for: .margin, edge: .minX)
            block = NSTextTableBlock(table: table, startingRow: 0, rowSpan: 1, startingColumn: 0, columnSpan: 1)
        }
        block.backgroundColor = color.withAlphaComponent(0.13)
        block.setWidth(8, type: .absoluteValueType, for: .padding)
        let style = NSMutableParagraphStyle(); style.textBlocks = [block]
        let a = NSMutableAttributedString()
        a.append(NSAttributedString(string: speaker + (stamp.isEmpty ? "" : "  " + stamp) + "\n", attributes: [
            .font: NSFont.boldSystemFont(ofSize: 12), .foregroundColor: color, .paragraphStyle: style]))
        a.append(NSAttributedString(string: text + "\n", attributes: [
            .font: NSFont.systemFont(ofSize: 15), .foregroundColor: NSColor.labelColor, .paragraphStyle: style]))
        a.append(NSAttributedString(string: "\n", attributes: [.font: NSFont.systemFont(ofSize: 6)]))
        liveEmpty.isHidden = true
        liveCopy.isEnabled = true
        liveText.textStorage?.append(a)
        scrollLiveIfFollowing()
    }

    func appendLiveNote(_ note: String) {
        var text = note
        if !renderingLive {
            liveFollow = liveAtBottom()
            if text != liveCallerHeading { text = Self.liveClock.string(from: Date()) + " · " + text; liveExtras.append(("", text, nil, "")) }
            mobile.append(kind: text.contains("Arayan araya girdi") ? "interrupted" : "note", speaker: "", text: text)
        }
        let centered = NSMutableParagraphStyle(); centered.alignment = .center
        liveEmpty.isHidden = true
        liveCopy.isEnabled = true
        liveText.textStorage?.append(NSAttributedString(string: text + "\n\n", attributes: [
            .font: NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor.secondaryLabelColor, .paragraphStyle: centered]))
        scrollLiveIfFollowing()
    }

    /// Yazılan notu çalışan ajana iletir; ajan bunu konuşmanın akışında arayana söyler
    @objc func sendNote() {
        updateNoteControls()
        guard sendButton.isEnabled else { return }
        if deliverNote(noteField.stringValue, fromPhone: false) { noteField.stringValue = ""; updateNoteControls() }
    }
    @discardableResult func deliverNote(_ raw: String, fromPhone: Bool) -> Bool {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, inSession, stoppingDeadline == nil, let sid = sessionID else { appendLiveNote("Not gönderilemedi: etkin görüşme yok."); return false }
        guard text.unicodeScalars.count <= 1000 else { appendLiveNote("Not en fazla 1000 karakter olabilir."); return false }
        if sendCommand(["command": "note", "session_id": sid, "note_id": UUID().uuidString, "text": text]) {
            appendLive(fromPhone ? "iPhone'dan notun" : "Senin notun", text + " (kabul bekleniyor)", color: .systemPurple)
            return true
        }
        appendLiveNote("Not gönderilemedi; yeniden deneyin."); return false
    }
}
