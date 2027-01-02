import Foundation

/// A message for the app's Firestore "feedbacks" collection: what a child typed on Feedback, or an ad report. It holds
/// the words and the time and nothing else, which is all the database's rules accept (see firebase/firestore.rules).
struct FeedbackMessage: Equatable {
    /// The new document's name. It's chosen here, and kept if the same message is sent again, so a message whose
    /// answer got lost on the way back can't be stored twice.
    let id: String
    let text: String
    let date: Date

    init(text: String, date: Date = Date(), id: String = FeedbackMessage.newID()) {
        self.id = id
        self.text = text
        self.date = date
    }

    /// Twenty random letters and digits, as Firestore's own names are.
    static func newID() -> String {
        let characters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
        return String((0..<20).map { _ in characters.randomElement()! })
    }
}

/// Sends messages to Firestore over HTTPS with the system's own networking, in place of the Firestore SDK. No key or
/// password is needed or included: the database's rules let anyone add a message and nobody read, change or delete one.
enum FeedbackSender {
    static let projectID = "maths-mania-8d613"
    static let collection = "feedbacks"
    static let liveServer = URL(string: "https://firestore.googleapis.com")!

    typealias Transport = (URLRequest) async throws -> (Data, URLResponse)

    /// What one attempt came to.
    enum Outcome: Equatable {
        case sent, refused, worthAnotherTry
    }

    /// Keeps no cookies and nothing on disk.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 40
        return URLSession(configuration: configuration)
    }()

    /// The live database, except in a UI-test launch, which only ever reaches an emulator on this Mac.
    static var server: URL {
        #if DEBUG
        if let emulator = UITestFirestore.server(forLaunchArguments: ProcessInfo.processInfo.arguments) {
            return emulator
        }
        #endif
        return liveServer
    }

    static func request(for message: FeedbackMessage, to server: URL) throws -> URLRequest {
        let path = "/v1/projects/\(projectID)/databases/(default)/documents/\(collection)"
        guard var address = URLComponents(url: server, resolvingAgainstBaseURL: false) else { throw URLError(.badURL) }
        address.path = path
        address.queryItems = [URLQueryItem(name: "documentId", value: message.id)]
        guard let url = address.url else { throw URLError(.badURL) }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "fields": [
                "text": ["stringValue": message.text],
                "timestamp": ["timestampValue": message.date.formatted(
                    Date.ISO8601FormatStyle(includingFractionalSeconds: true))]
            ]
        ])
        return request
    }

    static func outcome(forStatusCode code: Int) -> Outcome {
        switch code {
        case 200..<300: .sent
        // There's already a document with this message's name, so an earlier attempt arrived after all.
        case 409: .sent
        case 408, 429, 500...: .worthAnotherTry
        default: .refused
        }
    }

    /// Whether the message is stored. A lost connection or a busy server is tried once more.
    static func send(_ message: FeedbackMessage, to server: URL = FeedbackSender.server,
                     waiting pause: Duration = .seconds(1),
                     using transport: Transport = { try await session.data(for: $0) }) async -> Bool {
        guard let request = try? request(for: message, to: server) else { return false }
        for attempt in 1...2 {
            if attempt > 1 {
                try? await Task.sleep(for: pause)
            }
            var result = Outcome.worthAnotherTry
            if let (_, response) = try? await transport(request), let reply = response as? HTTPURLResponse {
                result = outcome(forStatusCode: reply.statusCode)
            }
            switch result {
            case .sent: return true
            case .refused: return false
            case .worthAnotherTry: continue
            }
        }
        return false
    }
}

#if DEBUG
/// The UI tests launch the app with `launchArgument`. Messages then go only to the local emulator set up in
/// firebase/firebase.json, so a UI test can't write feedback to the live project. Release builds don't contain this.
enum UITestFirestore {
    static let launchArgument = "-MathsQuestUITesting"
    static let emulatorHost = "127.0.0.1:8080"
    /// Followed by a port number, this points a UI-test launch at an emulator a test started itself on that port,
    /// so the test can count what Feedback sends. The host is always this Mac, and without `launchArgument` it is
    /// ignored. A missing or unusable port falls back to `emulatorHost`.
    static let portArgument = "-MathsQuestFirestorePort"

    static func host(forLaunchArguments arguments: [String]) -> String {
        guard let index = arguments.firstIndex(of: portArgument), arguments.indices.contains(index + 1),
              let port = Int(arguments[index + 1]), (1024...65535).contains(port) else { return emulatorHost }
        return "127.0.0.1:\(port)"
    }

    /// The emulator's address in a UI-test launch, or nil in any other.
    static func server(forLaunchArguments arguments: [String]) -> URL? {
        guard arguments.contains(launchArgument) else { return nil }
        return URL(string: "http://\(host(forLaunchArguments: arguments))")
    }
}
#endif
