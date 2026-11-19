//
//  FeedbackBatchFBITests.swift
//  Maths QuestTests
//
//  User feedback, batch FB-I: Mixed 10, ten questions in a row mixed from a year's three activities, in Years 1 and 2.
//  - Each round asks each of the year's three activities three questions and one of them a fourth, in a random order.
//  - Each question is asked by the activity's own screen, so the questions, marking, hints, sounds, points, Skip and
//    Starting out are the activity's own, unchanged.
//  - Each question counts once: a correct answer counts, even after a wrong one, and a skipped question doesn't.
//  - The score at the end is "You got 8 out of 10!". Nothing about a round is saved, and there's no timer.
//
//  The rounds are checked over thousands of seeds, and every score from 0 to 10.
//

import Foundation
import Testing
@testable import Maths_Quest

// MARK: - The rounds

struct FBIRoundTests {
    static let seeds: [UInt64] = Array(1...2000)

    /// Each round is ten questions, three from each of the year's activities and a fourth from one of them.
    @Test(arguments: MixedRound.years)
    func everyRoundHasThreeOfEachAndOneMore(year: Int) {
        let activities = Activity.activities(inYear: year)
        #expect(activities.count == 3)
        for seed in Self.seeds {
            var generator = SeededGenerator(seed: seed)
            let round = MixedRound.random(year: year, using: &generator)
            #expect(round.activities.count == MixedRound.length, "seed \(seed)")
            #expect(Set(round.activities) == Set(activities), "seed \(seed)")
            let counts = activities.map { activity in round.activities.filter { $0 == activity }.count }
            #expect(counts.sorted() == [3, 3, 4], "seed \(seed)")
            #expect(round.number == 1 && round.score == 0 && !round.isFinished, "seed \(seed)")
            #expect(round.current == round.activities[0], "seed \(seed)")
        }
    }

    /// Any activity can ask the extra question, any can ask the first, and the order changes from round to round.
    @Test(arguments: MixedRound.years)
    func roundsAreMixed(year: Int) {
        let activities = Activity.activities(inYear: year)
        var extra: [Activity: Int] = [:]
        var first: Set<Activity> = []
        var orders: Set<[Activity]> = []
        for seed in Self.seeds {
            var generator = SeededGenerator(seed: seed)
            let round = MixedRound.random(year: year, using: &generator)
            let fourth = activities.first { activity in round.activities.filter { $0 == activity }.count == 4 }
            extra[fourth ?? .counting, default: 0] += 1
            first.insert(round.activities[0])
            orders.insert(round.activities)
        }
        #expect(first == Set(activities))
        #expect(orders.count > 1500, "\(orders.count) different orders in \(Self.seeds.count) rounds")
        // About a third each.
        for activity in activities {
            let times = extra[activity] ?? 0
            #expect((550...780).contains(times), "\(activity) asked the extra question \(times) times")
        }
    }

    /// Only Years 1 and 2 have Mixed 10.
    @Test func onlyYearsOneAndTwo() {
        #expect(MixedRound.years == 1...2)
        #expect(MixedRound.length == 10)
    }

    /// The score counts the questions answered correctly, each once, and the round ends after the tenth.
    @Test func theScoreCountsEachCorrectQuestionOnce() {
        var round = MixedRound(activities: [.counting, .addition, .subtraction, .counting, .addition,
                                            .subtraction, .counting, .addition, .subtraction, .addition])
        let answers = [true, false, true, true, false, true, true, true, false, true]
        for (index, correct) in answers.enumerated() {
            let number = index + 1
            #expect(round.number == number)
            #expect(round.current == round.activities[index])

            // A question that isn't on screen yet changes nothing.
            let before = round
            #expect(round.finish(question: number + 1, correct: true) == false)
            #expect(round == before)

            // `#expect` can't call a mutating method itself, so the result is named first.
            let finished = round.finish(question: number, correct: correct)
            #expect(finished)

            // Finishing the same question again changes nothing, so it can't count twice.
            let after = round
            #expect(round.finish(question: number, correct: true) == false)
            #expect(round == after)
        }
        #expect(round.score == 7)
        #expect(round.number == 11)
        #expect(round.isFinished)
        #expect(round.current == nil)
        #expect(round.finish(question: 11, correct: true) == false)
        #expect(round.score == 7)
    }

    /// Every score from none to ten, and what the end of the round says.
    @Test(arguments: 0...10)
    func everyScore(score: Int) {
        var round = MixedRound(activities: Array(repeating: .multiplication, count: 10))
        for number in 1...10 {
            round.finish(question: number, correct: number <= score)
        }
        #expect(round.isFinished)
        #expect(round.score == score)
        #expect(MixedRound.result(score: round.score) == "You got \(score) out of 10!")
    }

    @Test func theQuestionSaysWhichItIs() {
        #expect(MixedQuestion(number: 3) { _ in }.title == "Question 3 of 10")
        #expect(MixedQuestion(number: 10) { _ in }.title == "Question 10 of 10")
    }

