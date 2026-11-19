//
//  FeedbackBatchFBIUITests.swift
//  Maths QuestUITests
//

import XCTest

/// User feedback, batch FB-I, as a player sees it: Mixed 10, ten questions in a row from a year's three activities.
///
/// - It's the last card on the Year 1 and Year 2 menus, and no other year's. Its words say "10 questions from all
///   three", or, in Year 1 while Starting out is on, "10 questions, smaller numbers".
/// - Each question is the activity's own, under "Question 3 of 10", with the same home, points and settings, and the
///   same marking, sounds, points and Skip. Home leaves the round.
/// - Each activity asks three or four of the ten. A right answer scores one point and counts, even after a wrong one;
///   a skipped question doesn't. At the end: "You got 8 out of 10!", and Play again starts another round.
/// - While Starting out is on, the Year 1 questions are its smaller ones.
/// - On the smallest iPhone at the largest text size the card can be scrolled to, opened and played to the end, and
///   the score and Play again fit on the screen.
///
/// `FBIRoundTests` checks the rounds over thousands of seeds and every score; these tests check what a player sees.
/// Each test starts from a freshly launched app and reaches its last menu well inside three minutes, so the menu's
/// advert, which can come three minutes after launch, never gets in the way.
@MainActor
final class FeedbackBatchFBIUITests: FeedbackBatchUITestCase {

    static let usualWords = "10 questions from all three"
    static let startingOutWords = "10 questions, smaller numbers"

    var mixedTen: XCUIElement { button("Mixed 10") }
    var questionNumber: XCUIElement { app.staticTexts["MixedTenQuestionNumber"].firstMatch }
    var score: XCUIElement { app.staticTexts["MixedTenScore"].firstMatch }
    var playAgain: XCUIElement { app.buttons["MixedTenPlayAgain"].firstMatch }
    var startingOutSwitch: XCUIElement { app.switches["StartingOutSwitch"].firstMatch }

    // MARK: - The card

    /// The card is last on the Year 1 and Year 2 menus, says what it is, and isn't on any other year's menu.
    func testMixedTenIsOnYearsOneAndTwoOnly() throws {
        continueAfterFailure = true
        launchApp()
        for year in 1...2 {
            openYear(year)
            let card = mixedTen
            XCTAssertTrue(card.waitForExistence(timeout: 5), "Year \(year) has no Mixed 10.")
            XCTAssertEqual(card.value as? String, Self.usualWords, "Year \(year): Mixed 10's words.")
            let activities = Self.activities[year] ?? []
            let last = button(activities.last ?? "")
            XCTAssertGreaterThanOrEqual(card.frame.minY, last.frame.maxY - 0.5,
                                        "Year \(year): Mixed 10 \(card.frame) isn't below \(last.label) \(last.frame).")
            assertNoOverlap(activities.map { (name: $0, frame: button($0).frame) } + [(name: "Mixed 10", frame: card.frame)])
            assertEveryButtonHasASpokenName(on: "Year \(year)")
            attachScreenshot("Year \(year) with Mixed 10")
            goHome()
        }
        for year in 3...6 {
            openYear(year)
            XCTAssertFalse(mixedTen.exists, "Year \(year) has Mixed 10.")
            goHome()
        }
    }

    /// It opens on question 1, under the same header as every activity, and Home leaves it.
    func testMixedTenOpensUnderTheUsualHeader() throws {
        continueAfterFailure = true
        launchApp()
        for year in 1...2 {
            openYear(year)
            let homeOnTheMenu = homeButton.frame
            openMixedTen()
            XCTAssertEqual(questionNumber.label, "Question 1 of 10")
            XCTAssertTrue(anyEnterButton.waitForExistence(timeout: 5), "Year \(year) Mixed 10 has no question.")
            assertNavigationControl(homeButton, named: "Home", on: "Year \(year) Mixed 10")
            assertNavigationControl(settingsButton, named: "Settings", on: "Year \(year) Mixed 10")
            XCTAssertEqual(homeButton.frame.midX, homeOnTheMenu.midX, accuracy: 2, "Home isn't where the menu's is.")
            XCTAssertTrue(pointsLabel.exists, "Mixed 10 doesn't show the points.")
            assertEveryButtonHasASpokenName(on: "Year \(year) Mixed 10")
            let headerBottom = max(homeButton.frame.maxY, pointsLabel.frame.maxY, settingsButton.frame.maxY)
            XCTAssertGreaterThanOrEqual(questionNumber.frame.minY, headerBottom - 0.5,
                                        "The question number \(questionNumber.frame) isn't under the header.")
            attachScreenshot("Year \(year) Mixed 10, question 1")
            goHome()
        }
    }

