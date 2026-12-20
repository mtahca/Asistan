import Foundation

struct BetaModelChoice: Equatable {
    let provider: String
    let model: String
    var selection: String { provider + ":" + model }
    var providerTitle: String { BetaModelConfiguration.providerTitle(provider) }
    static func modelKey(_ provider: String) -> String {
        ["openai": "OPENAI_MODEL", "google": "GEMINI_MODEL"][provider] ?? "CLAUDE_MODEL"
    }
    static func defaultModel(_ provider: String) -> String {
        ["openai": "gpt-6-luna", "google": "gemini-3.5-flash-lite"][provider] ?? "claude-haiku-5-5"
    }
    var display: String { Self.options.first { $0.choice == self }?.title ?? model }
    static let options: [(title: String, choice: BetaModelChoice)] = [
        ("Gemini 3.5 Flash-Lite · hızlı", Self(provider: "google", model: "gemini-3.5-flash-lite")),
        ("Claude Haiku 5.5 · hızlı", Self(provider: "anthropic", model: "claude-haiku-5-5")),
        ("Gemini 4 Hydrogen · özet için", Self(provider: "google", model: "gemini-4-hydrogen")),
        ("Gemini 3.8 Flash", Self(provider: "google", model: "gemini-3.8-flash")),
        ("Claude Sonnet 5.5 · ayrıntılı", Self(provider: "anthropic", model: "claude-sonnet-5-5")),
        ("OpenAI GPT-6 Luna · ekonomik", Self(provider: "openai", model: "gpt-6-luna")),
        ("OpenAI GPT-6.2 Sol · ayrıntılı", Self(provider: "openai", model: "gpt-6.2-sol"))
    ]
    static func parse(_ selection: String) throws -> Self {
        let parts = selection.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { throw BetaModelConfiguration.invalid("Geçersiz model seçimi.") }
        return try checked(provider: parts[0], model: parts[1])
    }
    static func checked(provider: String, model: String) throws -> Self {
        let choice = Self(provider: provider, model: model)
        guard (provider == "anthropic" && model.hasPrefix("claude-")) ||
              (provider == "openai" && ["gpt-6-sol", "gpt-6.1-sol"].contains(model)) ||
              options.contains(where: { $0.choice == choice }) else {
            throw BetaModelConfiguration.invalid("Model ve sağlayıcı eşleşmiyor. Model seçimini kontrol edin.")
        }
        return choice
    }
}

struct BetaModelConfiguration {
    // Official GPT-Live built-in names, checked 2026-12-13. Keep Python catalog in sync.
    static let liveVoices: [String] = ["marin", "cedar", "alloy", "ash", "ballad", "beacon", "bossa", "brise", "calandria", "cinder", "compas", "coral", "delta", "destello", "echo", "flitz", "gleam", "halo", "harema", "hornero", "juni", "luciernaga", "meridian", "nira", "noeul", "nuri", "pearl", "quartz", "ripple", "sage", "shida", "shimmer", "sillage", "stone", "tempo", "verse", "vesper", "willow"]
    static func liveVoice(in values: [String: String]) throws -> String {
        let voice = values["GPT_LIVE_VOICE"].flatMap { $0.isEmpty ? nil : $0 } ?? "marin"
        guard liveVoices.contains(voice) else { throw invalid("GPT-Live sesi geçersiz. Ayarlardan desteklenen bir ses seçin.") }
        return voice
    }