    /// The words under Mixed 10 on the year menu: Year 1's say so while Starting out is on, as its activities' do.
    @Test func theCardWords() {
        let usual = MixedRound.summary(startingOut: false)
        let startingOut = MixedRound.summary(startingOut: true)
        #expect(usual == "10 questions from all three")
        #expect(startingOut == "10 questions, smaller numbers")
        for words in [usual, startingOut] {
            #expect(words.hasPrefix("10 questions"))
            // One line on a card on the smallest iPhone at the usual text size, like every activity's words.
            #expect(words.count <= 32, "\(words)")
        }
        // The cards can still be told apart from every activity's, with Starting out on or off.
        let all = Activity.allCases.map(\.summary) + Activity.activities(inYear: 1).map { $0.summary(startingOut: true) }
            + [usual, startingOut]
        #expect(Set(all).count == all.count)
    }
}

// MARK: - Each question counts once

/// A question remembers whether it was answered correctly, which is what Mixed 10 counts. Nothing else changes: the
/// rules for wrong answers and Skip are the same.
struct FBIQuestionProgressTests {
    @Test func aCorrectAnswerIsRemembered() {
        var progress = QuestionProgress()
        #expect(progress.answeredCorrectly == false)
        let recorded = progress.recordCorrectAnswer()
        #expect(recorded)
        #expect(progress.answeredCorrectly)
        #expect(progress.recordCorrectAnswer() == false)
        #expect(progress.answeredCorrectly)
        progress.reset()
        #expect(progress.answeredCorrectly == false)
        #expect(progress == QuestionProgress())
    }

    @Test func aWrongAnswerFirstStillCounts() {
        var progress = QuestionProgress()
        #expect(progress.recordSubmission(isCorrect: false) == .incorrect)
        #expect(progress.answeredCorrectly == false)
        #expect(progress.recordSubmission(isCorrect: true) == .correct)
        #expect(progress.answeredCorrectly)
        #expect(progress.recordSubmission(isCorrect: false) == .ignored)
        #expect(progress.recordSubmission(isCorrect: true) == .ignored)
        #expect(progress.answeredCorrectly)
        #expect(progress.wrongAttempts == 1)
    }

    /// Skip still comes after two wrong answers, and a skipped question doesn't count, even if the right answer is
    /// entered afterwards.
    @Test func aSkippedQuestionDoesNotCount() {
        var progress = QuestionProgress()
        #expect(progress.recordSkip() == false)
        progress.recordWrongAttempt()
        #expect(progress.showSkipButton == false)
        progress.recordWrongAttempt()
        #expect(progress.showSkipButton)
        let skipped = progress.recordSkip()
        #expect(skipped)
        #expect(progress.answeredCorrectly == false)
        #expect(progress.recordCorrectAnswer() == false)
        #expect(progress.recordSubmission(isCorrect: true) == .ignored)
        #expect(progress.answeredCorrectly == false)
        #expect(progress.recordSkip() == false)
    }
}

// MARK: - The screens, the menus and the saved game

private enum FBISource {
    static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Maths Quest")

    static var isAvailable: Bool {
        FileManager.default.fileExists(atPath: folder.appendingPathComponent("ContentView.swift").path)
            && FileManager.default.fileExists(atPath: folder.appendingPathComponent("MixedTen.swift").path)
    }

    static func file(_ name: String) throws -> String {
        try String(contentsOf: folder.appendingPathComponent(name), encoding: .utf8)
    }

    struct Missing: Error {
        var name: String
    }

    /// From `opening` at the start of a line to the next closing brace in the first column.
    static func topLevel(_ opening: String, in source: String) throws -> String {
        guard let start = source.range(of: "\n" + opening),
              let end = source.range(of: "\n}\n", range: start.upperBound..<source.endIndex) else {
            throw Missing(name: opening)
        }
        return String(source[start.lowerBound..<end.upperBound])
    }

    static func count(_ needle: String, in text: String) -> Int {
        text.components(separatedBy: needle).count - 1
    }

    /// The six activities of Years 1 and 2.
    static let views = ["Year1CountingView", "Year1AdditionView", "Year1SubtractionView", "Year2MultiplicationView",
                        "Year2DivisionView", "Year2ShapesView"]

    static let hook = """
        private func resetQuestion() {
            // FB-I: in Mixed 10 the round asks the next question, which may be another activity's. See `MixedRound`.
            if let mixedQuestion {
                mixedQuestion.finish(progress.answeredCorrectly)
                return
            }

    """
}