    // MARK: - Playing a round

    /// Ten right answers in Year 1: each scores one point, each activity asks three or four, and the end says 10 out of
    /// 10. Play again starts another round without changing the points.
    func testAYearOneRoundOfRightAnswers() throws {
        try playRound(year: 1, startingOut: false)
    }

    /// The same in Year 2, with each Shapes question asking how many sides a square has.
    func testAYearTwoRoundOfRightAnswers() throws {
        extraLaunchArguments = [Self.shapesQuestionArgument, "sides:square"]
        try playRound(year: 2, startingOut: false)
    }

    /// With Starting out on, Year 1's questions are its smaller ones.
    func testAYearOneRoundWithStartingOut() throws {
        try playRound(year: 1, startingOut: true)
    }

    /// A wrong answer and then the right one still counts and scores. Two wrong answers bring Skip, which needs the
    /// rewarded test ad, scores nothing and doesn't count; the round moves on to the next question.
    func testAWrongAnswerFirstCountsAndASkippedQuestionDoesNot() throws {
        launchApp()
        openYear(1)
        let start = currentPoints()
        openMixedTen()

        var points = start
        for number in 1...10 {
            waitForQuestion(number)
            let (activity, right) = readYearOneQuestion(startingOut: false)
            if number == 1 {
                answer("\(right + 1)", expecting: .incorrect)
                assertPoints(points)
                XCTAssertEqual(questionNumber.label, "Question 1 of 10", "A wrong answer moved the round on.")
                answer("\(right)", expecting: .correct)
                points += 1
            } else if number == 2 {
                // Two wrong answers, each one more than the right answer, so neither can be right by chance.
                answer("\(right + 1)", expecting: .incorrect)
                XCTAssertFalse(skipButton.exists, "Skip appeared after one wrong answer.")
                pressEnter(expecting: .incorrect)
                XCTAssertTrue(skipButton.waitForExistence(timeout: 5), "Skip didn't appear after two wrong answers.")
                assertPoints(points)
                try tapSkipUntilAdIsOffered()
                tap(app.alerts["Skip this question?"].buttons["Watch ad"])
                closeRewardedTestAd()
                print("FBI|skip|question 2 \(activity) skipped")
            } else {
                answer("\(right)", expecting: .correct)
                points += 1
            }
            assertPoints(points)
        }
        XCTAssertTrue(score.waitForExistence(timeout: 5), "No score after ten questions.")
        XCTAssertEqual(score.label, "You got 9 out of 10!")
        assertPoints(start + 9)
        attachScreenshot("Mixed 10, 9 out of 10")
    }

    // MARK: - The largest text size

