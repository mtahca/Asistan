import Foundation

enum CallSource: String {
    case apple = "FaceTime / Telefon"
    case whatsapp = "WhatsApp"
    var bundleIDs: [String] {
        self == .whatsapp ? ["net.whatsapp.WhatsApp", "desktop.WhatsApp"] : ["com.apple.FaceTime", "com.apple.mobilephone"]
    }
}

enum CallUI {
    static func normalized(_ text: String) -> String {
        let filtered = text.unicodeScalars.filter {
            ![0x200E, 0x200F, 0x202A, 0x202B, 0x202C, 0x202D, 0x202E, 0x2066, 0x2067, 0x2068, 0x2069].contains(Int($0.value))
        }
        return String(String.UnicodeScalarView(filtered)).lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static func answer(_ text: String) -> Bool {
        ["answer", "accept", "accept call", "answer call", "kabul", "kabul et", "yanıtla", "yanitla", "cevapla", "aramayı cevapla", "aramayı yanıtla", "accept_call", "answer_call", "callui_acceptbutton"].contains(normalized(text))
    }
    /// Accessibility identifiers do not change with the system language or button wording;
    /// a button matched this way wins over one matched only by its visible text.
    static func answerIdentifier(_ text: String) -> Bool {
        ["accept_call", "answer_call", "callui_acceptbutton"].contains(normalized(text))
    }
    static func endIdentifier(_ text: String) -> Bool {
        ["end_call", "hang_up", "callui_endbutton"].contains(normalized(text))
    }
    static func decline(_ text: String) -> Bool {
        ["decline", "reject", "decline call", "reddet", "aramayı reddet", "decline_call", "callui_declinebutton"].contains(normalized(text))
    }
    static func end(_ text: String) -> Bool {
        ["end", "end call", "hang up", "leave call", "aramayı bitir", "aramayı sonlandır", "görüşmeyi bitir", "bitir", "end_call", "hang_up"].contains(normalized(text))
    }
    static let menuAgent = "com.apple.MenuBarAgent"
    static let callPillID = "live-activity-pill-com.apple.InCallService"
    static func isCallPill(role: String, identifier: String) -> Bool {
        role == "AXMenuBarItem" && identifier == callPillID
    }
    // The macOS card can collapse before the first connected-state poll.
    // Neither the ringing sound nor a pre-existing audio session proves connection.
    static func confirmedAppleAudio(pressedCard: Bool, inputBefore: Bool?, pillVisible: Bool,
                                    ringing: Bool, duplex: Bool) -> Bool {
        pressedCard && inputBefore == false && pillVisible && !ringing && duplex
    }
    static func retainCall(confirmed: Bool, answeredCard: Bool, pillVisible: Bool, incoming: Bool) -> Bool {
        confirmed && answeredCard && pillVisible && !incoming
    }
    static func expandedCallCard(windowID: String, hasCallPill: Bool) -> Bool {
        hasCallPill && windowID == "live-activity-expanded"
    }
    static func audioPill(_ texts: [String], answerCount: Int, declineVisible: Bool) -> Bool {
        answerCount == 1 && declineVisible && audioCardLabels(texts)
    }
    static func cardApplication(_ texts: [String]) -> String? {
        guard audioCardLabels(texts) else { return nil }
        let labels = texts.map(normalized)
        if labels.contains(where: { $0.contains("facetime") && ($0.contains("audio") || $0.contains("sesli")) }) {
            return "com.apple.FaceTime"
        }
        return labels.contains(where: { $0.contains("iphone") }) ? "com.apple.mobilephone" : nil
    }
    static func audioCardLabels(_ texts: [String]) -> Bool {
        let labels = texts.map(normalized)
        guard !labels.contains(where: { label in
            ["video", "görüntülü", "missed", "cevapsız", "whatsapp"].contains(where: label.contains)
        }) else { return false }
        return labels.contains { label in
            if label.contains("facetime") { return label.contains("audio") || label.contains("sesli") }
            return label.contains("iphone")
        }
    }
    static func appleNotification(_ text: String) -> Bool {
        let t = normalized(text)
        return ["facetime_notification", "facetime notification", "phone_notification", "phone notification"].contains { t.contains($0) }
    }
    static func videoCall(_ texts: [String]) -> Bool {
        texts.map(normalized).contains { t in
            ["incoming video call", "facetime video", "görüntülü arama", "video call incoming", "whatsapp video call"].contains(where: t.contains)
        }
    }
    static func whatsappVoiceTitle(_ text: String) -> Bool {
        let t = normalized(text)
        return ["whatsapp audio call", "whatsapp voice call"].contains { title in
            t == title || t.hasSuffix(" - " + title)
        }
    }
    static func voiceIncoming(_ texts: [String]) -> Bool {
        let values = texts.map(normalized)
        if videoCall(texts) { return false }
        // Observed WhatsApp macOS UI: an audio header and a pair of call-specific
        // accept/decline IDs. It has no separate "incoming" label.
        if values.contains(where: answer) && values.contains(where: decline) &&
           values.contains(where: whatsappVoiceTitle) { return true }
        return values.contains { t in
            ["incoming call", "incoming voice call", "incoming audio call", "gelen arama", "gelen sesli arama"].contains { t.contains($0) }
                && !t.hasPrefix("start ") && !t.hasPrefix("başlat")
        }
    }
    static func connectedEndControl(_ buttonTexts: [String], rootHasAnswer: Bool, rootHasDecline: Bool) -> Bool {
        // WhatsApp's incoming decline button is also described as "hang up".
        // Treat it as an active call control only when the incoming pair is gone.
        !(rootHasAnswer && rootHasDecline) && buttonTexts.contains(where: end)
    }

}

/// Bind a hang-up request to the already connected call. Never press a second
/// time after success, even if the UI is slow to dismiss the activity.
struct CardHangup {
    enum Step: Equatable { case expand, pressEnd, wait, closed, unsafe }
    var expanded = false
    var pressed = false
    var missing = 0
    mutating func next(sameCall: Bool, ringing: Bool, endAvailable: Bool,
                       visible: Bool, recording: Bool?) -> Step {
        guard !ringing else { return .unsafe }
        if !visible {
            missing = recording == false ? missing + 1 : 0
            return missing >= 3 ? .closed : .wait
        }
        guard sameCall, missing == 0 else { return .unsafe }
        if pressed { return .wait }
        if endAvailable { pressed = true; return .pressEnd }
        if !expanded { expanded = true; return .expand }
        return .wait
    }
}

enum BetaAudio {
    static let listenName = "Asistan Dinleme"
    static let microphoneName = "Asistan Sanal Mikrofon"
    static let playbackName = "Asistan Sanal Çıkış"
}