@Suite(.enabled(if: FBISource.isAvailable, "The app's source isn't reachable from this test run"))
struct FBIWiringTests {
    /// Each Year 1 and 2 activity hands its finished question to the round, first thing, when it's in Mixed 10, and
    /// otherwise asks its next question as it always has.
    @Test(arguments: FBISource.views)
    func activitiesHandTheirQuestionToTheRound(view: String) throws {
        let body = try FBISource.topLevel("struct \(view): View {", in: FBISource.file("ContentView.swift"))
        #expect(body.contains("    @Environment(\\.mixedQuestion) private var mixedQuestion\n"))
        #expect(FBISource.count("mixedQuestion", in: body) == 4)
        #expect(body.contains(FBISource.hook))
        #expect(FBISource.count("private func resetQuestion() {", in: body) == 1)
        #expect(FBISource.count("progress.reset()", in: body) == 1)
    }

    /// No other activity knows about Mixed 10.
    @Test func onlyYearsOneAndTwo() throws {
        let source = try FBISource.file("ContentView.swift")
        #expect(FBISource.count("@Environment(\\.mixedQuestion)", in: source) == FBISource.views.count + 1,
                "the six activities and QuestionLayout")
        #expect(FBISource.count("mixedQuestion.finish(progress.answeredCorrectly)", in: source) == FBISource.views.count)
    }

    /// The Mixed 10 card is the last on the Year 1 and Year 2 menus, and only theirs.
    @Test func theYearMenusHaveTheCard() throws {
        let menu = try FBISource.topLevel("struct YearMenu: View {", in: FBISource.file("ContentView.swift"))
        #expect(menu.contains("if MixedRound.years.contains(year) {"))
        #expect(menu.contains("MenuCardButton(screen: .mixed(year: year), title: \"Mixed 10\","))
        #expect(menu.contains("subtitle: MixedRound.summary(startingOut: year == 1 && startingOut.isOn),"))
        #expect(FBISource.count("MenuCardButton(", in: menu) == 2)
        let cards = try #require(menu.range(of: "ForEach(Activity.activities(inYear: year)"))
        let mixed = try #require(menu.range(of: "MenuCardButton(screen: .mixed(year: year)"))
        #expect(cards.lowerBound < mixed.lowerBound)
    }

    /// Mixed 10 is a screen of its own, and each question is the activity's own screen, the one its card opens.
    @Test func theScreens() throws {
        let source = try FBISource.file("ContentView.swift")
        #expect(source.contains("    case mixed(year: Int)\n"))
        #expect(source.contains("case .mixed(let year):\n"))
        #expect(source.contains("MixedTenView(year: year)"))
        #expect(source.contains("ActivityScreen(activity: activity)"))
        let screen = try FBISource.topLevel("struct ActivityScreen: View {", in: source)
        for activity in Activity.allCases {
            #expect(FBISource.count("case .\(activity.rawValue):", in: screen) == 1, "\(activity)")
        }
        #expect(FBISource.count("case .", in: screen) == Activity.allCases.count)
        #expect(!source.contains("func activityView("))
    }

    /// While Mixed 10 asks a question, its number is under the header, above the question.
    @Test func theQuestionNumberIsUnderTheHeader() throws {
        let layout = try FBISource.topLevel("struct QuestionLayout<Content: View>: View {", in: FBISource.file("ContentView.swift"))
        #expect(layout.contains("@Environment(\\.mixedQuestion) private var mixedQuestion"))
        let header = try #require(layout.range(of: "NavigationBar(Back: true, Points: true"))
        let heading = try #require(layout.range(of: "if let mixedQuestion {\n                MixedQuestionHeading(question: mixedQuestion)\n            }"))
        let question = try #require(layout.range(of: "GeometryReader { space in"))
        #expect(header.lowerBound < heading.lowerBound && heading.lowerBound < question.lowerBound)
    }

    /// Where an ad can appear is unchanged, nothing is saved, and the questions are the activities' own.
    @Test func mixedTenAddsNoAdsStorageOrQuestions() throws {
        let file = try FBISource.file("MixedTen.swift")
        for absent in [".questionScreen()", ".adBreakPoint()", "AdManager", "StartingOut", "UserDefaults", "AppStorage",
                       "SceneStorage", "saveData", "gameData.points", "totalQuestionsAnswered", "Timer", "random(startingOut",
                       "Question.random("] {
            #expect(!file.contains(absent), "\(absent)")
        }
        // The six activities are still the only question screens, and the menus the only places an ad can appear.
        let source = try FBISource.file("ContentView.swift")
        #expect(FBISource.count(".questionScreen()", in: source) == 18)
    }

    /// A save is the same keys as before: Mixed 10 adds nothing to it.
    @Test func theSaveHasTheSameKeys() throws {
        let suite = "MathsQuestTests.FBI.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let gameData = GameData(defaults: defaults)
        gameData.points = 7
        gameData.saveData()
        #expect(Set(defaults.persistentDomain(forName: suite)?.keys.map { $0 } ?? []) == ["GameSettings"])
        let data = try #require(defaults.data(forKey: "GameSettings"))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(json.keys) == ["points", "totalQuestionsAnswered", "sfxvolume", "username", "backgroundColourHex",
                                   "backgroundOpacity", "unlockedColours", "adsRemoved"])
    }
}