    /// On the smallest iPhone at the largest text size, Mixed 10 is below the activities, so it's scrolled to, opened
    /// and played to the end, and the score and Play again are wholly on the screen and can be tapped.
    func testMixedTenAtTheLargestTextSize() throws {
        extraLaunchArguments = Self.largestText
        launchApp()
        openYear(1)
        let (onFirstScreen, drags) = scrollMenuUntilShown(mixedTen)
        print("FBI|largest text|Mixed 10 on the first screen \(onFirstScreen)|drags \(drags)|card \(mixedTen.frame)")
        attachScreenshot("Year 1, largest text, scrolled to Mixed 10")
        XCTAssertTrue(mixedTen.isHittable, "Mixed 10 can't be tapped after scrolling to it.")
        let start = currentPoints()
        openMixedTen()
        for number in 1...10 {
            waitForQuestion(number)
            let window = windowFrame
            XCTAssertGreaterThanOrEqual(questionNumber.frame.minX, window.minX - 0.5)
            XCTAssertLessThanOrEqual(questionNumber.frame.maxX, window.maxX + 0.5)
            if number == 1 {
                attachScreenshot("Mixed 10, largest text, question 1")
            }
            let (_, right) = readYearOneQuestion(startingOut: false)
            answer("\(right)", expecting: .correct)
            assertPoints(start + number)
        }
        XCTAssertTrue(score.waitForExistence(timeout: 5), "No score after ten questions.")
        attachScreenshot("Mixed 10, largest text, the score")
        let area = windowFrame
        assertFullyVisible(score, "The score", within: area, tappable: false)
        assertFullyVisible(playAgain, "Play again", within: area)
        XCTAssertEqual(score.label, "You got 10 out of 10!")
        tap(playAgain)
        waitForQuestion(1)
        assertPoints(start + 10)
    }

    // MARK: - Helpers

    /// Opens Mixed 10 for `year` in a freshly launched app, answers all ten right, and checks the card's words, the
    /// points, the number of questions from each activity, the score, and Play again. It doesn't go back to a menu
    /// afterwards, as the interstitial can come at a menu three minutes after launch.
    private func playRound(year: Int, startingOut: Bool, file: StaticString = #filePath, line: UInt = #line) throws {
        launchApp(file: file, line: line)
        openYear(year, file: file, line: line)
        if year == 1 {
            setStartingOut(startingOut, file: file, line: line)
        }
        XCTAssertEqual(mixedTen.value as? String, startingOut ? Self.startingOutWords : Self.usualWords,
                       "Year \(year): Mixed 10's words with Starting out \(startingOut ? "on" : "off").",
                       file: file, line: line)
        let start = currentPoints(file: file, line: line)
        openMixedTen(file: file, line: line)

        var asked: [String] = []
        for number in 1...10 {
            waitForQuestion(number, file: file, line: line)
            let activity: String
            let right: String
            if year == 1 {
                let (name, number) = readYearOneQuestion(startingOut: startingOut, file: file, line: line)
                (activity, right) = (name, "\(number)")
            } else {
                (activity, right) = readYearTwoQuestion(file: file, line: line)
            }
            asked.append(activity)
            answer(right, expecting: .correct, file: file, line: line)
            assertPoints(start + number, file: file, line: line)
        }
        print("FBI|round|Year \(year)|Starting out \(startingOut)|\(asked.joined(separator: ", "))")
        let counts = (Self.activities[year] ?? []).map { activity in asked.filter { $0 == activity }.count }
        XCTAssertEqual(counts.sorted(), [3, 3, 4], "Year \(year): questions from each activity \(asked).", file: file, line: line)

        XCTAssertTrue(score.waitForExistence(timeout: 5), "No score after ten questions.", file: file, line: line)
        XCTAssertEqual(score.label, "You got 10 out of 10!", file: file, line: line)
        XCTAssertFalse(anyEnterButton.exists, "A question is still showing with the score.", file: file, line: line)
        assertPoints(start + 10, file: file, line: line)
        assertNavigationControl(homeButton, named: "Home", on: "Mixed 10's score", file: file, line: line)
        assertNavigationControl(settingsButton, named: "Settings", on: "Mixed 10's score", file: file, line: line)
        assertEveryButtonHasASpokenName(on: "Mixed 10's score", file: file, line: line)
        attachScreenshot("Year \(year) Mixed 10, the score")

        tap(playAgain, file: file, line: line)
        waitForQuestion(1, file: file, line: line)
        XCTAssertFalse(score.exists, "The score still showed after Play again.", file: file, line: line)
        assertPoints(start + 10, file: file, line: line)
    }

    /// Scrolls the year menu to Mixed 10, as it may be below the screen on a small iPhone, and opens it.
    private func openMixedTen(file: StaticString = #filePath, line: UInt = #line) {
        scrollMenuUntilShown(mixedTen, file: file, line: line)
        tap(mixedTen, file: file, line: line)
        XCTAssertTrue(questionNumber.waitForExistence(timeout: 10), "Mixed 10 didn't open.", file: file, line: line)
    }

