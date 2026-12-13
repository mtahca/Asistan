import Foundation
@main struct MobileFocusTests {
    static var count = 0
    static func check(_ value: Bool) { count += 1; precondition(value) }
    static func main() throws {
        check(LiveProtocol.serviceType == "_asistan-canli._tcp")
        check(LiveProtocol.port == 47821)
        check(LiveProtocol.version == 1)
        check(LiveProtocol.localAddresses().allSatisfy { !$0.hasPrefix("127.") && !$0.hasPrefix("169.254.") && $0.split(separator: ".").count == 4 })
        check(LiveProtocol.serviceName(host: String(repeating: "🦊", count: 80)).utf8.count <= 63)
        check(LiveProtocol.serviceName(host: "Mehmet").hasSuffix(" — Asistan"))
        check(LiveProtocol.serviceName(host: "") == "Mac — Asistan")
        check(LiveProtocol.capabilities.contains("pause") && LiveProtocol.capabilities.contains("secure"))
        let key = PairingLink.newKey(); check(key.count == 32 && key != PairingLink.newKey())
        let link = PairingLink(key: key, mac: "Mehmet’in MacBook’u — Asistan", hosts: ["192.168.1.20", "10.0.0.5"])
        check(link.url.hasPrefix("asistan://pair?"))
        check(PairingLink(link.url) == link)
        check(PairingLink("  " + link.url + "\n") == link)
        check(PairingLink(link.url.replacingOccurrences(of: "asistan://", with: "https://")) == nil)
        check(PairingLink("asistan://pair?k=" + PairingLink.encode(Data(repeating: 1, count: 16)) + "&n=Mac") == nil)
        check(PairingLink("asistan://pair?n=Mac") == nil)
        check(PairingLink("asistan://pair?k=" + PairingLink.encode(key))?.hosts == [])
        check(PairingLink.decode(PairingLink.encode(Data([0xfb, 0xff, 0x00]))) == Data([0xfb, 0xff, 0x00]))
        check(!PairingLink.encode(Data(repeating: 0xff, count: 32)).contains(where: { "+/=".contains($0) }))
        var decoder = MobileFrames(); var objects: [[String: Any]] = []
        let packet = LiveProtocol.encode(["t": "note", "text": "Merhaba 🌍\nBir dakika"] )!
        for byte in packet { objects += try decoder.consume(Data([byte])) }
        check(objects.count == 1)
        check(MobileCommand.parse(objects[0]) == .note("Merhaba 🌍\nBir dakika"))
        check(try decoder.consume(Data("{\"t\":\"ping\"}\n{\"t\":\"answer\"}\n".utf8)).count == 2)
        var tooBig = MobileFrames()
        do { _ = try tooBig.consume(Data(repeating: 65, count: MobileFrames.limit + 1)); check(false) } catch { check(true) }
        var large = MobileFrames(limit: 1 << 20)
        check(try large.consume(LiveProtocol.encode(["t": "snapshot", "text": String(repeating: "a", count: 100_000)])!).count == 1)
        var malformed = MobileFrames()
        do { _ = try malformed.consume(Data("[]\n".utf8)); check(false) } catch { check(true) }
        check(MobileCommand.parse(["t": "shutdown"]) == nil)
        check(MobileCommand.parse(["t": "pause", "on": true]) == .pause(true))
        check(MobileCommand.parse(["t": "pause"]) == nil)
        check(MobileCommand.pause(true).allowed(ringing: true, inSession: false, paused: false, stopping: false))
        check(!MobileCommand.pause(false).allowed(ringing: false, inSession: true, paused: true, stopping: false))
        check(MobileCommand.parse(["t": "note", "text": "  "]) == nil)
        check(MobileCommand.parse(["t": "note", "text": String(repeating: "a", count: 1001)]) == nil)
        check(MobileCommand.parse(["t": "note", "text": String(repeating: "a", count: 1000)]) != nil)
        check(!MobileCommand.answer.allowed(ringing: false, inSession: false, paused: false, stopping: false))
        check(!MobileCommand.answer.allowed(ringing: true, inSession: false, paused: true, stopping: false))
        check(!MobileCommand.answer.allowed(ringing: true, inSession: true, paused: false, stopping: false))
        check(MobileCommand.answer.allowed(ringing: true, inSession: false, paused: false, stopping: false))
        check(!MobileCommand.end.allowed(ringing: true, inSession: false, paused: false, stopping: false))
        check(MobileCommand.end.allowed(ringing: false, inSession: true, paused: true, stopping: false))
        check(!MobileCommand.end.allowed(ringing: false, inSession: true, paused: false, stopping: true))
        check(!MobileCommand.note("x").allowed(ringing: false, inSession: false, paused: false, stopping: false))
        check(MobileCommand.note("x").allowed(ringing: false, inSession: true, paused: false, stopping: false))
        for value in [true, false] {
            let command = MobileCommand.pause(value)
            check(command.allowed(ringing: false, inSession: false, paused: !value, stopping: false))
            check(!command.allowed(ringing: false, inSession: false, paused: !value, stopping: false, humanCall: true))
            check(!command.allowed(ringing: false, inSession: true, paused: !value, stopping: false))
            check(!command.allowed(ringing: false, inSession: false, paused: !value, stopping: true))
        }
        var live = MobileTranscript()
        live.replace([("caller", "Arayan", "Merha")]); let first = live.lines[0]["id"] as! Int
        live.replace([("caller", "Arayan", "Merhaba")]); check(live.lines.count == 1)
        check(live.lines[0]["text"] as? String == "Merhaba")
        check(live.lines[0]["id"] as! Int != first)
        let stable = live.lines[0]["id"] as! Int
        live.replace([("caller", "Arayan", "Merhaba")]); check(live.lines[0]["id"] as! Int == stable)
        for _ in 0..<205 { _ = live.append(kind: "assistant", speaker: "Asistan", text: "Test") }
        check(live.lines.count == 200)
        live.replace((0..<200).map { _ in ("caller", "Arayan", String(repeating: "😀", count: 3000)) })
        check(live.lines.count < 200)
        check(LiveProtocol.encode(["t": "snapshot", "lines": live.lines])!.count <= 262144)
        live.reset(); check(live.lines.isEmpty)
        check(FocusPolicy.focused(Data("{\"data\":[]}".utf8)) == false)
        check(FocusPolicy.focused(Data("{\"data\":[{\"storeAssertionRecords\":[] }]}".utf8)) == false)
        check(FocusPolicy.focused(Data("{\"data\":[{\"storeAssertionRecords\":[{}]}]}".utf8)) == true)
        check(FocusPolicy.focused(Data("{}".utf8)) == nil)
        check(FocusPolicy.focused(Data("{\"data\":[{\"unknown\":true}]}".utf8)) == nil)
        check(FocusPolicy.focused(Data("malformed".utf8)) == nil)
        check(FocusPolicy.shouldAnswer(manualAuto: false, focusAuto: true, focused: true, paused: false))
        check(!FocusPolicy.shouldAnswer(manualAuto: false, focusAuto: true, focused: false, paused: false))
        check(!FocusPolicy.shouldAnswer(manualAuto: false, focusAuto: true, focused: nil, paused: false))
        check(!FocusPolicy.shouldAnswer(manualAuto: false, focusAuto: false, focused: true, paused: false))
        check(!FocusPolicy.shouldAnswer(manualAuto: true, focusAuto: true, focused: true, paused: true))
        check(FocusPolicy.shouldAnswer(manualAuto: true, focusAuto: false, focused: nil, paused: false))
        print("Mobil ve Odak: \(count) kontrol başarılı.")
    }
}
