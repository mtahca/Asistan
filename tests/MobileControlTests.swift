import Foundation
import Network

func logLine(_ message: String) {}

@main struct MobileControlTests {
    static func main() {
        let suite = "Test-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "betaMobileEnabled")
        let bridge = MobileBridge(defaults: defaults)
        var applied: [String] = []
        bridge.onEnd = { applied.append("end"); return true }
        bridge.onAnswer = { applied.append("answer"); return true }
        bridge.onNote = { text in applied.append(text); return true }
        func set(_ id: String, ring: Bool = false, closing: Bool = false) {
            bridge.setState(inSession: !ring, caller: "", startedAt: nil, status: "", ringing: ring,
                            ringer: "", context: id, paused: false, stopping: closing)
        }
        func send(_ type: String, target: String?, request: String = UUID().uuidString) {
            // No listener or real phone. Simulate a freshly connected client on B.
            let connection = NWConnection(host: "127.0.0.1", port: 47821, using: .tcp)
            let client = MobileClient(connection, bridge: bridge)
            client.ready = true
            client.context = "B"
            var message = ["t": type, "request": request, "text": "Not"]
            message["callID"] = target
            bridge.handle(message, from: client)
            client.close()
        }
        set("A"); set("B")
        send("end", target: "A")
        send("end", target: nil)
        send("note", target: "A")
        send("answer", target: "B")
        precondition(applied.isEmpty)
        let id = UUID().uuidString
        send("note", target: "B", request: id)
        send("note", target: "B", request: id)
        send("end", target: "B")
        set("B", closing: true)
        send("end", target: "B")
        precondition(applied == ["Not", "end"])
        set("B", ring: true)
        send("answer", target: "A")
        send("answer", target: "B")
        precondition(applied == ["Not", "end", "answer"])
        print("Mobil komutlar: eski, eksik, yinelenen ve yanlış durumdaki istekler reddedildi.")
    }
}
