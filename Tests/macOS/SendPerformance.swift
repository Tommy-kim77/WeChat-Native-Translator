import AppKit
import SwiftUI
import Translation

final class SendFixture: URLProtocol {
    static let lock = NSLock()
    static var states = [String]()
    static var checks = 0
    static var keys = [String]()
    static var sendCount = 0
    static var failure = false
    static var wrongID = false
    static var wrongDestination = false
    static var uploads = 0
    static var messageReads = 0
    static var published = false
    static var incoming = false
    static var acceptAfter: ContinuousClock.Instant?
    static var timeOutPost = false
    static var timeOutCheck = false
    static var receiptLookups = 0
    static var sentText: String?

    static func reset(_ values: [String]) {
        lock.lock(); defer { lock.unlock() }
        states = values; checks = 0; keys = []; sendCount = 0; failure = false; wrongID = false
        wrongDestination = false; uploads = 0; messageReads = 0; published = false
        incoming = false
        acceptAfter = nil; timeOutPost = false; timeOutCheck = false
        receiptLookups = 0; sentText = nil
    }
    func payload() -> [String: Any] {
        var data = request.httpBody ?? Data()
        if data.isEmpty, let stream = request.httpBodyStream {
            stream.open(); defer { stream.close() }
            var buffer = [UInt8](repeating: 0, count: 4096)
            while true {
                let count = stream.read(&buffer, maxLength: buffer.count)
                if count <= 0 { break }
                data.append(buffer, count: count)
            }
        }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
    }
    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "send-fixture.invalid" }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.lock.lock(); defer { Self.lock.unlock() }
        let path = request.url!.path
        let post = request.httpMethod == "POST"
        var result: [String: Any] = ["items": []]
        var status = 200
        if path.hasSuffix("/uploads") {
            Self.uploads += 1
            result = ["id": "source"]
        } else if path.hasSuffix("/messages") {
            Self.messageReads += 1
            result = ["items": Self.published ? [["id": Self.incoming ? "incoming-message" : "accepted-message",
                "threadId": "fixture-room", "type": 1, "direction": Self.incoming ? "incoming" : "outgoing",
                "body": "Synthetic message"]] : []]
        } else if path.contains("/sends") || path.contains("/jobs/") {
            let body = post ? payload() : [:]
            let media = path.contains("/jobs/") || body["sourceId"] != nil
            if post {
                Self.sendCount += 1
                Self.keys.append(request.value(forHTTPHeaderField: "Idempotency-Key") ?? "")
                Self.sentText = body["text"] as? String
            } else if path.hasSuffix("/by-idempotency-key") {
                Self.receiptLookups += 1
            } else { Self.checks += 1 }
            let state: String
            if let acceptAfter = Self.acceptAfter { state = .now >= acceptAfter ? "accepted" : "queued" }
            else { state = Self.states.count > 1 ? Self.states.removeFirst() : Self.states.first ?? "accepted" }
            if (post && Self.timeOutPost) || (!post && Self.timeOutCheck) {
                if post { Self.timeOutPost = false } else { Self.timeOutCheck = false }
                client?.urlProtocol(self, didFailWithError: URLError(.timedOut))
                return
            }
            if media {
                result = ["id": Self.wrongID ? "wrong-job" : "file-job", "accountId": "fixture", "kind": "send",
                          "state": state, "sourceId": "source", "threadId": Self.wrongDestination ? "wrong-room" : "fixture-room", "retryable": false]
            } else {
                result = ["id": Self.wrongID ? "wrong-send" : "text-send", "destination": "fixture-room", "state": state]
            }
            if Self.failure { status = 503; result = ["error": ["code": "temporary_failure"]] }
            else if state == "accepted" { Self.published = true }
        }
        let data = try! JSONSerialization.data(withJSONObject: result)
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil,
            headerFields: ["Content-Type": "application/json"])!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {}
}

