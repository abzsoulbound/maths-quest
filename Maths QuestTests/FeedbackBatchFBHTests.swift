//
//  FeedbackBatchFBHTests.swift
//  Maths QuestTests
//
//  User feedback, batch FB-H: Starting Out, an easier Year 1 for children who are just starting.
//  - A switch at the top of the Year 1 menu, off whenever the app opens and never saved.
//  - While it's on, Counting stays within 20 (sequences start from 0 to 11), Addition adds up to 10 or less (the 64
//    number bonds to 10 from the usual numbers), and Subtraction takes away from 5 or less (21 questions).
//  - Every Starting Out question is one the usual questions could also ask.
//  - With it off, the questions are drawn exactly as before: the same draws from the same generator give the same
//    questions as the code they replaced (58dca3f), copied below as `Before`.
//  - The marking, points, sounds and Skip are the views' own, unchanged, and the saved game is the same.
//
//  The Starting Out questions are listed here independently, by their own loops, and every one is checked.
//

import Foundation
import Testing
@testable import Maths_Quest

// MARK: - The code the questions replaced

/// How the Year 1 views drew their questions at 58dca3f, copied as it was, with the generator passed in instead of the
/// system's. Counting already had its own question type; Addition and Subtraction drew in the view.
private enum Before {
    static func counting(using generator: inout SeededGenerator) -> (start: Int, missingIndex: Int) {
        // Year1CountingQuestion.random(using:): starts 0...(100 - 10 + 1), then the missing place.
        let start = Int.random(in: 0...91, using: &generator)
        let missingIndex = Int.random(in: 0..<10, using: &generator)
        return (start, missingIndex)
    }

    static func addition(using generator: inout SeededGenerator) -> (first: Int, second: Int) {
        // @State private var randomnumber1 = Int.random(in: 0..<10), then randomnumber2, and the same in resetQuestion().
        let randomnumber1 = Int.random(in: 0..<10, using: &generator)
        let randomnumber2 = Int.random(in: 0..<10, using: &generator)
        return (randomnumber1, randomnumber2)
    }

    static func subtraction(using generator: inout SeededGenerator) -> (first: Int, second: Int) {
        var randomnumber1 = Int.random(in: 0..<10, using: &generator)
        var randomnumber2 = Int.random(in: 0..<10, using: &generator)
        var randomnumber3 = 0
        // numberadjustment(), from .onAppear and at the end of resetQuestion().
        if randomnumber2 > randomnumber1 {
            randomnumber3 = randomnumber1
            randomnumber1 = randomnumber2
            randomnumber2 = randomnumber3
        } else {
            randomnumber3 = 0
        }
        _ = randomnumber3
        return (randomnumber1, randomnumber2)
    }
}

// MARK: - The Starting Out questions, listed independently

private enum Expected {
    struct Pair: Hashable {
        var first: Int
        var second: Int
    }

    /// Counting: ten numbers in a row, none above 20, with any one missing.
    static let counting: Set<Pair> = {
        var questions = Set<Pair>()
        for start in 0...20 where start + 9 <= 20 {
            for missing in 0...9 {
                questions.insert(Pair(first: start, second: missing))
            }
        }
        return questions
    }()

    /// Addition: two of the usual numbers (0 to 9) whose total is 10 or less, in either order.
    static let addition: Set<Pair> = {
        var questions = Set<Pair>()
        for total in 0...10 {
            for first in 0...total where first <= 9 && total - first <= 9 {
                questions.insert(Pair(first: first, second: total - first))
            }
        }
        return questions
    }()

    /// Subtraction: a number from 0 to 5 take away a number no bigger than it.
    static let subtraction: Set<Pair> = {
        var questions = Set<Pair>()
        for answer in 0...5 {
            for second in 0...5 where answer + second <= 5 {
                questions.insert(Pair(first: answer + second, second: second))
            }
        }
        return questions
    }()
}

