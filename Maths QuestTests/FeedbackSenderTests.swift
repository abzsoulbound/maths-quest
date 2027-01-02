//
//  FeedbackSenderTests.swift
//  Maths QuestTests
//
//  Feedback and ad reports go to Firestore over HTTPS without the Firestore SDK. These tests check what is sent and
//  what each answer means, with a pretend server. Nothing here uses the network.
//

import Foundation
import Testing
@testable import Maths_Quest

struct FeedbackSenderTests {
    private let server = URL(string: "https://example.invalid")!

    /// Answers each request in turn: a status code, or nil for a lost connection.
    private final class PretendServer: @unchecked Sendable {
        private(set) var requests: [URLRequest] = []
        private var answers: [Int?]
        init(_ answers: [Int?]) { self.answers = answers }

        func answer(_ request: URLRequest) throws -> (Data, URLResponse) {
            requests.append(request)
            guard let code = answers.removeFirst() else { throw URLError(.networkConnectionLost) }
            return (Data(), HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!)
        }
    }

    private func send(_ answers: [Int?], text: String = "Hello") async -> (arrived: Bool, requests: [URLRequest]) {
        let pretend = PretendServer(answers)
        let arrived = await FeedbackSender.send(FeedbackMessage(text: text), to: server, waiting: .zero) {
            try pretend.answer($0)
        }
        return (arrived, pretend.requests)
    }

    // MARK: - What is sent

    @Test func theRequestAddsOneDocumentWithOnlyTheTextAndTheTime() throws {
        let message = FeedbackMessage(text: "Fractions \"½\" 🎉\nline two", date: Date(timeIntervalSince1970: 1_767_225_600.25),
                                      id: "abcdefghij0123456789")
        let request = try FeedbackSender.request(for: message, to: FeedbackSender.liveServer)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.absoluteString == "https://firestore.googleapis.com/v1/projects/maths-mania-8d613/databases/(default)/documents/feedbacks?documentId=abcdefghij0123456789")

        let data = try #require(request.httpBody)
        let body = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Array(body.keys) == ["fields"])
        let fields = try #require(body["fields"] as? [String: [String: String]])
        #expect(fields == ["text": ["stringValue": message.text],
                           "timestamp": ["timestampValue": "2026-01-01T00:00:00.250Z"]])
    }

    /// No key, token or name goes with a message.
    @Test func theRequestCarriesNoKeyAndNothingAboutTheDevice() throws {
        let request = try FeedbackSender.request(for: FeedbackMessage(text: "Hello"), to: FeedbackSender.liveServer)
        #expect(request.allHTTPHeaderFields == ["Content-Type": "application/json"])
        #expect(request.url?.query?.contains("key=") == false)
    }

    @Test func everyMessageHasItsOwnName() {
        let names = (0..<200).map { _ in FeedbackMessage.newID() }
        #expect(Set(names).count == names.count)
        #expect(names.allSatisfy { $0.count == 20 && $0.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) } })
    }

    /// The project in the code is the one in GoogleService-Info.plist, which stays in the project folder for the
    /// emulator script but isn't in the app any more.
    @Test(.enabled(if: FileManager.default.fileExists(atPath: FeedbackSenderTests.plist.path)))
    func theProjectMatchesThePlist() throws {
        let plist = try #require(NSDictionary(contentsOf: Self.plist))
        #expect(plist["PROJECT_ID"] as? String == FeedbackSender.projectID)
        #expect(Bundle(for: GameData.self).url(forResource: "GoogleService-Info", withExtension: "plist") == nil)
    }

    private static let plist = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Maths Quest/GoogleService-Info.plist")

    // MARK: - What each answer means

    @Test func aStoredMessageIsSentOnce() async {
        let result = await send([200])
        #expect(result.arrived)
        #expect(result.requests.count == 1)
    }

    /// The first answer was lost after the message was stored. Firestore then says it already has that name.
    @Test func aLostAnswerIsTriedAgainUnderTheSameName() async {
        let result = await send([nil, 409])
        #expect(result.arrived)
        #expect(result.requests.count == 2)
        #expect(result.requests.first?.url == result.requests.last?.url)
        #expect(result.requests.first?.httpBody == result.requests.last?.httpBody)
    }

    @Test(arguments: [408, 429, 500, 503]) func aBusyServerIsTriedOnceMore(code: Int) async {
        let recovered = await send([code, 200])
        #expect(recovered.arrived)
        let stillBusy = await send([code, code])
        #expect(!stillBusy.arrived)
        #expect(stillBusy.requests.count == 2)
    }

    @Test(arguments: [400, 401, 403, 404]) func aRefusalIsNotRepeated(code: Int) async {
        let result = await send([code])
        #expect(!result.arrived)
        #expect(result.requests.count == 1)
    }

    /// With no connection the child is told, rather than waiting for ever.
    @Test func noConnectionFails() async {
        let result = await send([nil, nil])
        #expect(!result.arrived)
    }
}