    /// Waits for "Question `number` of 10" and an empty answer.
    private func waitForQuestion(_ number: Int, file: StaticString = #filePath, line: UInt = #line) {
        let wanted = "Question \(number) of 10"
        XCTAssertTrue(waitQuickly(timeout: 6) { questionNumber.exists && questionNumber.label == wanted },
                      "\(wanted) didn't appear; \(questionNumber.exists ? questionNumber.label : "no question number").",
                      file: file, line: line)
        waitForNextQuestion(file: file, line: line)
    }

    /// Which Year 1 activity is asking, from what's on the screen, and the right answer. With Starting out on, its
    /// smaller numbers are checked.
    private func readYearOneQuestion(startingOut: Bool, file: StaticString = #filePath,
                                     line: UInt = #line) -> (String, Int) {
        let counting = text("missing number")
        let addition = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ \\+ [0-9]+")).firstMatch
        let subtraction = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ minus [0-9]+")).firstMatch
        _ = waitQuickly(timeout: 5) { counting.exists || addition.exists || subtraction.exists }
        if counting.exists {
            let missing = missingCountingNumber(file: file, line: line)
            let numbers = staticTextSnapshots().compactMap { Int($0.label) }
            if startingOut {
                XCTAssertTrue((numbers + [missing]).allSatisfy { (0...20).contains($0) },
                              "Counting with Starting out goes above 20: \(numbers.sorted()).", file: file, line: line)
            }
            return ("Counting", missing)
        }
        if addition.exists {
            let (a, b) = operands(using: "+", file: file, line: line)
            if startingOut {
                XCTAssertTrue(a + b <= 10, "Addition with Starting out: \(a) + \(b).", file: file, line: line)
            }
            return ("Addition", a + b)
        }
        let (a, b) = operands(using: "minus", file: file, line: line)
        XCTAssertGreaterThanOrEqual(a, b, file: file, line: line)
        if startingOut {
            XCTAssertTrue(a <= 5, "Subtraction with Starting out: \(a) minus \(b).", file: file, line: line)
        }
        return ("Subtraction", a - b)
    }