/// How Year1AdditionView and Year1SubtractionView mark a typed answer (`checkAnswer()`; the source test below checks
/// the views still do this): a blank answer is asked for, a whole number equal to the answer is right, anything else
/// is wrong.
private func mark(_ text: String, answer: Int) -> Year1CountingQuestion.Outcome {
    guard !TypedAnswer.isBlank(text) else { return .unanswered }
    if let answerInt = TypedAnswer.wholeNumber(text), answerInt == answer {
        return .correct
    }
    return .incorrect
}

/// What a child might type for `answer`: right ones, and wrong ones near it.
private func rightSpellings(of answer: Int) -> [String] {
    ["\(answer)", " \(answer) ", "0\(answer)", "\(answer)\n"]
}

private func wrongSpellings(of answer: Int) -> [String] {
    var wrong = (0...20).filter { $0 != answer }.map(String.init)
    wrong += ["-\(answer)", "\(answer).5", "\(answer) 1", "\(answer)a", "ten", "99999999999999999999"]
    // A 0 typed after the answer makes it ten times bigger, except after 0: "00" is 0, and right, as "07" is 7.
    if answer != 0 {
        wrong.append("\(answer)0")
    }
    return wrong
}

// MARK: - Counting

struct FBHCountingTests {
    @Test func startingOutStaysWithinTwenty() {
        #expect(Year1CountingQuestion.startingOutLargestNumber == 20)
        #expect(Year1CountingQuestion.startingOutStarts == 0...11)
        #expect(Year1CountingQuestion.starts.contains(Year1CountingQuestion.startingOutStarts.lowerBound))
        #expect(Year1CountingQuestion.starts.contains(Year1CountingQuestion.startingOutStarts.upperBound))
    }

    /// All 120 Starting Out questions, each marked with every number up to 20 and other answers.
    @Test func everyStartingOutQuestionIsSmallAndMarkedRight() {
        var listed = Set<Expected.Pair>()
        for start in Year1CountingQuestion.startingOutStarts {
            for missingIndex in 0..<Year1CountingQuestion.length {
                let question = Year1CountingQuestion(start: start, missingIndex: missingIndex)
                listed.insert(Expected.Pair(first: start, second: missingIndex))
                #expect(question.numbers.count == 10)
                #expect(question.numbers == Array(start...start + 9))
                #expect(question.numbers.allSatisfy { (0...20).contains($0) })
                #expect(question.missingNumber == question.numbers[missingIndex])
                for right in rightSpellings(of: question.missingNumber) {
                    #expect(question.evaluate(right) == .correct, "\(start) \(missingIndex) \(right)")
                }
                for wrong in wrongSpellings(of: question.missingNumber) {
                    #expect(question.evaluate(wrong) == .incorrect, "\(start) \(missingIndex) \(wrong)")
                }
                for blank in ["", " ", "\n"] {
                    #expect(question.evaluate(blank) == .unanswered)
                }
            }
        }
        #expect(listed == Expected.counting)
        #expect(listed.count == 120)
    }

    /// Only the 120 Starting Out questions are drawn, each about equally often, so every number from 0 to 20 is shown
    /// and asked for.
    @Test func startingOutDrawsEveryQuestionAndNoOther() {
        var generator = SeededGenerator(seed: 0xFB_8001)
        var drawn = [Expected.Pair: Int]()
        var shown = Set<Int>()
        var missing = Set<Int>()
        for _ in 0..<120_000 {
            let question = Year1CountingQuestion.random(startingOut: true, using: &generator)
            drawn[Expected.Pair(first: question.start, second: question.missingIndex), default: 0] += 1
            shown.formUnion(question.numbers)
            missing.insert(question.missingNumber)
        }
        #expect(Set(drawn.keys) == Expected.counting)
        #expect(drawn.values.allSatisfy { (850..<1_150).contains($0) }, "about 1,000 each")
        #expect(shown == Set(0...20))
        #expect(missing == Set(0...20))
    }

    @Test func randomWithoutAGeneratorIsStartingOutToo() {
        for _ in 0..<2_000 {
            let question = Year1CountingQuestion.random(startingOut: true)
            #expect(Expected.counting.contains(Expected.Pair(first: question.start, second: question.missingIndex)))
        }
    }

