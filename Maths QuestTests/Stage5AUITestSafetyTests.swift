//
//  Stage5AUITestSafetyTests.swift
//  Maths QuestTests
//
//  Stage 5A: the UI tests launch the app with -MathsQuestUITesting. In Debug builds that sends
//  messages to the local Firestore emulator, so a UI test can't write feedback to the live project.
//  These tests check that address, that it matches the emulator in firebase/firebase.json, and that
//  the UI tests and the app agree on the launch argument. Nothing here talks to Firestore.
//

import Foundation
import Testing
@testable import Maths_Quest

struct Stage5AUITestFirestoreTests {
    @Test func ordinaryLaunchesUseTheLiveDatabase() {
        #expect(UITestFirestore.server(forLaunchArguments: []) == nil)
        #expect(UITestFirestore.server(forLaunchArguments: ["Maths Quest", "-AppleLanguages", "(en)"]) == nil)
        #expect(UITestFirestore.server(forLaunchArguments: ["-MathsQuestUITestingOff"]) == nil)
        #expect(FeedbackSender.liveServer.absoluteString == "https://firestore.googleapis.com")
    }

    @Test func uiTestLaunchesUseTheLocalEmulator() throws {
        let server = try #require(UITestFirestore.server(forLaunchArguments: ["Maths Quest", UITestFirestore.launchArgument]))
        #expect(server.absoluteString == "http://127.0.0.1:8080")
    }
}

// MARK: - Agreement with the emulator config, the UI tests and FeedbackSender.swift

private enum Stage5ASource {
    static let projectFolder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    static let firebaseConfig = projectFolder.appendingPathComponent("firebase/firebase.json")
    static let uiTestSupport = projectFolder.appendingPathComponent("Maths QuestUITests/MathsQuestUITestSupport.swift")
    static let sender = projectFolder.appendingPathComponent("Maths Quest/FeedbackSender.swift")

    static var isAvailable: Bool {
        [firebaseConfig, uiTestSupport, sender].allSatisfy { FileManager.default.fileExists(atPath: $0.path) }
    }

    static func text(_ url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }
}

@Suite(.enabled(if: Stage5ASource.isAvailable, "The project's source files aren't reachable from this test run"))
struct Stage5AUITestWiringTests {
    @Test func emulatorHostMatchesFirebaseJSON() throws {
        let data = try Data(contentsOf: Stage5ASource.firebaseConfig)
        let config = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let emulators = try #require(config["emulators"] as? [String: Any])
        let firestore = try #require(emulators["firestore"] as? [String: Any])
        let host = try #require(firestore["host"] as? String)
        let port = try #require(firestore["port"] as? Int)
        #expect(UITestFirestore.emulatorHost == "\(host):\(port)")
    }

    @Test func uiTestsLaunchWithTheSameArgument() throws {
        let support = try Stage5ASource.text(Stage5ASource.uiTestSupport)
        #expect(support.contains("static let launchArgument = \"\(UITestFirestore.launchArgument)\""))
        #expect(support.contains("app.launchArguments = [Self.launchArgument"))
    }

    @Test func theEmulatorIsUsedInDebugBuildsOnly() throws {
        let source = try Stage5ASource.text(Stage5ASource.sender)
        let server = try #require(source.range(of: "static var server: URL {"))
        let debugOnly = try #require(source.range(of: "#if DEBUG", range: server.upperBound..<source.endIndex))
        let emulator = try #require(source.range(of: "UITestFirestore.server(forLaunchArguments: ProcessInfo.processInfo.arguments)",
                                                 range: debugOnly.upperBound..<source.endIndex))
        let endDebug = try #require(source.range(of: "#endif", range: emulator.upperBound..<source.endIndex))
        #expect(source.range(of: "return liveServer", range: endDebug.upperBound..<source.endIndex) != nil)

        // The switch itself isn't compiled into Release builds.
        let declaration = try #require(source.range(of: "enum UITestFirestore"))
        let before = source[source.startIndex..<declaration.lowerBound]
        let lastIf = try #require(before.range(of: "#if DEBUG", options: .backwards))
        #expect(!before[lastIf.upperBound...].contains("#endif"))
        #expect(source[declaration.upperBound...].contains("#endif"))
    }
}
