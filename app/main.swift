// Asistan — menü çubuğu uygulaması
// FaceTime/Telefon ve WhatsApp sesli aramalarını Asistan ses sürücüsü ve sistem sesi kaydıyla karşılar.
// Ses aygıtları kalıcıdır; arama başında, sonunda veya devralmada değiştirilmez.

import Cocoa
import ApplicationServices
import AVFoundation
import CoreAudio
import UserNotifications
import Contacts
import ServiceManagement

var logHandle: FileHandle?
let logLock = NSLock()
func logLine(_ s: String) {
    logLock.lock(); defer { logLock.unlock() }
    let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
    let line = "[\(f.string(from: Date()))] \(s)\n"
    if let d = line.data(using: .utf8) { logHandle?.write(d) }
}


// MARK: - Uygulama

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var projectDir = AppMigration.dataDirectory(home: URL(fileURLWithPath: NSHomeDirectory()))  // kullanıcı verisi
    var resDir = Bundle.main.resourceURL ?? Bundle.main.bundleURL                                  // agent.py, setup.sh
    var setupController: SetupController?
    var statusItem: NSStatusItem!
    let quickModel = PanelModel()
    let quickPopover = NSPopover()
    var classicMenu: NSMenu!
    var statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    var answerItems: [AnswerMode: NSMenuItem] = [:]
    var lastNoteItem: NSMenuItem!
    var panel: NSPanel!
    var panelTitle: NSTextField!
    var panelIcon: NSImageView!
    var answerButton: NSButton!


    var sessionID: String?
    var agentGeneration = UUID()
    var wasCallActive = false
    var answeredCard = false
    var closingCard: String?
    var connectionDeadline: Date?
    var appleInputBeforeAnswer: Bool?
    var cardApplication: String?
    var sessionWatchdog: Date?
    var stoppingDeadline: Date?
    var agent: Process?
    var agentReady = false
    // Readiness of the loaded local engines persists while a call uses the agent.
    var localModelsReady = false
    var agentFailure: String?
    var preparationText = ""
    var inSession = false
    var busy = false           // asistanla cevaplanan bir arama sürüyor
    var answered = false       // bu bildirim için cevap verildi (kendimiz ya da kullanıcı)
    var dismissed = false      // kullanıcı paneli kapattı
    var missing = 0
    var liveWindow: NSWindow!
    var liveRows: [[String: Any]] = []
    var liveExtras: [(String, String, NSColor?, String)] = []  // speaker, text, color (nil: note), clock time
    var liveCallerHeading = ""
    var renderingLive = false
    var liveText: NSTextView!
    var showLive = (UserDefaults.standard.object(forKey: "showLive") as? Bool) ?? true
    var liveItem: NSMenuItem!
    var loginItem: NSMenuItem!
    var noteField: NSTextField!
    var agentInput: FileHandle?
    var bannerTexts: [CallerLabel] = []
    var bannerSource: CallSource = .apple
    var sessionSource: CallSource?
    var humanCallActive = false
    let lineDecoder = AgentLineDecoder()
    let diagnosticDecoder = AgentLineDecoder()
    var lastNotePath: String?
    lazy var mobile = MobileBridge()
    var mobileSettings: MobileSettingsController?
    var mobileItem: NSMenuItem!
    var focusAuto = UserDefaults.standard.bool(forKey: "betaFocusAuto")
    let focusMonitor = FocusMonitor()
    var offerToken: String?
    var offerIdentity = ""
    var sessionCaller = ""
    var autoMode = UserDefaults.standard.bool(forKey: "autoMode")
    var paused = UserDefaults.standard.bool(forKey: "paused")
    var lastPermissionState: String?
    var callFailure: (text: String, expires: Date)?
    var manualAnswer = false
    var modelSettings: ModelSettingsController?
    var personalization: PersonalizationController?
    var endItem: NSMenuItem!
    var takeItem: NSMenuItem!
    var endButton: NSButton!
    var takeButton: NSButton!
    var sendButton: NSButton!
    var liveStatus: NSTextField!
    let liveName = NSTextField(labelWithString: "")
    let liveIcon = NSImageView()
    let liveTimer = NSTextField(labelWithString: "")
    let liveHint = NSTextField(labelWithString: "")
    let liveEmpty = NSTextField(labelWithString: "Görüşme başladığında konuşma burada görünür.")
    var liveCopy: NSButton!
    var sessionStarted: Date?
    var sessionFinished: Date?
    var liveSource: CallSource?
    var usingLegacyData = false
    var statusSymbol = ""
    var liveFollow = true
    var quickNotePopup: NSPopUpButton!
    var recentMenu: NSMenu!
    var ringerName = ""
    var ringDiagnosticSaved = false
    var lastUnrecognizedWarning = Date.distantPast
    var settingsCache: (modified: Date?, values: [String: String])?
    let routeQueue = DispatchQueue(label: "com.mtahca.asistan.call-route")
    var routeFallback = (UserDefaults.standard.object(forKey: "routeFallbackDefaultInput") as? Bool) ?? true
    var settingsWindow: SettingsWindow?
    var performancePane: PerformancePane?
    var historyWindow: HistoryWindowController?
    @objc func showHistory() {
        if historyWindow == nil { historyWindow = HistoryWindowController(app: self) }
        historyWindow?.show()
    }
    /// Every settings area is a tab of one window; the menu items open the matching tab.
    func openSettings(_ tab: String) {
        if settingsWindow == nil {
            if setupController == nil { setupController = SetupController(app: self) }
            if modelSettings == nil { modelSettings = ModelSettingsController(app: self) }
            if soundPrefs == nil { soundPrefs = SoundPrefsController(app: self) }
            if personalization == nil { personalization = PersonalizationController(app: self) }
            if mobileSettings == nil { mobileSettings = MobileSettingsController(app: self) }
            let window = SettingsWindow()
            window.add("status", "Durum", setupController!)
            window.add("setup", "Kurulum", setupController!.installation)
            window.add("models", "Modeller", modelSettings!)
            let performance = PerformancePane(app: self)
            performancePane = performance
            window.add("performance", "Performans", performance)
            window.add("sound", "Ses aygıtları", soundPrefs!)
            window.add("personal", "Kişiselleştirme", personalization!)
            window.add("mobile", "iPhone ve Odak", mobileSettings!)
            window.finish()
            settingsWindow = window
        }
        settingsWindow?.show(tab)
    }
    @objc func showPersonalization() { openSettings("personal") }
    @objc func restartFromMenu() {
        guard !busy else { notify("Görüşme sürüyor", "Görüşme bittikten sonra yeniden başlatabilirsiniz."); return }
        restartAgent()
    }
    @objc func showModelSettings() { openSettings("models") }
    @objc func togglePaused() { setPaused(!paused) }
    func setPaused(_ value: Bool) {
        paused = value; UserDefaults.standard.set(paused, forKey: "paused")
        refreshAnswerMenu()
        if paused { hidePanel() }
        updateStatus()
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        resolveProjectDir()
        openLog()
        logLine("Uygulama başladı. Sürüm: \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") ?? "?"). Uygulama: \(Bundle.main.bundleURL.path). Klasör: \(projectDir.path)")
        guard ensureSingleInstance() else { return }
        if usingLegacyData {
            logLine("Asistan Beta açık; veriler taşınmadan eski klasörden kullanılıyor")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                self?.notify("Asistan Beta hâlâ açık", "Aynı aramayı iki uygulama karşılamasın diye Beta’dan çıkıp Asistan’ı yeniden açın; veriler o zaman taşınır.")
            }
        }

        installDefaultListeners()
        if CallAudioRoute.restoreDefaultInput() { logLine("Önceki görüşmeden kalan sistem mikrofonu geri alındı") }
        // Ajan aygıtları açılışta listelediği için Asistan Dinleme ajandan önce hazır olmalı.
        if !ListenTap.shared.start() { logLine("Asistan Dinleme açılamadı: \(ListenTap.shared.failure ?? "?")") }

        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        if !AXIsProcessTrustedWithOptions(opts) {
            logLine("Erişilebilirlik izni yok — Sistem Ayarları > Gizlilik ve Güvenlik > Erişilebilirlik")
        }
        AVCaptureDevice.requestAccess(for: .audio) { ok in logLine("Mikrofon izni: \(ok)") }
        CNContactStore().requestAccess(for: .contacts) { ok, _ in logLine("Rehber izni: \(ok)") }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        configureNotifications()

        let mainMenu = NSMenu()
        let applicationItem = NSMenuItem()
        let applicationMenu = NSMenu(title: "Asistan")
        applicationMenu.addItem(withTitle: "Ayarlar…", action: #selector(showSetup), keyEquivalent: ",").target = self
        applicationMenu.addItem(withTitle: "Ses ajanını yeniden başlat", action: #selector(restartFromMenu), keyEquivalent: "").target = self
        applicationMenu.addItem(NSMenuItem.separator())
        applicationMenu.addItem(withTitle: "Asistan’dan çık", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        applicationItem.submenu = applicationMenu
        mainMenu.addItem(applicationItem)
        let editItem = NSMenuItem()
        mainMenu.addItem(editItem)
        let edit = NSMenu(title: "Düzen")
        edit.addItem(NSMenuItem(title: "Kes", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        edit.addItem(NSMenuItem(title: "Kopyala", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        edit.addItem(NSMenuItem(title: "Yapıştır", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        edit.addItem(NSMenuItem(title: "Tümünü Seç", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editItem.submenu = edit
        NSApp.mainMenu = mainMenu
        buildStatusItem()
        buildPanel()
        buildLiveWindow()
        mobile.onNote = { [weak self] text in self?.deliverNote(text, fromPhone: true) ?? false }
        mobile.onEnd = { [weak self] in
            guard let self, self.inSession, self.stoppingDeadline == nil else { return false }
            self.endSession()
            self.updateStatus()
            return true
        }
        mobile.onAnswer = { [weak self] in
            guard let self, let offer = self.offerToken else { return false }
            self.publishMobileState()
            guard self.offerToken == offer, !self.dismissed else { return false }
            self.beginAnswer(manual: true, expectedOffer: offer)
            return self.busy
        }
        mobile.onPause = { [weak self] on in self?.setPaused(on) }
        mobile.onChanged = { [weak self] in self?.refreshMobileMenu(); self?.mobileSettings?.refresh() }
        mobile.setQuickNotes(QuickNotes.load())
        mobile.startIfEnabled()
        if let notes = try? FileManager.default.contentsOfDirectory(at: projectDir.appendingPathComponent("notlar"), includingPropertiesForKeys: nil) {
            lastNotePath = notes.filter { $0.pathExtension == "md" }.sorted { $0.lastPathComponent < $1.lastPathComponent }.last?.path
        }
        publishHistory(fresh: false)
        let st = setupStatus()
        let configured = st.audio && st.py && st.key
        if configured { startAgent() }
        CallObserver.shared.start()
        Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in self?.tick() }
        updateStatus()
        if !configured || !st.perms { openSettings(st.py ? "status" : "setup") }
    }

    /// Two copies once answered the same call. Runs before anything touches audio or the agent.
    func ensureSingleInstance() -> Bool {
        let me = NSRunningApplication.current
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0.processIdentifier != me.processIdentifier && !$0.isTerminated }
        let decision = SingleInstance.decide(selfPath: Bundle.main.bundleURL.path,
            others: others.map { (pid: $0.processIdentifier, path: $0.bundleURL?.path ?? "?") })
        switch decision {
        case .run:
            return true
        case .replace(let pids):
            let old = others.filter { pids.contains($0.processIdentifier) }
            logLine("Başka bir Asistan kopyası açıktı; kapatılıyor: \(old.map { $0.bundleURL?.path ?? "?" }.joined(separator: ", "))")
            old.forEach { $0.terminate() }
            let deadline = Date().addingTimeInterval(8)
            while old.contains(where: { !$0.isTerminated }) && Date() < deadline {
                RunLoop.current.run(until: Date().addingTimeInterval(0.2))
            }
            old.filter { !$0.isTerminated }.forEach { $0.forceTerminate() }
            return true
        case .quit(let path):
            logLine("Asistan zaten açık (\(path)); bu kopya kapanıyor: \(Bundle.main.bundleURL.path)")
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Asistan zaten açık"
            alert.informativeText = "Aynı aramayı iki Asistan karşılamasın diye bu kopya kapanıyor. Açık olan: \(path)"
            alert.runModal()
            // Not NSApp.terminate: its cleanup would reset the running copy's audio devices.
            exit(0)
        }
    }

    func applicationWillTerminate(_ n: Notification) {
        CallAudioRoute.restoreDefaultInput()  // not on routeQueue: it may be waiting for the main thread
        ListenTap.shared.stop()
        mobile.shutdown()
        setupController?.stopAPICheck()
        sendCommand(["command": "shutdown"])
        agent?.terminate()
    }


    func resolveProjectDir() {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let betaRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: AppMigration.legacyBundleID).isEmpty
        projectDir = AppMigration.resolveDataDirectory(home: home, legacyRunning: betaRunning)
        usingLegacyData = projectDir.path == AppMigration.legacyDataDirectory(home: home).path
        resDir = Bundle.main.resourceURL ?? Bundle.main.bundleURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    }

    /// Kurulum durumu: (ses aygıtları, Python ortamı, API anahtarı, izinler)
    func setupStatus() -> (audio: Bool, py: Bool, key: Bool, perms: Bool) {
        let audio = loopbackAudioReady()
        let fm = FileManager.default
        let pyExe = fm.isExecutableFile(atPath: projectDir.appendingPathComponent(".venv/bin/python").path)
        let mode = (try? BetaModelConfiguration.voiceMode(in: savedSettings())) ?? BetaModelConfiguration.defaultVoiceMode
        let marker = fm.fileExists(atPath: projectDir.appendingPathComponent(".deps_ok").path) || (mode != "local" && fm.fileExists(atPath: projectDir.appendingPathComponent(".deps_ok_online").path))
        let py = pyExe && marker
        let values = savedSettings()
        let key = (try? BetaModelConfiguration.missingCredentials(in: values).isEmpty) ?? false
        let perms = AXIsProcessTrusted()
            && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized

        return (audio, py, key, perms)
    }

    /// Read every 0.4 s by the status tick; re-parse only when the file changes.
    func savedSettings() -> [String: String] {
        let url = projectDir.appendingPathComponent(".env")
        let modified = (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
        if let cache = settingsCache, cache.modified == modified { return cache.values }
        let values = BetaModelConfiguration.values(in: (try? String(contentsOf: url, encoding: .utf8)) ?? "")
        settingsCache = (modified, values)
        return values
    }
    func modelEnvironment() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        let values = savedSettings()
        for (key, fallback) in [("VOICE_MODE", BetaModelConfiguration.defaultVoiceMode), ("LLM_PROVIDER", values.isEmpty ? "google" : "anthropic"), ("CLAUDE_MODEL", "claude-haiku-5-5"),
                                ("OPENAI_MODEL", "gpt-6-luna"), ("GEMINI_MODEL", BetaModelChoice.defaultModel("google")), ("SUMMARY_PROVIDER", ""), ("SUMMARY_MODEL", "")] {
            env[key] = values[key] ?? fallback
        }
        env["ASISTAN_HOME"] = projectDir.path
        return env
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSetup(); return true
    }
    func startAgentIfNeeded() {
        if agent == nil || !(agent?.isRunning ?? false) { startAgent() }
        updateStatus()
    }

    @objc func showSetup() { openSettings("status") }

    func openLog() {
        let path = projectDir.appendingPathComponent("app.log").path
        if let attrs = try? FileManager.default.attributesOfItem(atPath: path),
           let size = attrs[.size] as? Int, size > 1_000_000 {
            let previous = path + ".previous"
            try? FileManager.default.removeItem(atPath: previous)
            try? FileManager.default.moveItem(atPath: path, toPath: previous)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: previous)
        }
        if !FileManager.default.fileExists(atPath: path) {
            FileManager.default.createFile(atPath: path, contents: nil, attributes: [.posixPermissions: 0o600])
        }
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: path)
        logHandle = FileHandle(forWritingAtPath: path)
        logHandle?.seekToEndOfFile()
    }

    // MARK: Menü çubuğu

    func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let b = statusItem.button {
            if let img = NSImage(systemSymbolName: "phone.circle", accessibilityDescription: "Asistan") {
                b.image = img
            } else {
                b.title = "☎︎"
            }
        }
        let menu = NSMenu(); menu.autoenablesItems = false
        statusLine.isEnabled = false; menu.addItem(statusLine); menu.addItem(.separator())
        func item(_ title: String, _ action: Selector, _ targetMenu: NSMenu = menu, key: String = "") -> NSMenuItem {
            let view = NSMenuItem(title: title, action: action, keyEquivalent: key)
            view.target = self
            targetMenu.addItem(view)
            return view
        }
        let answerHeader = NSMenuItem(title: "Gelen aramalar", action: nil, keyEquivalent: ""); answerHeader.isEnabled = false
        menu.addItem(answerHeader)
        for mode in AnswerMode.allCases {
            let entry = item(mode.title, #selector(chooseAnswerMode(_:)), key: mode == .off ? "p" : "")
            entry.representedObject = mode.rawValue; entry.indentationLevel = 1; answerItems[mode] = entry
        }
        refreshAnswerMenu()
        mobileItem = item("iPhone ve Odak…", #selector(showMobileSettings))
        mobileItem.image = NSImage(systemSymbolName: "iphone", accessibilityDescription: nil)
        refreshMobileMenu()
        menu.addItem(.separator())
        item("Canlı görüşmeyi aç", #selector(openLiveWindow)).image = NSImage(systemSymbolName: "waveform", accessibilityDescription: nil)
        takeItem = item("Görüşmeyi devral", #selector(takeOver), key: "d")
        endItem = item("Aramayı sonlandır", #selector(endSession), key: "e")
        takeItem.image = NSImage(systemSymbolName: "mic", accessibilityDescription: nil)
        endItem.image = NSImage(systemSymbolName: "phone.down", accessibilityDescription: nil)
        menu.addItem(.separator())
        lastNoteItem = item("Son notu aç", #selector(openLastNote)); lastNoteItem.isEnabled = false
        let recentItem = NSMenuItem(title: "Son görüşmeler", action: nil, keyEquivalent: "")
        recentItem.image = NSImage(systemSymbolName: "clock", accessibilityDescription: nil)
        lastNoteItem.image = NSImage(systemSymbolName: "note.text", accessibilityDescription: nil)
        recentMenu = NSMenu(); recentMenu.autoenablesItems = false; recentMenu.delegate = self
        recentItem.submenu = recentMenu; menu.addItem(recentItem)
        item("Tüm görüşmeler…", #selector(showHistory)).image = NSImage(systemSymbolName: "clock.arrow.circlepath", accessibilityDescription: nil)
        menu.addItem(.separator())
        item("Ayarlar…", #selector(showSetup), key: ",").image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
        item("Kişiselleştirme ve hazır notlar…", #selector(showPersonalization)).image = NSImage(systemSymbolName: "person.crop.circle", accessibilityDescription: nil)
        let advancedItem = NSMenuItem(title: "Diğer seçenekler", action: nil, keyEquivalent: "")
        let advanced = NSMenu(); advanced.autoenablesItems = false
        liveItem = item("Görüşme sırasında canlı metni göster", #selector(toggleLive), advanced)
        liveItem.state = showLive ? .on : .off
        loginItem = item("Oturum açılışında başlat", #selector(toggleLogin), advanced)
        refreshLoginItem()
        _ = item("Ses ajanını yeniden başlat", #selector(restartFromMenu), advanced)
        _ = item("Tanı bilgilerini kaydet (5 sn sonra)", #selector(dumpDiag), advanced)
        _ = item("Kayıt dosyasını aç", #selector(openLogFile), advanced)
        advancedItem.submenu = advanced; menu.addItem(advancedItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Asistan’dan çık", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        classicMenu = menu
        statusItem.button?.target = self
        statusItem.button?.action = #selector(toggleQuickPanel(_:))
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    func updateStatus() {
        let accessibility = AXIsProcessTrusted()
        let microphone = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        let permissionState = "Erişilebilirlik=\(accessibility), Mikrofon=\(microphone)"
        if permissionState != lastPermissionState {
            logLine("Güncel izinler: \(permissionState)")
            lastPermissionState = permissionState
        }
        let text: String
        if agent == nil || !(agent?.isRunning ?? false) {
            let setup = setupStatus()
            if let failure = agentFailure { text = "Asistan hazırlanamadı: " + failure }
            else if !setup.py { text = "Yerel konuşma ortamının kurulumu gerekiyor" }
            else if !setup.key { text = "Seçili modellerin API ayarları eksik" }
            else if !setup.audio { text = "Asistan ses aygıtları eksik" }
            else { text = "Asistan çalışmıyor — yeniden başlatılabilir" }
        }
        else if closingCard != nil { text = "Telefon bağlantısı kontrol ediliyor…" }
        else if humanCallActive { text = "Görüşmeyi siz devraldınız" }
        else if inSession { text = "Asistan görüşmede" + (sessionCaller.isEmpty || sessionCaller == "Bilinmiyor" ? "" : " · " + sessionCaller) }
        else if busy { text = "Arama bağlantısı doğrulanıyor…" }
        else if paused { text = "Duraklatıldı — arama karşılanmıyor" }
        else if !accessibility { text = "Erişilebilirlik izni kullanılamıyor" }
        else if !microphone { text = "Mikrofon izni bekleniyor" }
        else if let failure = callFailure, Date() < failure.expires { text = failure.text }
        else if !loopbackAudioReady() { text = "Asistan ses aygıtları hazır değil" }
        else if !agentReady { text = "Asistan hazırlanıyor…" }
        else if FocusPolicy.shouldAnswer(manualAuto: autoMode, focusAuto: focusAuto, focused: focusMonitor.active, paused: paused) {
            text = autoMode ? "Asistan hazır · otomatik cevaplama açık" : "Asistan hazır · Odak için otomatik cevaplama açık"
        }
        else { text = "Asistan hazır" }
        statusLine.title = text
        statusItem.button?.toolTip = text
        let symbol = inSession || humanCallActive || busy ? "phone.circle.fill"
            : (paused ? "pause.circle" : (agent?.isRunning != true || agentFailure != nil || !accessibility || !microphone ? "exclamationmark.circle" : "phone.circle"))
        if symbol != statusSymbol, let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Asistan") {
            image.isTemplate = true; statusItem.button?.image = image; statusSymbol = symbol
        }
        var callTitle = ""
        lastNoteItem.isEnabled = lastNotePath != nil
        let active = busy && sessionID != nil && stoppingDeadline == nil
        endItem.isEnabled = active; endButton.isEnabled = active
        takeItem.isEnabled = active && inSession; takeButton.isEnabled = active && inSession
        if let started = sessionStarted {
            if !busy && sessionFinished == nil { sessionFinished = Date() }
            let seconds = max(0, Int((sessionFinished ?? Date()).timeIntervalSince(started)))
            let source = liveSource == .whatsapp ? "WhatsApp" : "Telefon / FaceTime"
            let clock = String(format: "%02d:%02d", seconds / 60, seconds % 60)
            updateLiveHeader(clock: clock, detail: source + " · " + (busy ? (humanCallActive ? "Siz görüşmedesiniz" : "Asistan görüşmede") : (closingCard == nil ? "Ses oturumu bitti" : "Hat kontrol ediliyor")))
            if inSession || humanCallActive { callTitle = " " + clock }
        } else { updateLiveHeader(clock: "", detail: text) }
        statusItem.button?.title = callTitle
        refreshQuickPanel()
        if panel.isVisible {
            answerButton.isEnabled = agentReady && !busy && !paused && accessibility && microphone && loopbackAudioReady()
            panelTitle.stringValue = !accessibility ? "Erişilebilirlik izni gerekli" : (!microphone ? "Mikrofon izni gerekli" : (!agentReady ? "Asistan hazırlanıyor…" : "Gelen arama" + (ringerName.isEmpty ? "" : " · " + ringerName)))
        }
        publishMobileState()
    }

    func refreshMobileMenu() {
        guard mobileItem != nil else { return }
        refreshQuickPanel()
        mobileItem.state = mobile.enabled ? .on : .off
        mobileItem.title = "iPhone ve Odak…" + (mobile.clientCount > 0 ? " (\(mobile.clientCount) cihaz)" : "")
    }
    @objc func showMobileSettings() { openSettings("mobile") }
    func setFocusAuto(_ enabled: Bool) {
        focusAuto = enabled; UserDefaults.standard.set(enabled, forKey: "betaFocusAuto")
        refreshAnswerMenu()
        focusMonitor.refresh(enabled: enabled, force: true); updateStatus()
    }
    var answerMode: AnswerMode { AnswerMode.current(paused: paused, auto: autoMode, focus: focusAuto) }
    func refreshAnswerMenu() {
        let mode = answerMode
        for (key, entry) in answerItems { entry.state = key == mode ? .on : .off }
    }
    /// The pause shortcut toggles: choosing "Kapalı" again resumes the previous choice.
    @objc func chooseAnswerMode(_ sender: NSMenuItem) {
        guard let mode = (sender.representedObject as? String).flatMap(AnswerMode.init(rawValue:)) else { return }
        chooseAnswerModeValue(mode)
    }
    func chooseAnswerModeValue(_ mode: AnswerMode) {
        if mode == .off { setPaused(!paused); return }
        let flags = mode.flags(auto: autoMode, focus: focusAuto)
        autoMode = flags.auto; UserDefaults.standard.set(autoMode, forKey: "autoMode")
        setFocusAuto(flags.focus)
        if paused { setPaused(false) }
        refreshAnswerMenu()
        if mode == .focus && focusMonitor.active == nil { showMobileSettings() }
    }
    func publishMobileState() {
        let r = scanNotifications()
        let ringing = closingCard == nil && r.button != nil && !busy && !answered && !dismissed && !paused && agentReady && setupStatus().perms && loopbackAudioReady() && callControl(for: .apple) == nil && callControl(for: .whatsapp) == nil
        let info = ringing ? extractCaller(from: r.texts, source: r.source) : CallerInfo()
        let ringer = !info.name.isEmpty ? info.name : (!info.number.isEmpty ? info.number : "Bilinmeyen arayan")
        ringerName = ringing && ringer != "Bilinmeyen arayan" ? ringer : ""
        let identity = ringing ? r.source.rawValue + "|" + ringer : ""
        if !ringing {
            if offerToken != nil { withdrawIncomingNotification() }
            offerToken = nil; offerIdentity = ""
        }
        else if offerToken == nil || offerIdentity != identity {
            offerToken = UUID().uuidString; offerIdentity = identity
            postIncomingNotification(ringer: ringer, source: r.source)
        }
        let closing = closingCard != nil || stoppingDeadline != nil
        let stage = closing ? "closing" : humanCallActive ? "human" : inSession ? "active"
            : busy ? "verifying" : ringing ? "ringing" : "idle"
        mobile.setState(inSession: inSession && stoppingDeadline == nil, caller: sessionCaller,
                        startedAt: (inSession || humanCallActive) ? sessionStarted : nil, status: statusLine.title, ringing: ringing, ringer: ringing ? ringer : "",
                        context: (busy || inSession || humanCallActive) ? sessionID : offerToken, paused: paused, stopping: closing,
                        source: (inSession || humanCallActive ? liveSource : (ringing ? r.source : nil)).map { $0 == .whatsapp ? "whatsapp" : "phone" } ?? "",
                        humanCall: humanCallActive, stage: stage)
    }
    /// Metin dosyalarını Xcode yerine TextEdit ile açar
    func openInTextEdit(_ url: URL) {
        if let te = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.TextEdit") {
            NSWorkspace.shared.open([url], withApplicationAt: te, configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
        } else {
            NSWorkspace.shared.open(url)
        }
    }
    @objc func openLastNote() { if let p = lastNotePath { openInTextEdit(URL(fileURLWithPath: p)) } }
    func menuNeedsUpdate(_ menu: NSMenu) {
        guard menu === recentMenu else { return }
        menu.removeAllItems()
        let notes = RecentNotes.list(in: projectDir.appendingPathComponent("notlar"))
        if notes.isEmpty {
            let empty = NSMenuItem(title: "Henüz görüşme notu yok", action: nil, keyEquivalent: ""); empty.isEnabled = false
            menu.addItem(empty); return
        }
        for note in notes {
            let entry = NSMenuItem(title: note.title, action: #selector(openRecentNote(_:)), keyEquivalent: "")
            entry.target = self; entry.representedObject = note.url; menu.addItem(entry)
        }
        menu.addItem(.separator())
        let all = NSMenuItem(title: "Tüm görüşmeler…", action: #selector(showHistory), keyEquivalent: ""); all.target = self
        menu.addItem(all)
    }
    @objc func openRecentNote(_ sender: NSMenuItem) { if let url = sender.representedObject as? URL { openInTextEdit(url) } }
    @objc func openNotesFolder() { NSWorkspace.shared.open(projectDir.appendingPathComponent("notlar")) }
    @objc func openLogFile() { openInTextEdit(projectDir.appendingPathComponent("app.log")) }
    /// Core Audio yeniden başladığında (sürücü kurulumu) yakalama aygıtı ve ajanın aygıt listesi
    /// geçersiz kalır: ikisini de yeniden kur.
    func audioSystemRestarted(_ done: @escaping () -> Void) {
        ListenTap.shared.stop()
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            if !ListenTap.shared.start() { logLine("Asistan Dinleme açılamadı: \(ListenTap.shared.failure ?? "?")") }
            if self?.setupStatus().audio == true { self?.restartAgent() }
            self?.updateStatus(); done()
        }
    }
    @objc func restartAgent() {
        agentGeneration = UUID()
        sendCommand(["command": "shutdown"])
        let previous = agent
        previous?.terminate()
        agent = nil
        agentInput = nil
        agentReady = false
        localModelsReady = false
        inSession = false
        busy = false
        sessionID = nil; sessionSource = nil; humanCallActive = false
        releaseCallRoute()
        connectionDeadline = nil
        stoppingDeadline = nil
        sessionWatchdog = nil
        DispatchQueue.global().async { [weak self] in
            if let previous = previous {
                let deadline = Date().addingTimeInterval(3)
                while previous.isRunning && Date() < deadline { usleep(100_000) }
                if previous.isRunning { kill(previous.processIdentifier, SIGKILL) }
                previous.waitUntilExit()
            }
            DispatchQueue.main.async { self?.startAgent() }
        }
    }



    /// Görüşmeyi devral: asistan susar; fiziksel mikrofon sabit ses hattına aktarılır.
    var tookOver = false
    var callGoneTicks = 0

    /// Oturumu sonlandır ve yalnızca bu oturumun aramasını kapat.
    @objc func endSession() {
        guard busy, stoppingDeadline == nil, let sid = sessionID else { appendLiveNote("Etkin asistan görüşmesi yok."); return }
        sendCommand(["command": humanCallActive ? "stop_bridge" : "end", "session_id": sid])
        stoppingDeadline = Date().addingTimeInterval(2)
        hangUpLine(sid)
    }

    func hangUpLine(_ sid: String) {
        guard closingCard == nil, sid == sessionID else { return }
        guard answeredCard && sessionSource == .apple && wasCallActive else {
            if let button = sessionSource.flatMap({ callControl(for: $0) }),
               AXUIElementPerformAction(button, kAXPressAction as CFString) == .success {
                logLine("Arama uygulamasına kapatma komutu iletildi")
            } else { reportOpenLine() }
            return
        }
        guard let original = readCallActivity()?.pill else { reportOpenLine(); return }
        closingCard = sid
        logLine("Telefon hattını kapatma istendi")
        let deadline = ProcessInfo.processInfo.systemUptime + 5
        var policy = CardHangup()
        func finish(_ closed: Bool) {
            guard closingCard == sid else { return }
            closingCard = nil
            if sessionID == nil { releaseCallRoute() }
            if closed {
                logLine("Hat kapandı: çağrı kartı kayboldu ve sanal mikrofon serbest")
                appendLiveNote("Telefon bağlantısı kapandı.")
            } else { reportOpenLine() }
            updateStatus()
        }
        func poll() {
            guard closingCard == sid else { return }
            guard sessionID == nil || sessionID == sid,
                  ProcessInfo.processInfo.systemUptime < deadline else { finish(false); return }
            if let activity = readCallActivity() {
                let results = activity.cards.map(scanCallPill)
                let buttons = results.filter { $0.activeAudioCard }.compactMap { $0.endButton }
                let recording = activity.visible ? nil : CallAudioRoute.microphoneUsers().map { !$0.isEmpty }
                let step = policy.next(sameCall: activity.pill.map { CFEqual(original, $0) } ?? false,
                                       ringing: results.contains { $0.ringingControls } || scanNotifications().button != nil,
                                       endAvailable: buttons.count == 1, visible: activity.visible, recording: recording)
                switch step {
                case .closed: finish(true); return
                case .unsafe: finish(false); return
                case .expand:
                    let error = AXUIElementPerformAction(original, kAXPressAction as CFString)
                    logLine("Çağrı kartını açma sonucu=\(error.rawValue)")
                case .pressEnd:
                    let error = AXUIElementPerformAction(buttons[0], kAXPressAction as CFString)
                    logLine("Telefon Bitir düğmesi sonucu=\(error.rawValue)")
                case .wait: break
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { poll() }
        }
        poll()
    }

    func reportOpenLine() {
        let warning = "Hat açık olabilir. Telefon veya FaceTime’dan kontrol edin."
        logLine("Hat kapanışı doğrulanamadı")
        callFailure = (warning, Date().addingTimeInterval(60))
        appendLiveNote(warning)
        notify("Arama kapanışı doğrulanamadı", warning)
    }

    /// Kaynağa ait görüşme kontrolü kaybolduğunda ses oturumunu durdur.
    func detectCallEnded(incoming: Bool) {
        guard (inSession || humanCallActive), let sid = sessionID else { callGoneTicks = 0; return }
        if sessionSource.flatMap({ callControl(for: $0) }) != nil { wasCallActive = true; callGoneTicks = 0; return }
        // macOS hides the End button when the live activity collapses.
        // Its icon can sustain an already confirmed session, never start one.
        if CallUI.retainCall(confirmed: wasCallActive, answeredCard: answeredCard && sessionSource == .apple,
                             pillVisible: CallObserver.shared.hasCallActivity(), incoming: incoming) {
            callGoneTicks = 0
            return
        }
        guard wasCallActive, !incoming else { return }
        callGoneTicks += 1
        if callGoneTicks == 10 {
            sendCommand(["command": humanCallActive ? "stop_bridge" : "disconnected", "session_id": sid])
            stoppingDeadline = Date().addingTimeInterval(2)
        }
    }
    @objc func takeOver() {
        guard inSession, let sid = sessionID else { appendLiveNote("Etkin asistan görüşmesi yok."); return }
        tookOver = true
        sendCommand(["command": "takeover", "session_id": sid])
        stoppingDeadline = Date().addingTimeInterval(4)
        appendLiveNote("— Görüşmeyi devralıyorsunuz; mikrofonunuz aynı hatta bağlanıyor —")
    }

    func refreshLoginItem() {
        if #available(macOS 13.0, *) {
            loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        } else {
            loginItem.isEnabled = false
        }
    }

    @objc func toggleLogin() {
        guard #available(macOS 13.0, *) else { return }
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            logLine("Oturum açılışı ayarı değişmedi: \(error)")
            notify("Oturum açılışı ayarlanamadı", "\(error.localizedDescription)")
        }
        if SMAppService.mainApp.status == .requiresApproval {
            notify("Onay gerekiyor", "Sistem Ayarları > Genel > Oturum Açma Öğeleri'nden Asistan’a izin ver.")
        }
        refreshLoginItem()
    }

    var soundPrefs: SoundPrefsController?
    func humanMicrophoneName() -> String {
        let uid = UserDefaults.standard.string(forKey: "humanMicrophoneUID") ?? ""
        if !uid.isEmpty {
            // An unplugged choice must not silently record a different microphone.
            guard let device = deviceID(forUID: uid), hasStreams(device, input: true),
                  transportType(device) != kAudioDeviceTransportTypeVirtual, !isAssistantDevice(device) else { return "" }
            return deviceName(device)
        }
        return builtinDevice(input: true).map(deviceName) ?? ""
    }
    @objc func showSoundPrefs() { openSettings("sound") }

    @objc func dumpDiag() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self = self else { return }
            let u = self.projectDir.appendingPathComponent("tani.txt")
            logLine("Tanı: ses kullanan süreçler: \(audioProcessReport())")
            dumpTree(bundleIDs: ["com.apple.notificationcenterui"] + CallSource.apple.bundleIDs + CallSource.whatsapp.bundleIDs, to: u)
            var menus = "\n== Arama uygulamalarının menüleri\n"
            for target in CallAudioRoute.apps {
                let outline = CallAudioRoute.describeMenus(bundleID: target.bundleID)
                if !outline.isEmpty { menus += "\n-- \(target.name) (\(target.bundleID))\n" + outline }
            }
            menus += "\nAsistan Sanal Mikrofon’u kullanan: " + (CallAudioRoute.microphoneUsers().map { $0.isEmpty ? "kimse" : $0.joined(separator: ", ") } ?? "macOS bildirmedi") + "\n"
            if let handle = try? FileHandle(forWritingTo: u) { handle.seekToEndOfFile(); handle.write(Data(menus.utf8)); try? handle.close() }
            logLine("Tanı yazıldı: \(u.path)")
        }
    }

    @objc func toggleLive() {
        showLive.toggle()
        UserDefaults.standard.set(showLive, forKey: "showLive")
        liveItem.state = showLive ? .on : .off
    }
    @objc func openLiveWindow() { liveWindow.orderFrontRegardless() }

    /// Ajan çıktısındaki satırı ("[13:58:08] ARAYAN: ...") canlı pencereye yansıtır


    // MARK: Arama izleme

    func tick() {
        focusMonitor.refresh(enabled: focusAuto)
        if let deadline = stoppingDeadline, Date() >= deadline {
            stoppingDeadline = nil
            appendLiveNote("Ses ajanı zamanında durmadı; güvenli yeniden başlatma yapılıyor.")
            restartAgent()
            return
        }
        if let deadline = sessionWatchdog, Date() >= deadline {
            endSession(); sessionWatchdog = nil
        }
        if paused && !busy { hidePanel(); updateStatus(); return }
        if (inSession || humanCallActive), !loopbackAudioReady(), let sid = sessionID {
            sendCommand(["command": humanCallActive ? "stop_bridge" : "route_lost", "session_id": sid])
            if stoppingDeadline == nil { stoppingDeadline = Date().addingTimeInterval(2) }
        }
        let r = scanNotifications()
        let incoming = r.button != nil
        missing = incoming ? 0 : missing + 1
        if let deadline = connectionDeadline {
            let controlVisible = sessionSource.flatMap({ callControl(for: $0) }) != nil
            var audioConfirmed = false
            if !controlVisible, answeredCard, sessionSource == .apple, !incoming, Date() < deadline {
                let activity = callActivity()
                audioConfirmed = CallUI.confirmedAppleAudio(pressedCard: answeredCard, inputBefore: appleInputBeforeAnswer,
                    pillVisible: activity.visible, ringing: activity.cards.contains { scanCallPill($0).ringingControls },
                    duplex: CallAudioRoute.conferenceAudio()?.duplex == true)
            }
            if controlVisible || audioConfirmed {
                if audioConfirmed { logLine("Küçülen çağrı kartı: Apple ses girişi ve çıkışı doğrulandı") }
                wasCallActive = true
                connectionDeadline = nil
                CallObserver.shared.urgent = false
                startConfirmedSession()
            } else if Date() >= deadline {
                connectionDeadline = nil
                abortPendingCall("Arama bağlantısı doğrulanamadı. arama uygulamasından devralabilirsiniz.")
            }
        }
        detectCallEnded(incoming: incoming)
        if incoming && !busy {
            bannerTexts = r.texts; bannerSource = r.source
            saveRingDiagnosticIfUnknown(r)
        }
        if closingCard == nil && incoming && !answered && !dismissed && !busy {
            showPanel()
            if FocusPolicy.shouldAnswer(manualAuto: autoMode, focusAuto: focusAuto, focused: focusMonitor.active, paused: paused), agentReady, setupStatus().perms, loopbackAudioReady(), callControl(for: .apple) == nil, callControl(for: .whatsapp) == nil { beginAnswer(manual: false) }
        }
        if !busy, let unknown = CallObserver.shared.unrecognized(), Date().timeIntervalSince(lastUnrecognizedWarning) > 120 {
            lastUnrecognizedWarning = Date()
            writeRingDiagnostic(unknown, heading: "Cevaplama düğmesi bulunamadı")
            callFailure = ("Gelen arama tanınamadı; aramayı elle cevaplayın", Date().addingTimeInterval(60))
            notify("Gelen arama tanınamadı", "\(unknown.source.rawValue) aramasında cevaplama düğmesi beklenen adla bulunamadı; uygulama güncellenmiş olabilir. Aramayı elle cevaplayın. Ayrıntılar son_arama_tani.txt dosyasında.")
        }
        if missing >= 2 { hidePanel() }
        if missing > 5 && !busy { answered = false; dismissed = false; bannerTexts = []; ringDiagnosticSaved = false }
        updateStatus()
    }

    /// When the ringing banner yields no caller, keep its raw accessibility labels once per ring so
    /// the extraction rules can be fixed from real data. Local file only; overwritten each time.
    func saveRingDiagnosticIfUnknown(_ result: ScanResult) {
        guard !ringDiagnosticSaved else { return }
        let info = extractCaller(from: result.texts, source: result.source)
        guard info.name.isEmpty && info.number.isEmpty else { return }
        ringDiagnosticSaved = true
        writeRingDiagnostic(result, heading: "Arayan bulunamadı")
    }
    /// The banner's raw accessibility labels, kept so matching rules can be fixed from real data.
    func writeRingDiagnostic(_ result: ScanResult, heading: String) {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        var out = "\(heading) — \(Date())\nSürüm: \(version) · Derleme \(build)\nKaynak: \(result.source.rawValue)\n\n"
        for label in result.texts { out += "\(label.role) \(label.attribute): \(label.value.replacingOccurrences(of: "\n", with: "⏎"))\n" }
        let url = projectDir.appendingPathComponent("son_arama_tani.txt")
        try? out.write(to: url, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        logLine("\(heading); bildirim yapısı kaydedildi: \(url.lastPathComponent)")
    }

    /// Bildirimdeki "cevapla" düğmesine basar
    func pressAnswer(_ result: ScanResult) -> Bool {
        guard let button = result.button else { return false }
        if let pill = result.callPill {
            guard callActivity().cards.contains(where: { CFEqual($0, pill) }), let current = scanCallPill(pill).button, CFEqual(button, current) else { return false }
            logLine("Telefon / FaceTime sesli arama kartı doğrulandı")
        }
        let error = AXUIElementPerformAction(button, result.action as CFString)
        logLine("Cevaplama eylemi: \(result.action), sonuç=\(error.rawValue)")
        return error == .success
    }

    @objc func answerWithAssistant() { beginAnswer(manual: true) }

    func beginAnswer(manual: Bool, expectedOffer: String? = nil) {
        logLine("Cevaplama istendi. elle=\(manual), ajan=\(agentReady), meşgul=\(busy), duraklatıldı=\(paused)")
        if busy || closingCard != nil { return }
        manualAnswer = manual
        guard agentReady, !paused, setupStatus().perms else {
            reportCallFailure(!agentReady ? "Ses modelleri henüz hazır değil." : (paused ? "Arama karşılama duraklatılmış." : "Asistan gerekli izinleri kullanamıyor.")); return
        }
        let incoming = scanNotifications()
        if let expectedOffer {
            let info = extractCaller(from: incoming.texts, source: incoming.source)
            let name = !info.name.isEmpty ? info.name : (!info.number.isEmpty ? info.number : "Bilinmeyen arayan")
            guard expectedOffer == offerToken, incoming.source.rawValue + "|" + name == offerIdentity else { return }
        }
        guard incoming.button != nil else { reportCallFailure("Gelen aramanın cevaplama düğmesine şu anda ulaşılamıyor."); return }
        guard loopbackAudioReady() else { reportCallFailure("Asistan ses aygıtları hazır değil. Ses ayarlarından sürücüyü kurun; Loopback’te aynı adlı Asistan Dinleme aygıtı varsa kapatın."); return }
        guard callControl(for: .apple) == nil, callControl(for: .whatsapp) == nil else {
            reportCallFailure("Başka bir görüşme açık. Aynı anda bir görüşme karşılanabilir."); return
        }
        callFailure = nil
        answeredCard = incoming.callPill != nil
        cardApplication = incoming.cardApplication
        sessionSource = incoming.source
        sessionID = UUID().uuidString.lowercased()
        performancePane?.stopSample()
        busy = true; answered = true; tookOver = false; wasCallActive = false; callGoneTicks = 0
        bannerTexts = incoming.texts
        sessionCaller = ""
        hidePanel(); updateStatus()
        let sid = sessionID
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self, self.busy, self.sessionID == sid else { return }
            self.appleInputBeforeAnswer = self.answeredCard ? CallAudioRoute.conferenceAudio()?.input : nil
            if self.pressAnswer(incoming) {
                // The menu-bar card is hosted by macOS, even if the call app
                // that applies its saved audio settings is not running.
                if let id = incoming.cardApplication, CallSource.apple.bundleIDs.contains(id),
                   NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty,
                   let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) {
                    let config = NSWorkspace.OpenConfiguration()
                    config.activates = false
                    NSWorkspace.shared.openApplication(at: url, configuration: config) { app, _ in
                        logLine(app == nil ? "Arama uygulaması başlatılamadı" : "Arama uygulaması arka planda açıldı: " + id)
                    }
                }
                self.connectionDeadline = Date().addingTimeInterval(8); logLine("Aramanın bağlanması bekleniyor")
                CallObserver.shared.urgent = true
                self.sendCommand(["command": "prewarm"])  // GPT-Live session opens while the call connects
            }
            else { self.abortPendingCall("Arama artık çalmıyor veya cevaplama düğmesine ulaşılamadı.") }
        }
    }

    // MARK: Python ajanı

    func startAgent() {
        guard agent == nil || !(agent?.isRunning ?? false) else { return }
        let py = projectDir.appendingPathComponent(".venv/bin/python")
        guard FileManager.default.isExecutableFile(atPath: py.path) else { updateStatus(); return }
        agentFailure = nil; localModelsReady = false; preparationText = "Ses ajanı başlatılıyor"
        let generation = UUID(); agentGeneration = generation; lineDecoder.reset(); diagnosticDecoder.reset()
        let p = Process(); p.executableURL = py
        p.arguments = ["-B", "-u", resDir.appendingPathComponent("agent.py").path]
        p.currentDirectoryURL = projectDir
        var env = modelEnvironment()
        env["ASISTAN_HOME"] = projectDir.path; env["PYTHONUNBUFFERED"] = "1"
        env["BETA_AUDIO_INPUT"] = BetaAudio.listenName
        env["BETA_AUDIO_OUTPUT"] = BetaAudio.playbackName
        env["BETA_HUMAN_MIC"] = builtinDevice(input: true).map(deviceName) ?? ""
        if let helper = Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("asistan-speech") { env["ASISTAN_SPEECH_HELPER"] = helper.path }
        p.environment = env
        let input = Pipe(); p.standardInput = input; agentInput = input.fileHandleForWriting
        let pipe = Pipe(); p.standardOutput = pipe
        let diagnostics = Pipe(); p.standardError = diagnostics
        diagnostics.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let bytes = handle.availableData
            if bytes.isEmpty { handle.readabilityHandler = nil; return }
            DispatchQueue.main.async {
                guard let self = self, self.agentGeneration == generation else { return }
                for line in self.diagnosticDecoder.append(bytes) { logLine("agent: " + line) }
            }
        }
        pipe.fileHandleForReading.readabilityHandler = { [weak self] h in
            let data = h.availableData
            if data.isEmpty { h.readabilityHandler = nil; return }
            DispatchQueue.main.async {
                guard let self = self, self.agentGeneration == generation else { return }
                self.consume(data)
            }
        }
        p.terminationHandler = { [weak self] process in
            DispatchQueue.main.async {
                guard let self = self, self.agentGeneration == generation else { return }
                logLine("Ses ajanı çıktı: kod=\(process.terminationStatus), neden=\(process.terminationReason == .uncaughtSignal ? "sinyal" : "normal çıkış")")
                if self.agentFailure == nil { self.agentFailure = "Ses ajanı kapandı (kod \(process.terminationStatus))." }
                self.agent = nil; self.agentInput = nil; self.agentReady = false; self.localModelsReady = false
                self.inSession = false; self.busy = false; self.sessionID = nil; self.sessionSource = nil; self.humanCallActive = false
                self.connectionDeadline = nil; self.stoppingDeadline = nil; self.sessionWatchdog = nil
                self.releaseCallRoute()
                self.updateStatus()
                self.notify("Asistan ses ajanı durdu", "Kurulum veya izinleri kontrol edip yeniden başlatabilirsiniz.")
            }
        }
        do { try p.run(); agent = p; agentReady = false; ListenTap.shared.exclude(agent: p.processIdentifier) }
        catch {
            agentFailure = error.localizedDescription
            logLine("Ses ajanı başlatılamadı: " + error.localizedDescription)
            notify("Asistan başlatılamadı", error.localizedDescription)
        }
        updateStatus()
    }

    func consume(_ bytes: Data) {
        for line in lineDecoder.append(bytes) { handleLine(line) }
    }

    func handleLine(_ line: String) {
        guard let event = AgentLineDecoder.event(line), let kind = event["event"] as? String else {
            logLine("agent: " + line); return
        }
        let sid = event["session_id"] as? String
        let text = event["text"] as? String ?? ""
        if kind == "loading" { preparationText = text; logLine("Hazırlık: " + text); return }
        if kind == "ready" { localModelsReady = true; if !busy { agentReady = true }; logLine("Ses motoru hazır"); updateStatus(); return }
        if kind == "fatal" {
            agentFailure = text; logLine("Ses ajanı hazırlık hatası: " + text)
            appendLiveNote("Asistan hazırlanamadı: " + text)
            notify("Asistan hazırlanamadı", text); agentReady = false; localModelsReady = false; updateStatus(); return
        }
        if kind == "summary_saved" || kind == "summary_failed" {
            logLine(kind == "summary_saved" ? "Görüşme özeti kaydedildi" : "Görüşme özeti hazırlanamadı")
            if let path = event["path"] as? String, validNotePath(path) {
                if !busy && (lastNotePath == nil || lastNotePath == path) { lastNotePath = path }
                notify(kind == "summary_saved" ? "Arama özeti hazır" : "Döküm kaydedildi; özet hazırlanamadı", (path as NSString).lastPathComponent)
                publishHistory(fresh: kind == "summary_saved", id: (path as NSString).lastPathComponent)
            }
            updateStatus(); return
        }
        guard sid == sessionID, sid != nil else { return }
        switch kind {
        case "bridge_ended":
            humanCallActive = false; busy = false; inSession = false; agentReady = true
            sessionID = nil; sessionSource = nil; stoppingDeadline = nil; sessionWatchdog = nil
            releaseCallRoute()
            appendLiveNote("— Devralınan görüşmenin ses hattı kapandı —")
        case "session_started":
            logLine("Asistan görüşmesi başladı; kaynak=\(sessionSource?.rawValue ?? "Bilinmiyor"), ses=\(event["voice_mode"] as? String ?? "local")")
            inSession = true; agentReady = false
            stoppingDeadline = nil; sessionWatchdog = Date().addingTimeInterval(310)
            sessionStarted = Date(); sessionFinished = nil; liveSource = sessionSource
            noteField.stringValue = ""
            liveRows = []; liveExtras = []; liveCallerHeading = ""
            mobile.reset(); sessionCaller = "Bilinmiyor"
            liveText.string = ""; liveFollow = true; if showLive { liveWindow.orderFrontRegardless() }
            if let caller = event["caller"] as? [String: Any] {
                let parts = [caller["name"] as? String ?? "", caller["number"] as? String ?? ""].filter { !$0.isEmpty }
                sessionCaller = parts.isEmpty ? "Bilinmiyor" : parts.joined(separator: " ")
                liveCallerHeading = "Arayan: " + sessionCaller
                appendLiveNote(liveCallerHeading)
            }
        case "live_status": logLine("Canlı ses: " + text)
        case "live_notice": logLine("Canlı ses: " + text); appendLiveNote(text)
        case "live_transcript":
            if let rows = event["rows"] as? [[String: Any]] {
                liveRows = rows
                renderLiveTranscript()
            }
        case "live_usage":
            if let seconds = event["seconds"] as? Double {
                appendLiveNote(String(format: "GPT-Live: %.0f sn · ses oturumu yaklaşık $%.3f (arka plan/özet hariç)%@", seconds, seconds / 60 * 0.05, (event["finalized"] as? Bool == true) ? "" : " · son kullanım doğrulanamadı"))
            }
        case "transcript": appendLive(event["speaker"] as? String ?? "", text, color: (event["speaker"] as? String) == "Arayan" ? .systemBlue : .systemGreen)
        case "interrupted":
            appendLiveNote("Arayan araya girdi. Ses kuyruğu temizlendi.")
            logLine("Söz kesme algılandı")
        case "interruption_metrics":
            if event["idle"] as? Bool == true {
                logLine("Söz kesme sinyali sırasında ses kuyruğu boştu")
                break
            }
            let labels = [("cut_ms", "başlangıçtan kesmeye"), ("silent_ms", "kesmeden sessiz bloğa"),
                          ("total_ms", "başlangıçtan sessiz bloğa"), ("playback_end_ms", "yerel oynatma sonuna")]
            let values = labels.compactMap { key, label -> String? in
                guard let ms = event[key] as? Int else { return nil }
                return label + " " + String(ms) + " ms"
            }
            logLine("Söz kesme süresi (Mac) " + (values.isEmpty ? "ölçülemedi" : values.joined(separator: ", ")))
        case "note_status": appendLive("Not durumu", text + " — " + (event["status"] as? String ?? ""), color: .systemPurple)
        case "error": appendLiveNote(text); logLine("Görüşme hatası: \(text)")
        case "metrics":
            if let duration = event["first_audio_s"] as? Double { logLine(String(format: "İlk yanıt sesi: %.2f sn", duration)) }
        case "session_ended":
            let reason = event["reason"] as? String ?? "error"
            logLine("Asistan ses oturumu bitti: \(reason)")
            humanCallActive = reason == "takeover" && (event["bridge_active"] as? Bool == true)
            inSession = false; busy = humanCallActive; agentReady = !humanCallActive
            connectionDeadline = nil; sessionWatchdog = nil; stoppingDeadline = nil
            if let path = event["path"] as? String, validNotePath(path) {
                lastNotePath = path
                publishHistory(fresh: false)
            }
                if reason == "route_lost" { notify("Ses hattı değişti", "Asistan konuşmayı durdurdu; aramayı arama uygulamasından devralabilirsiniz.") }
            if reason == "takeover" || tookOver { tookOver = false }
            else if ["completed", "silence", "time_limit"].contains(reason) {
                if let id = sessionID { hangUpLine(id) }
            }
            let saved = event["saved"] as? Bool ?? false
            if reason == "takeover" {
                appendLiveNote(humanCallActive ? "— Görüşmeyi devraldınız; mikrofonunuz aynı hatta aktarılıyor —" : "— Devralma mikrofonu açılamadı; arama uygulamasından devralabilirsiniz —")
                if !humanCallActive { notify("Devralma sesi başlamadı", "Arama uygulamasından mikrofonunuzu seçebilirsiniz.") }
            } else { appendLiveNote(saved ? "— Asistan oturumu bitti; döküm kaydedildi —" : "— Asistan durdu; döküm kaydedilemedi —") }
            if !humanCallActive { sessionID = nil; sessionSource = nil; releaseCallRoute() }
        default: break
        }
        updateStatus()
    }


    @discardableResult func sendCommand(_ command: [String: Any]) -> Bool {
        guard let handle = agentInput, let data = try? JSONSerialization.data(withJSONObject: command) else { return false }
        do { try handle.write(contentsOf: data + Data([10])); return true }
        catch { logLine("Ajan komutu iletilemedi"); return false }
    }
    func publishHistory(fresh: Bool, id: String? = nil) {
        if historyWindow?.window.isVisible == true { historyWindow?.reload() }
        mobile.setHistory(RecentNotes.historyItems(in: projectDir.appendingPathComponent("notlar")), fresh: fresh, id: id)
    }
    func quickNotesChanged() {
        mobile.setQuickNotes(QuickNotes.load()); rebuildQuickNotes()
    }
    func validNotePath(_ path: String) -> Bool {
        RecentNotes.isNote(path: path, in: projectDir.appendingPathComponent("notlar"))
    }
    func startConfirmedSession() {
        guard busy, let sid = sessionID else { return }
        logLine("Arama bağlantısı doğrulandı; ses ajanı başlatılıyor")
        let source = sessionSource ?? bannerSource
        let incomingCaller = extractCaller(from: bannerTexts, source: source)
        let identity = callerAfterConnection(incoming: incomingCaller, connected: CallObserver.shared.connectedCaller(source))
        let caller = enrichFromContacts(identity)
        let known = !caller.name.isEmpty || !caller.number.isEmpty
        logLine("Arayan bilgisi: " + (known ? (incomingCaller.name.isEmpty && incomingCaller.number.isEmpty ? "bağlanan çağrı kartından alındı" : "gelen çağrıdan alındı") : "okunamadı"))
        // The new live-activity UI may have neither Phone nor FaceTime running.
        // Route before the first greeting rather than waiting for three failed menu checks.
        if source == .apple, answeredCard, routeFallback,
           CallAudioRoute.conferenceAudio()?.duplex == true,
           CallAudioRoute.microphoneUsers()?.contains("com.apple.avconferenced") == false {
            let switched = CallAudioRoute.useMicrophoneAsDefaultInput()
            logLine("Apple çağrısı için geçici sanal mikrofon seçimi: \(switched)")
        }
        secureCallRoute(sid: sid, source: source)
        beginWhenRouted(sid: sid, caller: caller, attempts: answeredCard ? 15 : 0)
    }

    func beginWhenRouted(sid: String, caller: CallerInfo, attempts: Int) {
        guard sessionID == sid, busy, !inSession, stoppingDeadline == nil else { return }
        if answeredCard, attempts > 0,
           CallAudioRoute.microphoneUsers()?.contains("com.apple.avconferenced") == false {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                self?.beginWhenRouted(sid: sid, caller: caller, attempts: attempts - 1)
            }
            return
        }
        if answeredCard && !CallObserver.shared.hasCallActivity() && callControl(for: .apple) == nil {
            abortPendingCall("Ses hazırlanırken arama sona erdi."); return
        }
        if !sendCommand(["command": "begin", "session_id": sid, "caller": ["name": caller.name, "number": caller.number, "in_contacts": caller.inContacts], "microphone": humanMicrophoneName()]) {
            abortPendingCall("Ses ajanına ulaşılamadı."); return
        }
        sessionWatchdog = Date().addingTimeInterval(310)
        // Starting the session must itself have an acknowledgement.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard let self = self, self.sessionID == sid, self.busy, !self.inSession else { return }
            self.restartAgent()
            self.notify("Asistan oturumu başlamadı", "Aramayı arama uygulamasından devralabilirsiniz.")
        }
    }
    /// After the call connects: make the call app use Asistan Sanal Mikrofon and confirm that it records from it.
    /// The menu choice is retried because a call app launched by the call needs a few seconds to build its menus.
    func secureCallRoute(sid: String, source: CallSource) {
        let preferredApp = cardApplication
        let apps = CallAudioRoute.apps.filter {
            source.bundleIDs.contains($0.bundleID) && (preferredApp == nil || preferredApp == $0.bundleID)
        }
        let fallback = routeFallback
        let preferred = getDefault(kAudioHardwarePropertyDefaultOutputDevice).map(deviceName)
        routeQueue.async { [weak self] in
            func current() -> Bool { DispatchQueue.main.sync { self?.sessionID == sid && self?.busy == true } }
            var switched = false
            for attempt in 1...6 {
                guard current() else { return }
                let reports = apps.map { CallAudioRoute.check(bundleID: $0.bundleID, name: $0.name, apply: true, preferredOutput: preferred) }
                usleep(1_000_000)
                let users = CallAudioRoute.microphoneUsers()
                let summary = reports.map { $0.summary }.joined(separator: "; ")
                let usage = users.map { $0.isEmpty ? "kimse" : $0.joined(separator: ", ") } ?? "macOS bildirmedi"
                DispatchQueue.main.async { logLine("Ses hattı denetimi \(attempt): \(summary) | Asistan Sanal Mikrofon’u kullanan: \(usage)") }
                if let users = users, !users.isEmpty && (source != .apple || users.contains("com.apple.avconferenced") || users.contains(where: source.bundleIDs.contains)) {
                    DispatchQueue.main.async { logLine("Ses hattı doğrulandı" + (switched ? " (sistem mikrofonu geçici olarak Asistan Sanal Mikrofon)" : "")) }
                    return
                }
                // A fresh read showing Asistan Sanal Mikrofon checked is enough when macOS cannot name the recorder.
                if users == nil && reports.contains(where: { $0.plan?.inputReady == true }) {
                    DispatchQueue.main.async { logLine("Ses hattı menüde doğru; macOS kullanımı ayrıca doğrulayamadı") }
                    return
                }
                if attempt == 3, fallback, !switched, current() {
                    switched = CallAudioRoute.useMicrophoneAsDefaultInput()
                    DispatchQueue.main.async { logLine("Sistem mikrofonu görüşme süresince Asistan Sanal Mikrofon yapıldı: \(switched)") }
                }
            }
            guard current() else { return }
            DispatchQueue.main.async {
                guard let self = self, self.sessionID == sid else { return }
                let text = "⚠️ Arayan asistanı duymuyor olabilir: arama uygulaması Asistan Sanal Mikrofon’u kullanmıyor. Uygulamanın Ses/Video/Arama menüsünden mikrofonu Asistan Sanal Mikrofon seçin ya da Devral’a basın."
                self.appendLiveNote(text)
                self.notify("Asistanın sesi arayana gitmiyor olabilir", "Arama uygulamasında mikrofonu Asistan Sanal Mikrofon seçin veya görüşmeyi devralın.")
                if self.showLive { self.liveWindow.orderFrontRegardless() }
            }
        }
    }
    func releaseCallRoute() {
        guard closingCard == nil else { return }
        routeQueue.async {
            if CallAudioRoute.restoreDefaultInput() {
                DispatchQueue.main.async { logLine("Sistem mikrofonu eski haline getirildi") }
            }
        }
    }

    func abortPendingCall(_ message: String) {
        releaseCallRoute()
        CallObserver.shared.urgent = false
        sendCommand(["command": "cancel_prewarm"])
        busy = false; inSession = false; sessionID = nil; sessionSource = nil; connectionDeadline = nil; sessionWatchdog = nil
        reportCallFailure(message)
    }

    func reportCallFailure(_ message: String) {
        logLine("Cevaplama durdu: \(message)")
        callFailure = ("Asistan aramayı karşılayamadı", Date().addingTimeInterval(30))
        appendLiveNote("Arama karşılanamadı: " + message)
        if manualAnswer {
            liveWindow.orderFrontRegardless()
            NSApp.activate(ignoringOtherApps: true)
        }
        notify("Asistan aramayı karşılayamadı", message)
        updateStatus()
    }

    func notify(_ title: String, _ body: String) {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }
}


// Beta's preferences (mobile pairing code, auto-answer choices) carry over before any are read.
AppMigration.migratePreferences(legacy: UserDefaults.standard.persistentDomain(forName: AppMigration.legacyBundleID), into: .standard)
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