    /// With the switch off, the same draws as before give the same questions.
    @Test func usualQuestionsAreUnchanged() {
        var before = SeededGenerator(seed: 0xFB_8002)
        var now = SeededGenerator(seed: 0xFB_8002)
        var nowByDefault = SeededGenerator(seed: 0xFB_8002)
        for _ in 0..<1_000 {
            let old = Before.counting(using: &before)
            let new = Year1CountingQuestion.random(startingOut: false, using: &now)
            let byDefault = Year1CountingQuestion.random(using: &nowByDefault)
            #expect(new == Year1CountingQuestion(start: old.start, missingIndex: old.missingIndex))
            #expect(byDefault == new)
        }
        #expect(Year1CountingQuestion.starts == 0...91)
    }
}

// MARK: - Addition

struct FBHAdditionTests {
    @Test func startingOutQuestionsAreTheNumberBondsToTen() {
        #expect(Year1AdditionQuestion.startingOutLargestTotal == 10)
        #expect(Year1AdditionQuestion.numbers == 0..<10)
        let listed = Year1AdditionQuestion.startingOutQuestions
        #expect(listed.count == 64)
        #expect(Set(listed.map { Expected.Pair(first: $0.first, second: $0.second) }).count == 64, "no repeats")
        #expect(Set(listed.map { Expected.Pair(first: $0.first, second: $0.second) }) == Expected.addition)
    }

    /// All 64 Starting Out questions: totals 0 to 10, from the usual numbers, marked right.
    @Test func everyStartingOutQuestionIsSmallAndMarkedRight() {
        var totals = Set<Int>()
        for question in Year1AdditionQuestion.startingOutQuestions {
            #expect(Year1AdditionQuestion.numbers.contains(question.first))
            #expect(Year1AdditionQuestion.numbers.contains(question.second))
            #expect(question.answer == question.first + question.second)
            #expect((0...10).contains(question.answer))
            totals.insert(question.answer)
            for right in rightSpellings(of: question.answer) {
                #expect(mark(right, answer: question.answer) == .correct, "\(question) \(right)")
            }
            for wrong in wrongSpellings(of: question.answer) {
                #expect(mark(wrong, answer: question.answer) == .incorrect, "\(question) \(wrong)")
            }
            for blank in ["", " ", "\n"] {
                #expect(mark(blank, answer: question.answer) == .unanswered)
            }
        }
        #expect(totals == Set(0...10))
        // Every pair of usual numbers that adds up to 10 or less is there, and no other.
        for first in 0..<10 {
            for second in 0..<10 {
                let isListed = Year1AdditionQuestion.startingOutQuestions
                    .contains(Year1AdditionQuestion(first: first, second: second))
                #expect(isListed == (first + second <= 10), "\(first) + \(second)")
            }
        }
    }

    @Test func startingOutDrawsEveryQuestionAndNoOther() {
        var generator = SeededGenerator(seed: 0xFB_8003)
        var drawn = [Expected.Pair: Int]()
        for _ in 0..<64_000 {
            let question = Year1AdditionQuestion.random(startingOut: true, using: &generator)
            drawn[Expected.Pair(first: question.first, second: question.second), default: 0] += 1
        }
        #expect(Set(drawn.keys) == Expected.addition)
        #expect(drawn.values.allSatisfy { (850..<1_150).contains($0) }, "about 1,000 each")
        for _ in 0..<2_000 {
            let question = Year1AdditionQuestion.random(startingOut: true)
            #expect(Expected.addition.contains(Expected.Pair(first: question.first, second: question.second)))
        }
    }

    @Test func usualQuestionsAreUnchanged() {
        var before = SeededGenerator(seed: 0xFB_8004)
        var now = SeededGenerator(seed: 0xFB_8004)
        var nowByDefault = SeededGenerator(seed: 0xFB_8004)
        for _ in 0..<1_000 {
            let old = Before.addition(using: &before)
            let new = Year1AdditionQuestion.random(startingOut: false, using: &now)
            #expect(new == Year1AdditionQuestion(first: old.first, second: old.second))
            #expect(new.answer == old.first + old.second)
            #expect(Year1AdditionQuestion.random(using: &nowByDefault) == new)
        }
        // And all 100 usual questions are still asked.
        var generator = SeededGenerator(seed: 0xFB_8005)
        var usual = Set<Expected.Pair>()
        for _ in 0..<20_000 {
            let question = Year1AdditionQuestion.random(using: &generator)
            usual.insert(Expected.Pair(first: question.first, second: question.second))
        }
        #expect(usual.count == 100)
    }
}

