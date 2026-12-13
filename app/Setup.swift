import Cocoa
import ApplicationServices
import AVFoundation
import Contacts

final class InstallationPane: SettingsPane {
    unowned let owner: SetupController
    var window: NSWindow! = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 620, height: 690),
                                     styleMask: [.titled], backing: .buffered, defer: false)
    init(_ owner: SetupController) { self.owner = owner }
    func prepare() { owner.prepare() }
    func paneClosed() { owner.paneClosed() }
}

final class SetupController: NSObject, NSWindowDelegate, SettingsPane {
    let app: AppDelegate
    var window: NSWindow!
    var labels: [String: NSTextField] = [:]
    var logView: NSTextView!
    let installSections = NSSegmentedControl(labels: ["Kurulum günlüğü", "Yerel modeller"],
                                             trackingMode: .selectOne, target: nil, action: nil)
    private let installTabs = NSTabView(frame: NSRect(x: 30, y: 72, width: 560, height: 484))
    var installButton: NSButton!
    var finishButton: NSButton!
    var testButton: NSButton!
    lazy var installation = InstallationPane(self)
    private var statusFeedback: NSTextField!
    private var installFeedback: NSTextField!
    private var message = "" {
        didSet {
            statusFeedback?.stringValue = message
            installFeedback?.stringValue = message
        }
    }
    var timer: Timer?
    var installing = false
    var checkingAPI = false
    var checkProcess: Process?
    var checkedSettings: String?
    var checkGeneration = UUID()
    var localButtons: [NSButton] = []
    var localCheckButton: NSButton!
    var localUpdateButton: NSButton!
    var localBusy = false
    var localUpdateAvailable = false
    init(app: AppDelegate) { self.app = app; super.init(); build() }
    func label(_ text: String, at rect: NSRect, in parent: NSView, bold: Bool = false) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.frame = rect; field.font = bold ? .boldSystemFont(ofSize: 15) : .systemFont(ofSize: 12)
        field.isSelectable = true; parent.addSubview(field); return field
    }
    func button(_ text: String, action: Selector, at rect: NSRect, in parent: NSView) -> NSButton {
        let view = NSButton(title: text, target: self, action: action)
        view.bezelStyle = .rounded; view.frame = rect; parent.addSubview(view); return view
    }
    func build() {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 620, height: 690), styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "Asistan — Kurulum ve durum"; window.isReleasedWhenClosed = false; window.delegate = self
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Bilinmiyor"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "Bilinmiyor"
        let page = window.contentView!
        func section(_ title: String, _ symbol: String, _ y: CGFloat, _ action: Selector, _ name: String) {
            let icon = NSImageView(frame: NSRect(x: 25, y: y, width: 22, height: 22))
            icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            icon.contentTintColor = .controlAccentColor
            page.addSubview(icon)
            _ = label(title, at: NSRect(x: 56, y: y - 2, width: 300, height: 24), in: page, bold: true)
            _ = button(name, action: action, at: NSRect(x: 421, y: y - 4, width: 175, height: 30), in: page)
            let line = NSBox()
            line.boxType = .separator
            line.frame = NSRect(x: 24, y: y + 41, width: 572, height: 1)
            page.addSubview(line)
        }
        labels["status"] = label("", at: NSRect(x: 24, y: 636, width: 572, height: 34), in: page, bold: true)
        labels["status"]?.font = .systemFont(ofSize: 19, weight: .semibold)
        labels["detail"] = label("", at: NSRect(x: 24, y: 584, width: 572, height: 50), in: page)
        labels["detail"]?.textColor = .secondaryLabelColor
        section("Ses aygıtları", "waveform", 538, #selector(soundSettings), "Ses ayarları")
        labels["audio"] = label("", at: NSRect(x: 56, y: 466, width: 536, height: 62), in: page)
        section("Modeller ve bağlantı", "cpu", 420, #selector(modelSettings), "Modelleri düzenle")
        labels["models"] = label("", at: NSRect(x: 56, y: 355, width: 540, height: 54), in: page)
        labels["keys"] = label("", at: NSRect(x: 56, y: 300, width: 540, height: 54), in: page)
        labels["keys"]?.textColor = .secondaryLabelColor
        testButton = button("Bağlantıyı sına", action: #selector(checkAPI), at: NSRect(x: 50, y: 266, width: 182, height: 30), in: page)
        label("Test ücretli olabilir. Görüşme ve rehber içeriği gönderilmez.", at: NSRect(x: 244, y: 258, width: 345, height: 38), in: page).textColor = .secondaryLabelColor
        section("İzinler", "lock.shield", 204, #selector(openPermissionSettings), "İzin ayarlarını aç")
        labels["perms"] = label("", at: NSRect(x: 56, y: 144, width: 360, height: 48), in: page)
        _ = button("İzinleri iste", action: #selector(askPerms), at: NSRect(x: 421, y: 158, width: 175, height: 30), in: page)
        statusFeedback = label("", at: NSRect(x: 24, y: 76, width: 572, height: 58), in: page)
        labels["version"] = label("Asistan  \(version)  ·  Derleme \(build)", at: NSRect(x: 24, y: 20, width: 340, height: 22), in: page)
        labels["version"]?.textColor = .secondaryLabelColor

        let root = installation.window.contentView!
        labels["py"] = label("", at: NSRect(x: 24, y: 614, width: 313, height: 52), in: root)
        installButton = button("Ortamı kur", action: #selector(runInstall), at: NSRect(x: 340, y: 628, width: 256, height: 30), in: root)
        let tabs = installTabs
        tabs.tabViewType = .noTabsNoBorder
        tabs.drawsBackground = false
        installSections.frame = NSRect(x: 104, y: 564, width: 412, height: 32)
        installSections.selectedSegment = 0
        installSections.target = self
        installSections.action = #selector(switchInstallationPage)
        root.addSubview(installSections)
        let detailsTab = NSTabViewItem(identifier: "details")
        detailsTab.label = "Kurulum günlüğü"
        let details = NSView(frame: NSRect(x: 0, y: 0, width: 560, height: 490))
        _ = label("Yeni bir Mac’te önce ses ortamını kurun. Ardından Durum bölümünden ses aygıtlarını, model ayarlarını ve izinleri kontrol edin.", at: NSRect(x: 12, y: 422, width: 536, height: 48), in: details)
        _ = button("Uygulama dosyasını göster", action: #selector(revealApplication), at: NSRect(x: 8, y: 376, width: 248, height: 30), in: details)
        let scroll = NSScrollView(frame: NSRect(x: 12, y: 18, width: 536, height: 340))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        logView = NSTextView(frame: scroll.bounds); logView.isEditable = false
        logView.textContainerInset = NSSize(width: 10, height: 10)
        logView.font = .monospacedSystemFont(ofSize: 11, weight: .regular); logView.autoresizingMask = [.width]
        logView.isVerticallyResizable = true; logView.textContainer?.widthTracksTextView = true
        scroll.documentView = logView; details.addSubview(scroll)
        log("Kurulum ve bağlantı testlerinin sonuçları burada görünür.\n")
        detailsTab.view = details; tabs.addTabViewItem(detailsTab)
        let localTab = NSTabViewItem(identifier: "local"); localTab.label = "Yerel modeller"
        let local = NSView(frame: tabs.contentRect)
        _ = label("Yerel ses modelleri", at: NSRect(x: 12, y: 490, width: 536, height: 28), in: local, bold: true)
        _ = label("Gemini Live veya GPT-Live kullanırken gerekmez ve ilk kurulumda indirilmez. “Yerel ses” modunu kullanmak isterseniz buradan kurun (yaklaşık 3 GB indirir). Yeni sürümler için denetleyip güncelleyebilirsiniz; güncelleme sınanır, başarısız olursa eski sürüme dönülür.", at: NSRect(x: 12, y: 410, width: 536, height: 72), in: local)
        labels["localmodels"] = label("", at: NSRect(x: 12, y: 280, width: 536, height: 120), in: local)
        localButtons.append(button("Yerel modelleri kur (internet gerekir)", action: #selector(installLocal), at: NSRect(x: 12, y: 238, width: 300, height: 30), in: local))
        localCheckButton = button("Güncellemeleri denetle", action: #selector(checkLocalUpdates), at: NSRect(x: 12, y: 198, width: 300, height: 30), in: local)
        localUpdateButton = button("Güncelle", action: #selector(updateLocal), at: NSRect(x: 324, y: 198, width: 224, height: 30), in: local)
        labels["localcheck"] = label("", at: NSRect(x: 12, y: 80, width: 536, height: 108), in: local)
        for field in local.subviews { field.frame.origin.y -= 54 }
        localTab.view = local; tabs.addTabViewItem(localTab)
        root.addSubview(tabs)
        installFeedback = label("", at: NSRect(x: 24, y: 8, width: 390, height: 54), in: root)
        _ = button("Duruma git", action: #selector(showStatus), at: NSRect(x: 430, y: 18, width: 166, height: 32), in: root)
        finishButton = button("Başlat / Kapat", action: #selector(finish), at: NSRect(x: 430, y: 14, width: 166, height: 32), in: window.contentView!)
        finishButton.bezelColor = .controlAccentColor
    }
    func prepare() {
        refresh()
        timer?.invalidate(); timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.refresh() }
    }
    func paneClosed() { timer?.invalidate(); timer = nil }
    func windowWillClose(_ notification: Notification) { paneClosed() }
    func log(_ text: String) {
        logView.textStorage?.append(NSAttributedString(string: text, attributes: [.font: NSFont.monospacedSystemFont(ofSize: 11, weight: .regular), .foregroundColor: NSColor.labelColor]))
        logView.scrollToEndOfDocument(nil)
    }
    func invalidateAPICheck() {
        if checkedSettings != nil { message = "Ayarlar değişti. Bağlantıyı yeniden sınayın." }
        checkedSettings = nil
    }
    func stopAPICheck() {
        checkGeneration = UUID()
        if checkProcess?.isRunning == true { checkProcess?.terminate() }
    }
    func refresh() {
        let status = app.setupStatus(); let values = app.savedSettings()

        labels["status"]?.stringValue = app.statusLine.title.isEmpty ? "Kurulum kontrol ediliyor" : app.statusLine.title
        let ready = status.audio && status.py && status.key && status.perms && app.agentReady && !app.paused && !app.busy
        labels["status"]?.textColor = ready ? .systemGreen : .labelColor
        if app.busy { labels["detail"]?.stringValue = "Görüşme devam ediyor. Model, anahtar ve bağlantı testini görüşme bittikten sonra değiştirebilirsiniz." }
        else if app.paused { labels["detail"]?.stringValue = "Menüden arama karşılamayı yeniden etkinleştirin. Duraklatma açıkken yeni aramalar karşılanmaz." }
        else { labels["detail"]?.stringValue = ready ? "Arama karşılamaya hazır. Model bağlantısını aşağıdan ayrıca sınayabilirsiniz." : (!status.perms ? "Erişilebilirlik ve mikrofon izinlerini tamamlayın. İşaretler çalışan uygulamanın kullandığı izni gösterir." : (!status.audio ? "Eksik ses aygıtlarını Ses ayarları bölümünden kurun." : (!status.py ? "Kurulum bölümünden ses ortamını kurun." : (!status.key ? "Seçili modellerin anahtarlarını Modeller ve API anahtarları bölümünden girin." : (app.agentFailure ?? app.preparationText))))) }
        func mark(_ good: Bool) -> String { good ? "✓ " : "○ " }
        labels["audio"]?.stringValue = mark(namedAudioDevice(BetaAudio.listenName, input: true) != nil) + "Asistan Dinleme\n" + mark(namedAudioDevice(BetaAudio.playbackName, input: false) != nil) + BetaAudio.playbackName + "\n" + mark(namedAudioDevice(BetaAudio.microphoneName, input: true) != nil) + BetaAudio.microphoneName
        let voiceMode = (try? BetaModelConfiguration.voiceMode(in: values)) ?? BetaModelConfiguration.defaultVoiceMode
        let online = voiceMode != "local", gemini = voiceMode == "gemini-live"
        let localModelState = online ? (gemini ? "Gemini Live" : "GPT-Live") + " · yerel ses modeli gerekmez" : (app.localModelsReady ? "✓ Konuşma tanıma ve Türkçe ses sınandı" : (app.agent?.isRunning == true && app.agentFailure == nil ? "… Yerel modeller hazırlanıyor" : "○ Modeller başlatıldığında sınanır"))
        labels["py"]?.stringValue = mark(status.py) + (online ? "Ses bağlantısı ortamı\n" : "Yerel konuşma ortamı\n") + localModelState
        do {
            let choices = try BetaModelConfiguration.choices(in: values)
            let voice = gemini ? "Ses: " + BetaModelConfiguration.geminiModelTitle(in: values) + " (" + (try BetaModelConfiguration.geminiVoice(in: values)) + ") · Arka plan: "
                : (online ? "Ses: GPT-Live 1.1 (" + (try BetaModelConfiguration.liveVoice(in: values)).capitalized + ") · Arka plan: " : "Görüşme: ")
            labels["models"]?.stringValue = voice + choices.conversation.display + "\nÖzet: " + choices.summary.display
            let providers = try BetaModelConfiguration.requiredProviders(in: values)
            labels["keys"]?.stringValue = providers.map { provider in
                let exists = (values[BetaModelConfiguration.credentialKeys[provider]!]?.count ?? 0) > 20
                return BetaModelConfiguration.providerTitle(provider) + ": " + (exists ? "anahtar kayıtlı" : "anahtar eksik")
            }.joined(separator: " · ") + "\nHesap ve model erişimi bağlantı testiyle doğrulanır."
        } catch { labels["models"]?.stringValue = error.localizedDescription; labels["keys"]?.stringValue = "Model ayarlarını yeniden kaydedin." }
        let ax = AXIsProcessTrusted(), mic = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        let contacts = CNContactStore.authorizationStatus(for: .contacts) == .authorized
        labels["perms"]?.stringValue = mark(ax) + "Erişilebilirlik · " + mark(mic) + "Mikrofon\nRehber: " + (contacts ? "izinli" : "isteğe bağlı; gerekli değil")
        let hub = LocalModels.hubDirectory()
        labels["localmodels"]?.stringValue = LocalModels.describe(LocalModels.installed(hub: hub), packageVersion: LocalModels.packageVersion(venv: app.projectDir.appendingPathComponent(".venv")))
        let localIdle = !installing && !checkingAPI && !localBusy && !app.busy && !(app.agent?.isRunning ?? false)
        localButtons.forEach { $0.isEnabled = localIdle }
        localCheckButton.isEnabled = !installing && !checkingAPI && !localBusy && !app.busy && FileManager.default.isExecutableFile(atPath: app.projectDir.appendingPathComponent(".venv/bin/python").path)
        localUpdateButton.isEnabled = localIdle && localCheckButton.isEnabled && localUpdateAvailable
        installButton.isEnabled = !installing && !localBusy && !checkingAPI && !app.busy && !(app.agent?.isRunning ?? false)
        installButton.title = installing ? "Kuruluyor…" : (status.py ? (online ? "Ses bağlantısı ortamını onar" : "Ortamı onar / modelleri sına") : "Ortamı kur (internet gerekir)")
        testButton.isEnabled = status.py && status.key && !app.busy && !installing && !checkingAPI
        testButton.title = checkingAPI ? "Bağlantı sınanıyor…" : "Bağlantıyı sına"
        finishButton.isEnabled = !installing && !app.busy
        finishButton.title = app.agent?.isRunning == true ? "Kapat" : "Asistan’ı başlat"
        if !checkingAPI, let checked = checkedSettings {
            let current = try? String(contentsOf: app.projectDir.appendingPathComponent(".env"), encoding: .utf8)
            if current != checked { invalidateAPICheck(); message = "Ayarlar değişti. Bağlantıyı yeniden sınayın." }
        }
    }
    @objc func switchInstallationPage() {
        installTabs.selectTabViewItem(at: installSections.selectedSegment)
    }
    @objc func showStatus() { app.openSettings("status") }
    @objc func modelSettings() { app.showModelSettings() }
    @objc func soundSettings() { app.showSoundPrefs() }
    @objc func revealApplication() { NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL]) }
    @objc func openPermissionSettings() { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!) }
    @objc func askPerms() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts); AVCaptureDevice.requestAccess(for: .audio) { _ in }
        CNContactStore().requestAccess(for: .contacts) { _, _ in }
    }
    @objc func checkAPI() {
        let status = app.setupStatus()
        guard status.py, status.key, !app.busy, !installing, !checkingAPI else { return }
        let settings = (try? String(contentsOf: app.projectDir.appendingPathComponent(".env"), encoding: .utf8)) ?? ""
        let generation = UUID(); checkGeneration = generation; checkingAPI = true; checkedSettings = nil
        let process = Process(); process.executableURL = app.projectDir.appendingPathComponent(".venv/bin/python")
        process.arguments = ["-B", "-u", app.resDir.appendingPathComponent("agent.py").path, "--check-api"]
        process.environment = app.modelEnvironment(); process.currentDirectoryURL = app.projectDir
        let output = Pipe(); process.standardOutput = output; process.standardError = FileHandle.nullDevice
        checkProcess = process; message = "Seçili modeller küçük bir deneme isteğiyle sınanıyor…"; refresh()
        do {
            try process.run()
            DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
                guard let self = self, self.checkGeneration == generation, process.isRunning else { return }
                process.terminate()
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { if process.isRunning { kill(process.processIdentifier, SIGKILL) } }
            }
            DispatchQueue.global().async { [weak self] in
                let data = output.fileHandleForReading.readDataToEndOfFile(); process.waitUntilExit()
                DispatchQueue.main.async {
                    guard let self = self, self.checkGeneration == generation else { return }
                    self.checkingAPI = false; self.checkProcess = nil
                    let current = try? String(contentsOf: self.app.projectDir.appendingPathComponent(".env"), encoding: .utf8)
                    if current != settings { self.message = "Ayarlar değişti; bağlantıyı yeniden sınayın."; self.refresh(); return }
                    if let result = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let checks = result["checks"] as? [[String: Any]], !checks.isEmpty {
                        let message = checks.map { row in
                            ((row["ok"] as? Bool) == true ? "✓ " : "○ ") + (row["model"] as? String ?? "Model") + ": " + (row["message"] as? String ?? "Doğrulanamadı")
                        }.joined(separator: "\n")
                        self.checkedSettings = settings
                        self.message = checks.allSatisfy({ $0["ok"] as? Bool == true }) ? "Seçili modellerin bağlantısı doğrulandı." : "Bağlantı testi başarısız; Kurulum günlüğüne bakın."
                        self.log(message + "\n")
                    } else { self.message = "Bağlantı doğrulanamadı veya zaman aşımı. Model ayarlarını ve interneti kontrol edin." }
                    self.refresh()
                }
            }
        } catch { checkingAPI = false; checkProcess = nil; message = "Bağlantı testi başlatılamadı."; refresh() }
    }
    @objc func runInstall() { runSetup(mode: (try? BetaModelConfiguration.voiceMode(in: app.savedSettings())) ?? BetaModelConfiguration.defaultVoiceMode) }
    @objc func installLocal() { runSetup(mode: "local") }
    func runSetup(mode: String) {
        guard !installing, !checkingAPI, !localBusy, !app.busy, !(app.agent?.isRunning ?? false) else { return }
        installing = true; refresh()
        let process = Process(); process.executableURL = URL(fileURLWithPath: "/bin/bash")
        process.arguments = [app.resDir.appendingPathComponent("setup.sh").path, app.projectDir.path, app.resDir.path, mode]
        var env = ProcessInfo.processInfo.environment; env["PATH"] = "/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"; env["HOME"] = NSHomeDirectory(); process.environment = env
        let pipe = Pipe(); process.standardOutput = pipe; process.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            if data.isEmpty { handle.readabilityHandler = nil; return }
            DispatchQueue.main.async { self?.log(String(decoding: data, as: UTF8.self)) }
        }
        process.terminationHandler = { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }; self.installing = false
                self.message = result.terminationStatus == 0 ? (mode == "local" ? "Yerel modeller kuruldu. Modeller ekranından “Yerel ses” modunu seçebilirsiniz." : "Ortam kuruldu. Asistan’ı başlatabilirsiniz.") : "Kurulum tamamlanamadı. Kurulum günlüğüne bakın."
                self.refresh()
            }
        }
        do { try process.run(); log("Kurulum başladı…\n"); message = "İlerleme Kurulum günlüğünde." }
        catch { installing = false; message = "Kurulum başlatılamadı."; refresh() }
    }
    func runLocalTool(_ arguments: [String], busyText: String, done: @escaping (Int32, String) -> Void) {
        let python = app.projectDir.appendingPathComponent(".venv/bin/python")
        guard !localBusy, FileManager.default.isExecutableFile(atPath: python.path) else { return }
        localBusy = true; message = busyText; refresh()
        let process = Process(); process.executableURL = python
        process.arguments = ["-B", "-u", app.resDir.appendingPathComponent("local_models.py").path] + arguments
        var env = ProcessInfo.processInfo.environment
        env["ASISTAN_HOME"] = app.projectDir.path; env["ASISTAN_RES"] = app.resDir.path
        env["ASISTAN_UV"] = app.projectDir.appendingPathComponent("bin/uv").path
        process.environment = env; process.currentDirectoryURL = app.projectDir
        let pipe = Pipe(); process.standardOutput = pipe; process.standardError = pipe
        DispatchQueue.global().async { [weak self] in
            do { try process.run() } catch {
                DispatchQueue.main.async { self?.localBusy = false; self?.message = "Araç başlatılamadı."; self?.refresh() }
                return
            }
            let data = pipe.fileHandleForReading.readDataToEndOfFile(); process.waitUntilExit()
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.localBusy = false
                done(process.terminationStatus, String(decoding: data, as: UTF8.self))
                self.refresh()
            }
        }
    }
    @objc func checkLocalUpdates() {
        runLocalTool(["check"], busyText: "Yeni sürümler denetleniyor…") { [weak self] status, output in
            guard let self = self else { return }
            let line = output.split(separator: "\n").last.map(String.init) ?? ""
            if status == 0, let data = line.data(using: .utf8), let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let summary = LocalModels.updateSummary(json)
                self.localUpdateAvailable = summary.available
                self.labels["localcheck"]?.stringValue = summary.text
                self.message = summary.available ? "Yerel modeller için güncelleme var." : "Denetim bitti."
            } else {
                self.localUpdateAvailable = false
                self.labels["localcheck"]?.stringValue = "Denetim başarısız. Kurulum günlüğüne bakın."
                self.log(output)
            }
        }
    }
    @objc func updateLocal() {
        guard localUpdateAvailable else { return }
        runLocalTool(["update"], busyText: "Güncelleniyor ve sınanıyor; birkaç dakika sürebilir…") { [weak self] status, output in
            guard let self = self else { return }
            self.log(output)
            self.localUpdateAvailable = status != 0
            self.labels["localcheck"]?.stringValue = status == 0 ? "Güncellendi ve sınandı." : "Güncelleme başarısız; önceki sürüme dönüldü. Kurulum günlüğüne bakın."
            self.message = status == 0 ? "Yerel modeller güncellendi." : "Güncelleme tamamlanamadı."
        }
    }
    @objc func finish() {
        guard !installing, !app.busy else { return }
        if app.agent?.isRunning == true { window.close(); return }
        let status = app.setupStatus()
        guard status.audio && status.py && status.key && status.perms else { message = "Eksik ortam, ses aygıtı, anahtar veya izni tamamlayın."; return }
        app.startAgentIfNeeded(); window.close()
    }
}