@main struct SendPerformance {
    @MainActor static func check(_ condition: @autoclosure () -> Bool, _ label: String) {
        guard condition() else { print("FAIL: " + label); exit(1) }
        print("PASS: " + label)
    }
    @MainActor static func main() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [SendFixture.self]
        let backend = Backend(endpoint: "https://send-fixture.invalid/v1", session: URLSession(configuration: configuration))
        let suite = "wechat.send-performance.synthetic"
        let preferences = UserDefaults(suiteName: suite)!
        preferences.removePersistentDomain(forName: suite)
        defer { preferences.removePersistentDomain(forName: suite) }
        let model = ChatModel(preferences: preferences, preferredLanguages: ["en"], backend: backend)
        model.account = Account(id: "fixture", authenticated: true)
        model.connected = true
        model.automaticTranslationEnabled = false
        model.select("fixture-room")
        SendFixture.reset(["queued", "submitting", "accepted"])
        model.updateDraft("Synthetic speed check", edit: nil, in: "fixture-room")
        let clock = ContinuousClock()
        let textStart = clock.now
        await model.submitComposer()
        let textDuration = textStart.duration(to: clock.now)
        print("METRIC text queued → accepted: \(textDuration)")
        check(model.draft.isEmpty && SendFixture.sendCount == 1 && SendFixture.checks == 2, "queued text is accepted without duplicate submissions")
        SendFixture.reset(["running", "running", "accepted"])
        let media = MediaJob(id: "file-job", accountId: "fixture", kind: "send", state: "queued", sourceId: "source",
                             threadId: "fixture-room", assetId: nil, reason: nil, retryable: false)
        let fileStart = clock.now
        let result = try await backend.waitForMedia("fixture", initial: media)
        let fileDuration = fileStart.duration(to: clock.now)
        print("METRIC file queued → accepted: \(fileDuration)")
        check(result.state == "accepted" && SendFixture.checks == 3, "queued file result is confirmed")
        if ProcessInfo.processInfo.environment["SEND_BASELINE"] != "1" {
            check(textDuration < .seconds(1), "short text completion has no fixed 650 ms polling delay")
            check(fileDuration < .seconds(1), "short file completion has no fixed one-second polling delay")
        }
        // Uncertain outcomes must retain the draft and reuse the same idempotency key.
        SendFixture.reset(["accepted"])
        SendFixture.failure = true
        model.updateDraft("Synthetic retry", edit: nil, in: "fixture-room")
        await model.send()
        check(model.draft == "Synthetic retry", "HTTP failure preserves the text draft")
        SendFixture.failure = false
        await model.send()
        check(model.draft.isEmpty && SendFixture.keys.count == 2 && Set(SendFixture.keys).count == 1,
              "uncertain text retry uses the original request key")
        SendFixture.reset(["failed"])
        model.updateDraft("Synthetic rejected send", edit: nil, in: "fixture-room")
        await model.send()
        check(!model.draft.isEmpty && SendFixture.checks == 0, "terminal failure retains draft and stops polling")
        SendFixture.reset(["accepted"])
        SendFixture.wrongID = true
        do {
            _ = try await backend.waitForSend("fixture", initial: Send(id: "text-send", destination: "fixture-room", state: "queued", errorCode: nil))
            check(false, "text job identity must match")
        } catch ConnectionError.invalidResponse { check(true, "mismatched text job is rejected") }
        SendFixture.reset(["accepted"])
        SendFixture.wrongDestination = true
        do {
            _ = try await backend.waitForMedia("fixture", initial: media)
            check(false, "file destination must match")
        } catch ConnectionError.invalidResponse { check(true, "mismatched file destination is rejected") }
        SendFixture.reset(["running"])
        let cancelled = Task { try await backend.waitForMedia("fixture", initial: media) }
        try await Task.sleep(for: .milliseconds(20))
        cancelled.cancel()
        do { _ = try await cancelled.value; check(false, "cancelled poll must stop") }
        catch is CancellationError { check(SendFixture.checks == 0, "cancellation stops file polling before another request") }

        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("synthetic-8MiB.bin")
        try Data(repeating: 65, count: 8 * 1024 * 1024).write(to: file)
        SendFixture.reset(["queued", "running", "accepted"])
        model.attachFile(file, in: "fixture-room")
        let fileModelStart = clock.now
        await model.sendFile()
        print("METRIC 8 MiB local preparation + mocked file send: \(fileModelStart.duration(to: clock.now))")
        check(model.attachments["fixture-room"] == nil && SendFixture.uploads == 1 && SendFixture.sendCount == 1,
              "file preparation, upload and queued completion clear the attachment once")
        SendFixture.reset(["accepted"])
        SendFixture.failure = true
        model.attachFile(file, in: "fixture-room")
        await model.sendFile()
        check(model.attachments["fixture-room"]?.source == "source", "uncertain file send retains the uploaded source")
        SendFixture.failure = false
        await model.sendFile()
        check(model.attachments["fixture-room"] == nil && SendFixture.uploads == 1 && SendFixture.keys.count == 2 && Set(SendFixture.keys).count == 1,
              "file retry reuses upload and request key")