// MARK: - Subtraction

struct FBHSubtractionTests {
    @Test func startingOutQuestionsAreTheFactsWithinFive() {
        #expect(Year1SubtractionQuestion.startingOutNumbers == 0...5)
        #expect(Year1SubtractionQuestion.numbers == 0..<10)
        let listed = Year1SubtractionQuestion.startingOutQuestions
        #expect(listed.count == 21)
        #expect(Set(listed.map { Expected.Pair(first: $0.first, second: $0.second) }).count == 21, "no repeats")
        #expect(Set(listed.map { Expected.Pair(first: $0.first, second: $0.second) }) == Expected.subtraction)
    }

    /// All 21 Starting Out questions: from 5 or less, never below 0, marked right.
    @Test func everyStartingOutQuestionIsSmallAndMarkedRight() {
        var answers = Set<Int>()
        for question in Year1SubtractionQuestion.startingOutQuestions {
            #expect((0...5).contains(question.first))
            #expect((0...question.first).contains(question.second))
            #expect(question.answer == question.first - question.second)
            #expect((0...5).contains(question.answer))
            // One the usual questions could ask.
            #expect(Year1SubtractionQuestion.numbers.contains(question.first))
            #expect(Year1SubtractionQuestion.numbers.contains(question.second))
            answers.insert(question.answer)
            for right in rightSpellings(of: question.answer) {
                #expect(mark(right, answer: question.answer) == .correct, "\(question) \(right)")
            }
            for wrong in wrongSpellings(of: question.answer) {
                #expect(mark(wrong, answer: question.answer) == .incorrect, "\(question) \(wrong)")
            }
            for blank in ["", " ", "\n"] {
                #expect(mark(blank, answer: question.answer) == .unanswered)
            }
        }
        #expect(answers == Set(0...5))
    }

    /// Drawn as the usual questions are, two numbers with the larger first, but from 0 to 5: a question such as 3 - 3
    /// comes up half as often as 3 - 1, which comes from two draws.
    @Test func startingOutDrawsEveryQuestionAndNoOther() {
        var generator = SeededGenerator(seed: 0xFB_8006)
        var drawn = [Expected.Pair: Int]()
        for _ in 0..<36_000 {
            let question = Year1SubtractionQuestion.random(startingOut: true, using: &generator)
            drawn[Expected.Pair(first: question.first, second: question.second), default: 0] += 1
        }
        #expect(Set(drawn.keys) == Expected.subtraction)
        for (pair, count) in drawn {
            let expected = pair.first == pair.second ? 1_000 : 2_000
            #expect(abs(count - expected) < expected * 15 / 100, "\(pair): \(count)")
        }
        for _ in 0..<2_000 {
            let question = Year1SubtractionQuestion.random(startingOut: true)
            #expect(Expected.subtraction.contains(Expected.Pair(first: question.first, second: question.second)))
        }
    }

    @Test func usualQuestionsAreUnchanged() {
        var before = SeededGenerator(seed: 0xFB_8007)
        var now = SeededGenerator(seed: 0xFB_8007)
        var nowByDefault = SeededGenerator(seed: 0xFB_8007)
        for _ in 0..<1_000 {
            let old = Before.subtraction(using: &before)
            let new = Year1SubtractionQuestion.random(startingOut: false, using: &now)
            #expect(new == Year1SubtractionQuestion(first: old.first, second: old.second))
            #expect(new.answer == old.first - old.second)
            #expect(new.answer >= 0)
            #expect(Year1SubtractionQuestion.random(using: &nowByDefault) == new)
        }
        // And all 55 usual questions are still asked.
        var generator = SeededGenerator(seed: 0xFB_8008)
        var usual = Set<Expected.Pair>()
        for _ in 0..<20_000 {
            let question = Year1SubtractionQuestion.random(using: &generator)
            usual.insert(Expected.Pair(first: question.first, second: question.second))
        }
        #expect(usual.count == 55)
    }
}

