import Cocoa

final class HistoryWindowController: NSObject, NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate {
    unowned let app: AppDelegate
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 560),
                          styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
    let table = NSTableView()
    let search = NSSearchField()
    let noteView = NSTextView()
    let heading = NSTextField(labelWithString: "Görüşmeler yükleniyor…")
    let count = NSTextField(labelWithString: "")
    let tabs = NSSegmentedControl(labels: ["Özet", "Döküm", "Notlar", "Tümü"], trackingMode: .selectOne, target: nil, action: nil)
    let copyButton = NSButton(title: "Kopyala", target: nil, action: nil)
    let openButton = NSButton(title: "TextEdit’te aç", target: nil, action: nil)
    private var notes: [CallDocument] = []
    private var shown: [CallDocument] = []
    private let reader = DispatchQueue(label: "com.mtahca.asistan.history", qos: .userInitiated)
    private var loadID = UUID()
    private var selected: CallDocument? { shown.indices.contains(table.selectedRow) ? shown[table.selectedRow] : nil }

    init(app: AppDelegate) {
        self.app = app
        super.init()
        window.title = "Görüşme geçmişi"
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 706, height: 350)
        let content = window.contentView!, b = content.bounds
        func add(_ view: NSView, _ frame: NSRect, _ mask: NSView.AutoresizingMask = []) {
            view.frame = frame
            view.autoresizingMask = mask
            content.addSubview(view)
        }
        let sidebar = NSVisualEffectView()
        sidebar.material = .sidebar
        add(sidebar, NSRect(x: 0, y: 0, width: 290, height: b.height), [.height])
        search.placeholderString = "Ad, numara veya metin ara"
        search.delegate = self
        add(search, NSRect(x: 14, y: b.height - 44, width: 262, height: 28), [.minYMargin])
        let list = NSScrollView()
        list.hasVerticalScroller = true
        list.drawsBackground = false
        add(list, NSRect(x: 0, y: 54, width: 290, height: b.height - 108), [.height])
        table.frame = list.bounds
        table.addTableColumn(NSTableColumn(identifier: .init("note")))
        table.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        table.headerView = nil
        table.rowHeight = 54
        table.style = .inset
        table.backgroundColor = .clear
        table.dataSource = self
        table.delegate = self
        list.documentView = table
        table.sizeLastColumnToFit()
        count.textColor = .secondaryLabelColor
        count.font = .systemFont(ofSize: 12)
        count.alignment = .right
        add(count, NSRect(x: 150, y: 18, width: 122, height: 18))
        add(NSButton(title: "Notlar klasörü", target: self, action: #selector(openFolder)), NSRect(x: 12, y: 12, width: 132, height: 30))
        heading.font = .systemFont(ofSize: 20, weight: .semibold)
        heading.lineBreakMode = .byTruncatingTail
        add(heading, NSRect(x: 312, y: b.height - 46, width: b.width - 334, height: 28), [.width, .minYMargin])
        tabs.target = self
        tabs.action = #selector(showSelected)
        tabs.selectedSegment = 0
        tabs.segmentDistribution = .fillEqually
        add(tabs, NSRect(x: 310, y: b.height - 88, width: b.width - 330, height: 30), [.width, .minYMargin])
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        add(scroll, NSRect(x: 310, y: 56, width: b.width - 330, height: b.height - 156), [.width, .height])
        noteView.frame = scroll.bounds
        noteView.isEditable = false
        noteView.usesFindBar = true
        noteView.textContainerInset = NSSize(width: 14, height: 16)
        noteView.isVerticallyResizable = true
        noteView.autoresizingMask = [.width]
        noteView.textContainer?.widthTracksTextView = true
        scroll.documentView = noteView
        openButton.target = self
        openButton.action = #selector(openSelected)
        add(openButton, NSRect(x: 310, y: 12, width: 132, height: 30))
        copyButton.target = self
        copyButton.action = #selector(copySection)
        copyButton.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)
        copyButton.imagePosition = .imageLeading
        add(copyButton, NSRect(x: b.width - 142, y: 12, width: 122, height: 30), [.minXMargin])
        copyButton.isEnabled = false
        openButton.isEnabled = false
        tabs.isEnabled = false
        window.setFrameAutosaveName("AsistanHistoryV2")
    }

    func show() {
        reload()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        window.makeFirstResponder(search)
    }

    func reload() {
        let folder = app.projectDir.appendingPathComponent("notlar")
        let id = UUID()
        loadID = id
        reader.async { [weak self] in
            let documents = RecentNotes.list(in: folder, limit: 500).map {
                CallDocument(note: $0, text: (try? String(contentsOf: $0.url, encoding: .utf8)) ?? "")
            }
            DispatchQueue.main.async { [weak self] in
                guard let self, self.loadID == id else { return }
                self.notes = documents
                self.filter()
            }
        }
    }

    func filter() {
        let url = selected?.note.url
        let query = CallDocument.searchKey(search.stringValue)
        shown = query.isEmpty ? notes : notes.filter { $0.index.contains(query) }
        count.stringValue = query.isEmpty ? "\(notes.count) görüşme" : "\(shown.count) sonuç"
        count.toolTip = "En son 500 görüşme içinde arama yapılır."
        table.reloadData()
        if !shown.isEmpty {
            let row = shown.firstIndex { $0.note.url == url } ?? 0
            table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
            table.scrollRowToVisible(row)
        }
        showSelected()
    }
    func controlTextDidChange(_ obj: Notification) { filter() }
    func numberOfRows(in tableView: NSTableView) -> Int { shown.count }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let doc = shown[row]
        let cell = NSTableCellView(frame: NSRect(x: 0, y: 0, width: 250, height: 54))
        let name = NSTextField(labelWithString: doc.caller)
        name.font = .systemFont(ofSize: 14, weight: .semibold)
        name.lineBreakMode = .byTruncatingTail
        name.frame = NSRect(x: 8, y: 27, width: 234, height: 20)
        name.autoresizingMask = [.width]
        cell.addSubview(name)
        cell.textField = name
        let time = NSTextField(labelWithString: doc.time)
        time.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        time.textColor = .secondaryLabelColor
        time.frame = NSRect(x: 8, y: 7, width: 234, height: 18)
        time.autoresizingMask = [.width]
        cell.addSubview(time)
        cell.toolTip = doc.note.title
        return cell
    }
    func tableViewSelectionDidChange(_ notification: Notification) { showSelected() }
    @objc func showSelected() {
        let doc = selected
        openButton.isEnabled = doc != nil
        tabs.isEnabled = doc != nil
        heading.stringValue = doc.map { $0.caller + "  ·  " + $0.time } ?? (notes.isEmpty ? "Henüz görüşme yok" : "Sonuç bulunamadı")
        let i = max(0, tabs.selectedSegment)
        let body = doc?.sections[i] ?? ""
        copyButton.isEnabled = !body.isEmpty
        let fallback = doc == nil ? (notes.isEmpty ? "Kaydedilen görüşmeler burada görünür." : "Başka bir ad veya sözcük deneyin.") :
            ["Bu görüşmenin özeti yok. Tam kaydı Tümü bölümünde bulabilirsiniz.", "Döküm bulunamadı.", "Not bulunamadı.", "Kayıt okunamadı."][i]
        let style = NSMutableParagraphStyle()
        style.lineSpacing = 4
        style.paragraphSpacing = 6
        noteView.textStorage?.setAttributedString(NSAttributedString(string: body.isEmpty ? fallback : body, attributes: [
            .font: NSFont.systemFont(ofSize: 15), .paragraphStyle: style,
            .foregroundColor: body.isEmpty ? NSColor.secondaryLabelColor : NSColor.labelColor]))
        noteView.scrollToBeginningOfDocument(nil)
    }
    @objc func copySection() {
        guard copyButton.isEnabled else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(noteView.string, forType: .string)
    }
    @objc func openSelected() { if let doc = selected { app.openInTextEdit(doc.note.url) } }
    @objc func openFolder() { app.openNotesFolder() }
}