        // Let the post-send refresh burst end before measuring an idle incoming message.
        try await Task.sleep(for: .milliseconds(2100))
        // Exercise the actual ChatView polling task: it must wake from its two-second idle sleep.
        SendFixture.reset(["queued", "submitting", "accepted"])
        model.updateDraft("", edit: nil, in: "fixture-room")
        model.rooms = [Room(id: "fixture-room", displayName: "Synthetic speed", unreadCount: 0)]
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let window = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 1000, height: 700), styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = NSHostingView(rootView: ChatView(model: model))
        window.makeKeyAndOrderFront(nil)
        let watchDeadline = clock.now + .seconds(3)
        while SendFixture.messageReads == 0 && clock.now < watchDeadline { try await Task.sleep(for: .milliseconds(20)) }
        check(SendFixture.messageReads > 0 && model.messages.isEmpty, "actual chat view starts its idle message watcher")
        try await Task.sleep(for: .milliseconds(100))
        SendFixture.incoming = true
        SendFixture.published = true
        let arrival = clock.now
        while model.messages.last?.id != "incoming-message" && clock.now < arrival + .milliseconds(2600) {
            try await Task.sleep(for: .milliseconds(20))
        }
        check(model.messages.last?.id == "incoming-message" && model.messages.last?.outgoing == false,
              "open chat receives an incoming message on the existing two-second cadence")
        print("METRIC synthetic incoming availability to ChatView update: \(arrival.duration(to: clock.now))")
        SendFixture.reset(["queued", "submitting", "accepted"])
        model.updateDraft("Synthetic live view send", edit: nil, in: "fixture-room")
        await model.send()
        let visibleStart = clock.now
        while model.messages.last?.id != "accepted-message" && clock.now < visibleStart + .seconds(1) { try await Task.sleep(for: .milliseconds(20)) }
        print("METRIC accepted → visible in actual ChatView: \(visibleStart.duration(to: clock.now))")
        check(model.messages.last?.id == "accepted-message", "accepted send refreshes actual chat view without waiting two seconds")

        SendFixture.reset(["queued"])
        let completionStart = clock.now
        let acceptedAt = completionStart + .milliseconds(1720)
        SendFixture.acceptAfter = acceptedAt
        model.updateDraft("Typical delayed reply", edit: nil, in: "fixture-room")
        await model.submitComposer()
        print("METRIC extra delay after 1.72 second engine reply: \(acceptedAt.duration(to: clock.now))")
        check(model.status.key == "위챗에서 전송을 수락했습니다." && acceptedAt.duration(to: clock.now) < .milliseconds(500),
              "common engine response is recognized without another one-second polling wait")

        SendFixture.reset(["queued"])
        SendFixture.acceptAfter = clock.now + .milliseconds(8950)
        SendFixture.timeOutCheck = true
        model.automaticTranslationEnabled = true
        model.outgoing = .english
        model.updateDraft("test", edit: nil, in: "fixture-room")
        check(!model.shouldTranslateOnEnter, "English input with English target sends without translation")
        let delayed = Task { await model.submitComposer() }
        try await Task.sleep(for: .milliseconds(350))
        func editor(in view: NSView) -> NSTextView? {
            if let text = view as? NSTextView, text.accessibilityLabel() == model.interfaceLanguage.label("위챗 초안") { return text }
            return view.subviews.lazy.compactMap { editor(in: $0) }.first
        }
        let clearedWhileQueued = model.draft.isEmpty && window.contentView.flatMap { editor(in: $0)?.string } == ""
        await delayed.value
        print("DELAYED clear at 350ms: \(clearedWhileQueued), clear after confirmation: \(model.draft.isEmpty)")
        check(clearedWhileQueued && model.draft.isEmpty && SendFixture.sendCount == 1 && SendFixture.sentText == "test"
              && model.status.key == "위챗에서 전송을 수락했습니다.",
              "English Enter clears the input on durable queue receipt and confirms a send after 8.9 seconds")

        SendFixture.reset(["queued", "submitting", "accepted"])
        SendFixture.timeOutPost = true
        model.updateDraft("청구서를 보내주세요.", edit: nil, in: "fixture-room")
        await model.submitComposer()
        let translation = TranslationSession(installedSource: Locale.Language(identifier: "ko"), target: Locale.Language(identifier: "en"))
        await model.runTranslation(translation, generation: model.translationGeneration)
        check(model.preview != nil && SendFixture.sendCount == 0, "Korean input first creates the English preview")
        model.updatePreview("Please send the invoice.", edit: nil, in: "fixture-room")
        await model.submitComposer()
        check(SendFixture.receiptLookups == 1 && SendFixture.sendCount == 1 && SendFixture.sentText == "Please send the invoice."
              && model.draft.isEmpty && model.preview == nil && model.status.key == "위챗에서 전송을 수락했습니다.",
              "translated send recovers a timed-out POST by its original receipt and clears both fields")

        SendFixture.reset(["queued", "submitting", "failed"])
        model.updateDraft("Queued rejection", edit: nil, in: "fixture-room")
        await model.submitComposer()
        check(model.draft == "Queued rejection" && model.status.key == "전송 실패 · %@", "rejected queued send restores its original draft")
        SendFixture.reset(["queued", "submitting", "failed"])
        model.updateDraft("First draft", edit: nil, in: "fixture-room")
        let rejected = Task { await model.submitComposer() }
        try await Task.sleep(for: .milliseconds(150))
        model.updateDraft("New draft", edit: nil, in: "fixture-room")
        await rejected.value
        check(model.draft == "New draft" && model.hasInterruptedTextSend, "late failure keeps new writing and offers to restore the previous draft")
        model.updateDraft("", edit: nil, in: "fixture-room")
        model.restoreInterruptedText(in: "fixture-room")
        check(model.draft == "First draft" && !model.hasInterruptedTextSend, "previous draft can be restored after clearing the new draft")
        window.orderOut(nil); window.contentView = nil
        print("All send performance checks passed with synthetic responses. No real account was used.")
    }
}