// MARK: - The switch, the views and the saved game

private enum FBHSource {
    static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("Maths Quest")

    static var isAvailable: Bool {
        FileManager.default.fileExists(atPath: folder.appendingPathComponent("ContentView.swift").path)
    }

    static func contentView() throws -> String {
        try String(contentsOf: folder.appendingPathComponent("ContentView.swift"), encoding: .utf8)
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
}

@Suite(.enabled(if: FBHSource.isAvailable, "ContentView.swift isn't reachable from this test run"))
struct FBHWiringTests {
    @Test func startingOutIsOffUntilTurnedOn() {
        #expect(StartingOut().isOn == false)
        #expect(StartingOut.summary.contains("20"))
        #expect(StartingOut.summary.contains("10"))
        #expect(StartingOut.summary.contains("5"))
    }

    /// Each Year 1 activity asks Starting Out for its first question and every later one, and marks against the
    /// question's own answer.
    @Test(arguments: [("Year1CountingView", "Year1CountingQuestion", "current"),
                      ("Year1AdditionView", "Year1AdditionQuestion", "question"),
                      ("Year1SubtractionView", "Year1SubtractionQuestion", "question")])
    func activitiesUseStartingOut(view: String, question: String, state: String) throws {
        let body = try FBHSource.topLevel("struct \(view): View {", in: FBHSource.contentView())
        let draw = "\(question).random(startingOut: StartingOut.shared.isOn)"
        #expect(body.contains("@State private var \(state) = \(draw)"))
        #expect(body.contains("        \(state) = \(draw)\n"), "in resetQuestion()")
        #expect(FBHSource.count(".random(", in: body) == 2)
        #expect(!body.contains("Int.random("))
        if view != "Year1CountingView" {
            #expect(body.contains("if let answerInt = TypedAnswer.wholeNumber(answerString), answerInt == question.answer {"))
            #expect(!body.contains("randomnumber"))
        }
    }

    /// Only Year 1's menu has the switch, under the title, with a name, a hint and an identifier for VoiceOver and the
    /// UI tests.
    @Test func onlyYearOneHasTheSwitch() throws {
        let source = try FBHSource.contentView()
        let menu = try FBHSource.topLevel("struct YearMenu: View {", in: source)
        #expect(menu.contains("if year == 1 {\n                            StartingOutSwitch()\n                        }"))
        #expect(FBHSource.count("StartingOutSwitch()", in: source) == 1)
        let toggle = try FBHSource.topLevel("struct StartingOutSwitch: View {", in: source)
        #expect(toggle.contains("Toggle(isOn: $startingOut.isOn)"))
        #expect(toggle.contains(".accessibilityLabel(\"Starting out\")"))
        #expect(toggle.contains(".accessibilityHint(StartingOut.summary)"))
        #expect(toggle.contains(".accessibilityIdentifier(\"StartingOutSwitch\")"))
        #expect(toggle.contains("Text(StartingOut.summary)"))
    }

    /// Starting Out is kept only in memory: nothing about it is saved, and only the Year 1 menu and activities use it.
    @Test func startingOutIsNeverSaved() throws {
        let source = try FBHSource.contentView()
        let type = try FBHSource.topLevel("final class StartingOut: ObservableObject {", in: source)
        for storage in ["UserDefaults", "AppStorage", "SceneStorage", "Keychain", "FileManager", "save"] {
            #expect(!type.contains(storage), "\(storage)")
        }
        for saved in ["class GameData: ObservableObject {", "struct GameSettings: Codable, Equatable {",
                      "extension GameSettings {", "func saveSettings(", "func loadSettings("] {
            let declaration = try FBHSource.topLevel(saved, in: source)
            #expect(!declaration.contains("StartingOut"), "\(saved)")
            #expect(!declaration.localizedCaseInsensitiveContains("startingOut"), "\(saved)")
        }
        // Used by the switch and the three Year 1 activities only.
        let files = try FileManager.default.contentsOfDirectory(at: FBHSource.folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "swift" }
        for file in files where file.lastPathComponent != "ContentView.swift" {
            #expect(!(try String(contentsOf: file, encoding: .utf8)).contains("StartingOut"), "\(file.lastPathComponent)")
        }
        #expect(FBHSource.count("StartingOut.shared", in: source) == 8,
                "the switch, the year menu's cards, and two draws in each activity")
    }