    // Gemini Live prebuilt voices. Keep gemini_live.py in sync.
    static let geminiVoices: [String] = ["Kore", "Aoede", "Leda", "Zephyr", "Puck", "Charon", "Fenrir", "Orus", "Callirrhoe", "Autonoe", "Enceladus", "Iapetus", "Umbriel", "Algieba", "Despina", "Erinome", "Algenib", "Rasalgethi", "Laomedeia", "Achernar", "Alnilam", "Schedar", "Gacrux", "Pulcherrima", "Achird", "Zubenelgenubi", "Vindemiatrix", "Sadachbia", "Sadaltager", "Sulafat"]
    static func geminiVoice(in values: [String: String]) throws -> String {
        let voice = values["GEMINI_LIVE_VOICE"].flatMap { $0.isEmpty ? nil : $0 } ?? "Kore"
        guard geminiVoices.contains(voice) else { throw invalid("Gemini sesi geçersiz. Ayarlardan desteklenen bir ses seçin.") }
        return voice
    }
    static let defaultGeminiModel = "gemini-4-live"
    static let geminiModels: [(title: String, model: String)] = [
        ("Gemini 4 Live", defaultGeminiModel), ("Gemini Live 1", "gemini-live-1"), ("Gemini 3.8 Live", "gemini-3.8-live")
    ]
    static let turbo = "mlx-community/whisper-large-v3-turbo"
    static let transcriptionOptions = [
        ("Whisper Large v3 Turbo · Apple GPU", "mlx|" + turbo),
        ("Gemini Transcribe Live 1 · deneysel", "transcribe|"),
        ("Apple Dikte · Türkçe", "apple|"),
        ("Deepgram Nova-3 · Türkçe, bulut", "deepgram|")
    ]
    static func transcriptionID(in values: [String: String]) -> String {
        switch values["STT_BACKEND"] {
        case "apple", "deepgram", "transcribe": return (values["STT_BACKEND"] ?? "") + "|"
        default: return "mlx|" + turbo
        }
    }
    static func geminiModel(in values: [String: String]) throws -> String {
        var model = values["GEMINI_LIVE_MODEL"].flatMap { $0.isEmpty ? nil : $0 } ?? defaultGeminiModel
        if ["gemini-3.1-flash-live-preview", "gemini-2.5-flash-native-audio-preview-12-2025"].contains(model) { model = defaultGeminiModel }
        guard geminiModels.contains(where: { $0.model == model }) else { throw invalid("Gemini modeli geçersiz.") }
        return model
    }
    static func geminiModelTitle(in values: [String: String]) -> String {
        let model = (try? geminiModel(in: values)) ?? defaultGeminiModel
        return geminiModels.first { $0.model == model }?.title ?? model
    }
    static let voiceModes = ["local", "gpt-live", "gemini-live"]
    /// Fresh installs use an online voice: no local models are downloaded until the user asks for them.
    static let defaultVoiceMode = "gemini-live"
    static func voiceMode(in values: [String: String]) throws -> String {
        let mode = values["VOICE_MODE"].flatMap { $0.isEmpty ? nil : $0 } ?? defaultVoiceMode
        guard voiceModes.contains(mode) else { throw invalid("Ses modu geçersiz.") }
        return mode
    }
    /// Legacy CPU selections fall back to Turbo.
    static let speechBackends = ["mlx", "transcribe", "deepgram", "apple"]
    static func speechBackend(in values: [String: String]) throws -> String {
        let backend = values["STT_BACKEND"].flatMap { $0.isEmpty ? nil : $0 } ?? "mlx"
        if backend == "faster" { return "mlx" }
        guard speechBackends.contains(backend) else { throw invalid("Konuşma tanıma seçimi geçersiz.") }
        return backend
    }
    static func providerTitle(_ provider: String) -> String {
        ["openai": "OpenAI", "anthropic": "Anthropic", "deepgram": "Deepgram", "google": "Google Gemini"][provider] ?? provider
    }
    static func requiredProviders(in values: [String: String]) throws -> [String] {
        let selected = try choices(in: values.isEmpty ? ["LLM_PROVIDER":"google"] : values)
        var providers = Set([selected.conversation.provider, selected.summary.provider])
        switch try voiceMode(in: values) {
        case "gpt-live": _ = try liveVoice(in: values); providers.insert("openai")
        case "gemini-live": _ = try geminiVoice(in: values); _ = try geminiModel(in: values); providers.insert("google")
            if values["LIVE_FALLBACK"] == "gpt-live" { _ = try liveVoice(in: values); providers.insert("openai") }
        default:
            let backend = try speechBackend(in: values)
            if backend == "deepgram" { providers.insert("deepgram") }
            if backend == "transcribe" { providers.insert("google") }
        }
        return providers.sorted()
    }
    static let editableKeys: Set<String> = ["VOICE_MODE", "GPT_LIVE_VOICE", "GEMINI_LIVE_VOICE", "GEMINI_LIVE_MODEL", "OWNER_NAME", "LLM_PROVIDER", "CLAUDE_MODEL", "OPENAI_MODEL", "GEMINI_MODEL", "SUMMARY_PROVIDER", "SUMMARY_MODEL", "WHISPER_MODEL", "STT_BACKEND", "TTS_SPEED", "LIVE_NOISE_GATE", "LIVE_FALLBACK", "REVIEW_SUMMARY"]
    static let credentialKeys = ["anthropic": "ANTHROPIC_API_KEY", "openai": "OPENAI_API_KEY", "deepgram": "DEEPGRAM_API_KEY", "google": "GEMINI_API_KEY"]
    static func invalid(_ text: String) -> NSError {
        NSError(domain: "Asistan", code: 1, userInfo: [NSLocalizedDescriptionKey: text])
    }
    static func choices(in values: [String: String]) throws -> (conversation: BetaModelChoice, summary: BetaModelChoice) {
        let provider = values["LLM_PROVIDER"].flatMap { $0.isEmpty ? nil : $0 } ?? "anthropic"
        let modelKey = BetaModelChoice.modelKey(provider)
        let defaultModel = BetaModelChoice.defaultModel(provider)
        let conversation = try BetaModelChoice.checked(provider: provider, model: values[modelKey].flatMap { $0.isEmpty ? nil : $0 } ?? defaultModel)
        let summaryProvider = values["SUMMARY_PROVIDER"].flatMap { $0.isEmpty ? nil : $0 } ?? provider
        let summaryDefault = summaryProvider == provider ? conversation.model : BetaModelChoice.defaultModel(summaryProvider)
        let summary = try BetaModelChoice.checked(provider: summaryProvider, model: values["SUMMARY_MODEL"].flatMap { $0.isEmpty ? nil : $0 } ?? summaryDefault)
        return (conversation, summary)
    }
    static func missingCredentials(in values: [String: String]) throws -> [String] {
        return try requiredProviders(in: values).filter {
            (values[credentialKeys[$0]!]?.count ?? 0) <= 20
        }
    }
    static func updatingCredentials(_ text: String, with changes: [String: String]) throws -> String {
        guard changes.keys.allSatisfy({ credentialKeys.values.contains($0) }),
              changes.values.allSatisfy({ $0.count > 20 && $0.count <= 1024 &&
                  !$0.contains(where: { $0.isWhitespace || $0 == "\0" || $0 == "\"" || $0 == "'" }) }) else {
            throw invalid("Anahtar geçersiz görünüyor. Boşluk veya satır sonu olmadan yeniden girin.")
        }
        return replace(text, with: changes)
    }
    static func values(in text: String) -> [String: String] {
        var values: [String: String] = [:]
        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            guard let split = line.firstIndex(of: "=") else { continue }
            let key = String(line[..<split]).trimmingCharacters(in: .whitespaces)
            let value = String(line[line.index(after: split)...]).trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
            values[key] = value
        }
        return values
    }
    static func updating(_ text: String, with changes: [String: String]) throws -> String {
        guard changes.keys.allSatisfy({ editableKeys.contains($0) }),
              changes.values.allSatisfy({ !$0.contains("\n") && !$0.contains("\r") && !$0.contains("\0") }) else {
            throw NSError(domain: "Asistan", code: 1, userInfo: [NSLocalizedDescriptionKey: "Geçersiz model ayarı."])
        }
        if let value = changes["LIVE_FALLBACK"], !["off","gpt-live"].contains(value) { throw invalid("Yedek ses seçimi geçersiz.") }
        if let value = changes["REVIEW_SUMMARY"], !["off","on"].contains(value) { throw invalid("Özet kontrolü geçersiz.") }
        if let model = changes["GEMINI_MODEL"] { _ = try BetaModelChoice.checked(provider: "google", model: model) }
        if let voice = changes["GPT_LIVE_VOICE"] { _ = try liveVoice(in: ["GPT_LIVE_VOICE": voice]) }
        if let voice = changes["GEMINI_LIVE_VOICE"] { _ = try geminiVoice(in: ["GEMINI_LIVE_VOICE": voice]) }
        if let model = changes["GEMINI_LIVE_MODEL"] { _ = try geminiModel(in: ["GEMINI_LIVE_MODEL": model]) }
        if let mode = changes["VOICE_MODE"] { _ = try voiceMode(in: ["VOICE_MODE": mode]) }
        if let backend = changes["STT_BACKEND"] { _ = try speechBackend(in: ["STT_BACKEND": backend]) }
        return replace(text, with: changes)
    }
    private static func replace(_ text: String, with changes: [String: String]) -> String {
        var lines = text.components(separatedBy: "\n").filter { line in
            guard let split = line.firstIndex(of: "=") else { return true }
            let key = String(line[..<split]).trimmingCharacters(in: .whitespaces)
            return changes[key] == nil
        }
        while lines.last == "" { lines.removeLast() }
        lines += changes.keys.sorted().map { "\($0)=\(changes[$0]!)" }
        return lines.joined(separator: "\n") + "\n"
    }
}