    /// Which Year 2 activity is asking, and the right answer. Every Shapes question asks for a square's sides.
    private func readYearTwoQuestion(file: StaticString = #filePath, line: UInt = #line) -> (String, String) {
        let times = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ times [0-9]+")).firstMatch
        let divide = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "[0-9]+ ÷ [0-9]+")).firstMatch
        let shapes = text("How many straight sides does this shape have?")
        _ = waitQuickly(timeout: 5) { times.exists || divide.exists || shapes.exists }
        if times.exists {
            let (a, b) = operands(using: "times", file: file, line: line)
            return ("Multiplication", "\(a * b)")
        }
        if divide.exists {
            let (dividend, divisor) = operands(using: "÷", file: file, line: line)
            XCTAssertTrue(divisor > 0 && dividend % divisor == 0, "\(dividend) ÷ \(divisor)", file: file, line: line)
            return ("Division", "\(dividend / max(divisor, 1))")
        }
        XCTAssertTrue(shapes.exists, "No Year 2 question on screen.", file: file, line: line)
        return ("Shapes", "4")
    }

    // MARK: - Helpers from FB-H and the navigation tests, which keep theirs private

    /// Drags the year menu up until `element` is wholly on the screen below the header, and says whether it already
    /// was and how many drags it took. As `FeedbackBatchFBHUITests` does: up the left-hand edge, beside the cards.
    @discardableResult
    private func scrollMenuUntilShown(_ element: XCUIElement,
                                      file: StaticString = #filePath, line: UInt = #line) -> (Bool, Int) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) isn't on the menu.", file: file, line: line)
        let window = windowFrame
        let top = max(homeButton.frame.maxY, pointsLabel.frame.maxY, settingsButton.frame.maxY)
        func shown() -> Bool {
            let frame = element.frame
            return frame.minY >= top - 0.5 && frame.maxY <= window.maxY + 0.5
        }
        let onFirstScreen = shown()
        var drags = 0
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let x = window.minX + 8
        while !shown() && drags < 8 {
            let startY = window.maxY - 80
            let endY = max(top + 40, startY - 300)
            origin.withOffset(CGVector(dx: x, dy: startY))
                .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: x, dy: endY)),
                       withVelocity: .slow, thenHoldForDuration: 0.3)
            drags += 1
        }
        XCTAssertTrue(shown(), "\(element) isn't wholly on the screen after \(drags) drags: \(element.frame), "
                      + "header bottom \(top), window \(window).", file: file, line: line)
        return (onFirstScreen, drags)
    }

    /// Turns Starting out on or off, tapping the switch itself at the right-hand end of its card.
    private func setStartingOut(_ on: Bool, file: StaticString = #filePath, line: UInt = #line) {
        let toggle = startingOutSwitch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Year 1 has no Starting out switch.", file: file, line: line)
        let wanted = on ? "1" : "0"
        guard toggle.value as? String != wanted else { return }
        let frame = toggle.frame
        toggle.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.width - 35, dy: frame.height / 2))
            .tap()
        if !waitQuickly(timeout: 3, until: { toggle.value as? String == wanted }) {
            let inner = toggle.switches.firstMatch
            if inner.exists {
                inner.tap()
            }
        }
        XCTAssertTrue(waitQuickly(timeout: 3) { toggle.value as? String == wanted },
                      "Starting out didn't turn \(on ? "on" : "off").", file: file, line: line)
    }

    /// Home and Settings are named, at least 44 points each way, below the status bar and wholly on the screen.
    private func assertNavigationControl(_ control: XCUIElement, named name: String, on screen: String,
                                         file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(control.waitForExistence(timeout: 10), "\(screen) has no \(name) button.", file: file, line: line)
        XCTAssertEqual(control.label, name, "\(screen): VoiceOver reads the wrong name.", file: file, line: line)
        let frame = control.frame
        XCTAssertGreaterThanOrEqual(frame.width, 44, "\(screen): \(name) at \(frame) is narrower than 44 points.",
                                    file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.height, 44, "\(screen): \(name) at \(frame) is shorter than 44 points.",
                                    file: file, line: line)
        XCTAssertGreaterThanOrEqual(frame.minY, windowFrame.minY + statusBarHeight,
                                    "\(screen): \(name) at \(frame) is under the status bar.", file: file, line: line)
        assertFullyVisible(control, "\(screen): \(name)", within: windowFrame, file: file, line: line)
    }

    /// The height of the status bar, which the navigation controls must be below. iPhones with a notch or the
    /// Dynamic Island are more than twice as tall as they are wide.
    private var statusBarHeight: CGFloat {
        if UIDevice.current.userInterfaceIdiom == .pad {
            return 24
        }
        return windowFrame.height > windowFrame.width * 2 ? 44 : 20
    }

    /// Fails for a button VoiceOver would read by an SF Symbol's name, by "Drag", or by nothing.
    private func assertEveryButtonHasASpokenName(on screen: String, file: StaticString = #filePath, line: UInt = #line) {
        guard let root = try? app.snapshot() else {
            return XCTFail("\(screen): no snapshot.", file: file, line: line)
        }
        var unnamed: [String] = []
        func visit(_ element: XCUIElementSnapshot) {
            if element.elementType == .button {
                let label = element.label.trimmingCharacters(in: .whitespaces)
                if label.isEmpty || label == "Drag" || label.wholeMatch(of: #/[a-z0-9]+(\.[a-z0-9]+)+/#) != nil {
                    unnamed.append("\"\(element.label)\" (\(element.identifier)) at \(element.frame)")
                }
            }
            element.children.forEach(visit)
        }
        visit(root)
        XCTAssertTrue(unnamed.isEmpty, "\(screen): buttons without a spoken name: \(unnamed).", file: file, line: line)
    }
}