    /// The year menu watches Starting Out, so Year 1's cards change their words as soon as it's turned on or off, and
    /// only Year 1's cards do.
    @Test func yearOneCardsFollowTheSwitch() throws {
        let menu = try FBHSource.topLevel("struct YearMenu: View {", in: FBHSource.contentView())
        #expect(menu.contains("@ObservedObject private var startingOut = StartingOut.shared"))
        #expect(menu.contains("subtitle: activity.summary(startingOut: year == 1 && startingOut.isOn),"))
        #expect(!menu.contains("subtitle: activity.summary,"))
        // FB-I added the Mixed 10 card, which follows the switch in the same way.
        #expect(FBHSource.count("MenuCardButton(", in: menu) == 2)
    }

    /// A save is the same keys as before: Starting Out adds nothing to it.
    @Test func theSaveHasTheSameKeys() throws {
        let suite = "MathsQuestTests.FBH.\(UUID().uuidString)"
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

/// The words under the activities' names on the Year 1 menu. With Starting Out on, they give the smaller numbers its
/// questions use; with it off, they're the words the cards have always had. Activities in Years 2 to 6 keep their words
/// either way.
struct FBHCardWordsTests {
    static let usual: [Activity: String] = [.counting: "Find the missing number", .addition: "Add two numbers up to 9",
                                            .subtraction: "Take away numbers up to 9"]
    static let startingOut: [Activity: String] = [.counting: "Find the missing number up to 20",
                                                  .addition: "Add two numbers, up to 10 in all",
                                                  .subtraction: "Take away numbers up to 5"]

    @Test func offEveryCardSaysWhatItAlwaysSaid() {
        for activity in Activity.allCases {
            #expect(activity.summary(startingOut: false) == activity.summary, "\(activity)")
        }
        #expect(Activity.activities(inYear: 1) == [.counting, .addition, .subtraction])
        for (activity, words) in Self.usual {
            #expect(activity.summary == words, "\(activity)")
            #expect(activity.summary(startingOut: false) == words, "\(activity)")
        }
    }

    @Test func onTheYearOneCardsGiveTheSmallerNumbers() {
        for (activity, words) in Self.startingOut {
            #expect(activity.summary(startingOut: true) == words, "\(activity)")
            #expect(words != activity.summary, "\(activity)")
            // One line on a card on the smallest iPhone at the usual text size, like every activity's usual words.
            #expect(words.count <= 32, "\(words)")
        }
        // The cards can still be told apart, from each other and from every other activity.
        let all = Activity.allCases.map(\.summary) + Self.startingOut.values
        #expect(Set(all).count == all.count)
    }

    /// The number in each card's words is the largest that activity's Starting Out questions use.
    @Test func theWordsMatchTheQuestions() {
        let counting = Year1CountingQuestion.startingOutStarts.upperBound + Year1CountingQuestion.length - 1
        #expect(counting == 20)
        #expect(Activity.counting.summary(startingOut: true).hasSuffix(" up to \(counting)"))

        let total = Year1AdditionQuestion.startingOutQuestions.map(\.answer).max()
        #expect(total == 10)
        #expect(Activity.addition.summary(startingOut: true).hasSuffix(" up to \(total ?? -1) in all"))

        let takenFrom = Year1SubtractionQuestion.startingOutQuestions.map(\.first).max()
        #expect(takenFrom == 5)
        #expect(Activity.subtraction.summary(startingOut: true).hasSuffix(" up to \(takenFrom ?? -1)"))
    }

    @Test func yearsTwoToSixKeepTheirWords() {
        for year in 2...6 {
            for activity in Activity.activities(inYear: year) {
                #expect(activity.summary(startingOut: true) == activity.summary, "\(activity)")
            }
        }
    }
}
