//
//  FeedbackBatchFBHUITests.swift
//  Maths QuestUITests
//

import XCTest

/// User feedback, batch FB-H, as a player sees it: Starting Out, a switch at the top of the Year 1 menu.
///
/// - It's on Year 1's menu only, above the activities, and VoiceOver reads it as a switch called "Starting out".
/// - It's off when the app opens, stays as it was set while the app is open, and is off again after the app is closed
///   and opened.
/// - While it's on, Counting's numbers go no higher than 20, Addition adds up to 10 or less, and Subtraction takes away
///   from 5 or less. A right answer scores one point, as usual, and Skip still comes after two wrong answers and skips to
///   another small question without a point.
/// - While it's off, the usual questions come, as before: bigger numbers than Starting Out's soon turn up.
/// - While it's on, the words under the Year 1 activities give its smaller numbers; while it's off, they're the usual
///   words. Other years' cards don't change.
/// - At the largest text size it fits across the screen, above the activities, and can be turned on, and Subtraction,
///   the last card, can be scrolled to, opened and played with it on and with it off.
///
/// `FBHCountingTests`, `FBHAdditionTests` and `FBHSubtractionTests` check every Starting Out question and that the usual
/// ones are drawn exactly as before; these tests check what a player sees. Each activity is opened in a freshly launched
/// app, so the menu's advert, which can come three minutes after launch, never gets in the way.
@MainActor
final class FeedbackBatchFBHUITests: FeedbackBatchUITestCase {

    static let summary = "Smaller numbers: counting to 20, adding up to 10, taking away from 5 or less."

    /// The words under each Year 1 activity's name, which VoiceOver reads as the card's value.
    static let usualWords = ["Counting": "Find the missing number", "Addition": "Add two numbers up to 9",
                             "Subtraction": "Take away numbers up to 9"]
    static let startingOutWords = ["Counting": "Find the missing number up to 20",
                                   "Addition": "Add two numbers, up to 10 in all",
                                   "Subtraction": "Take away numbers up to 5"]

    var startingOutSwitch: XCUIElement { app.switches["StartingOutSwitch"].firstMatch }

    // MARK: - The switch

    func testStartingOutIsOnlyOnYearOneAndOffWhenTheAppOpens() throws {
        launchApp()
        openYear(1)
        let toggle = startingOutSwitch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Year 1 has no Starting out switch.")
        attachText("Year 1: the switch as XCUITest sees it", toggle.debugDescription)
        attachScreenshot("Year 1, Starting out off")
        print("FBH|switch|label \(toggle.label)|value \(String(describing: toggle.value))|enabled \(toggle.isEnabled)")
        XCTAssertEqual(toggle.label, "Starting out", "VoiceOver's name for the switch.")
        XCTAssertEqual(toggle.elementType, .switch, "VoiceOver doesn't read it as a switch.")
        XCTAssertEqual(toggle.value as? String, "0", "Starting out wasn't off when the app opened.")
        XCTAssertTrue(toggle.isEnabled && toggle.isHittable, "The switch can't be used.")

        // Under the title, above the activities, across the screen.
        let window = windowFrame
        let counting = button("Counting")
        XCTAssertLessThanOrEqual(toggle.frame.maxY, counting.frame.minY + 0.5,
                                 "The switch \(toggle.frame) isn't above Counting \(counting.frame).")
        XCTAssertGreaterThanOrEqual(toggle.frame.minX, window.minX - 0.5, "The switch starts off the screen.")
        XCTAssertLessThanOrEqual(toggle.frame.maxX, window.maxX + 0.5, "The switch runs off the screen.")
        assertNoOverlap([("The switch", toggle.frame), ("Counting", counting.frame),
                         ("Addition", button("Addition").frame), ("Subtraction", button("Subtraction").frame)])

        // On, and still on after going home and back.
        setStartingOut(true)
        attachScreenshot("Year 1, Starting out on")
        goHome()
        openYear(1)
        XCTAssertEqual(startingOutSwitch.value as? String, "1", "Starting out turned itself off on the way home and back.")

        // Not on the other years' menus.
        for year in 2...6 {
            goHome()
            openYear(year)
            XCTAssertFalse(startingOutSwitch.exists, "Year \(year) has the Starting out switch.")
            XCTAssertFalse(text("Starting out").exists, "Year \(year) mentions Starting out.")
        }

        // Off again once the app is closed and opened.
        app.terminate()
        launchApp()
        openYear(1)
        XCTAssertTrue(startingOutSwitch.waitForExistence(timeout: 10), "Year 1 has no Starting out switch after relaunch.")
        XCTAssertEqual(startingOutSwitch.value as? String, "0", "Starting out was still on after the app was reopened.")
    }

    // MARK: - The Year 1 cards

    /// The words under the Year 1 activities change as soon as Starting Out is turned on, stay changed on the way home
    /// and back, and are the usual words again as soon as it's turned off. The other years' cards keep their words.
    func testYearOneCardsDescribeStartingOutWhileItIsOn() throws {
        launchApp()
        openYear(1)
        XCTAssertTrue(startingOutSwitch.waitForExistence(timeout: 10), "Year 1 has no Starting out switch.")
        assertYearOneCards(Self.usualWords, "when the app opens, Starting out off")

        var otherYears: [String: String] = [:]
        for year in 2...6 {
            goHome()
            openYear(year)
            for activity in Self.activities[year] ?? [] {
                otherYears[activity] = button(activity).value as? String ?? "(none)"
            }
        }
        print("FBH|cards|other years, Starting out off|\(otherYears.sorted { $0.key < $1.key })")

        goHome()
        openYear(1)
        setStartingOut(true)
        assertYearOneCards(Self.startingOutWords, "just after Starting out was turned on")
        attachScreenshot("Year 1 cards, Starting out on")

        for year in 2...6 {
            goHome()
            openYear(year)
            for activity in Self.activities[year] ?? [] {
                XCTAssertEqual(button(activity).value as? String, otherYears[activity],
                               "Year \(year) \(activity)'s words changed with Starting out on.")
            }
        }

        goHome()
        openYear(1)
        XCTAssertEqual(startingOutSwitch.value as? String, "1", "Starting out turned itself off on the way home and back.")
        assertYearOneCards(Self.startingOutWords, "after going home and back with Starting out on")

        setStartingOut(false)
        assertYearOneCards(Self.usualWords, "just after Starting out was turned off")
        attachScreenshot("Year 1 cards, Starting out off again")
    }

    // MARK: - With Starting Out on

    func testStartingOutCountingStaysWithinTwenty() throws {
        let start = openWithStartingOut(true, "Counting")
        for asked in 1...4 {
            let missing = missingCountingNumber()
            let numbers = countingNumbers()
            print("FBH|on|Counting|\(numbers)|missing \(missing)")
            XCTAssertEqual(numbers.count, 9, "Counting question \(asked) doesn't show nine numbers: \(numbers).")
            XCTAssertTrue((numbers + [missing]).allSatisfy { (0...20).contains($0) },
                          "Counting question \(asked) goes above 20: \(numbers), missing \(missing).")
            answer("\(missing)", expecting: .correct)
            assertPoints(start + asked)
            waitForNextQuestion()
            assertPoints(start + asked)
        }
    }

    func testStartingOutAdditionAddsUpToTen() throws {
        let start = openWithStartingOut(true, "Addition")
        for asked in 1...4 {
            let (a, b) = operands(using: "+")
            print("FBH|on|Addition|\(a) + \(b)")
            XCTAssertTrue((0...9).contains(a) && (0...9).contains(b) && a + b <= 10,
                          "Addition question \(asked), \(a) + \(b), isn't a Starting out question.")
            answer("\(a + b)", expecting: .correct)
            assertPoints(start + asked)
            waitForNextQuestion()
            assertPoints(start + asked)
        }
    }

    func testStartingOutSubtractionTakesAwayFromFiveOrLess() throws {
        let start = openWithStartingOut(true, "Subtraction")
        for asked in 1...4 {
            let (a, b) = operands(using: "minus")
            print("FBH|on|Subtraction|\(a) - \(b)")
            XCTAssertTrue((0...5).contains(a) && (0...a).contains(b),
                          "Subtraction question \(asked), \(a) - \(b), isn't a Starting out question.")
            answer("\(a - b)", expecting: .correct)
            assertPoints(start + asked)
            waitForNextQuestion()
            assertPoints(start + asked)
        }
    }

    /// Skip still comes after two wrong answers, needs the rewarded test ad, scores nothing, and the next question is
    /// still a Starting Out one, which scores as usual.
    func testStartingOutSkipComesAfterTwoWrongAnswersAndKeepsTheSmallQuestions() throws {
        let start = openWithStartingOut(true, "Subtraction")
        let (a, b) = operands(using: "minus")
        XCTAssertTrue((0...5).contains(a) && (0...a).contains(b), "\(a) - \(b) isn't a Starting out question.")
        XCTAssertFalse(skipButton.exists, "Skip showed before any wrong answers.")
        answerWronglyTwice()
        assertPoints(start)

        try tapSkipUntilAdIsOffered()
        tap(app.alerts["Skip this question?"].buttons["Watch ad"])
        closeRewardedTestAd()

        waitForNextQuestion()
        XCTAssertTrue(skipButton.waitForNonExistence(timeout: 5), "Skip still showed on the next question.")
        assertPoints(start)

        let (c, d) = operands(using: "minus")
        print("FBH|on|Subtraction after Skip|\(a) - \(b) then \(c) - \(d)")
        XCTAssertTrue((0...5).contains(c) && (0...c).contains(d),
                      "The question after Skip, \(c) - \(d), isn't a Starting out question.")
        answer("\(c - d)", expecting: .correct)
        assertPoints(start + 1)
    }

    // MARK: - With Starting Out off

    /// The usual questions: each is answered for a point until one turns up that Starting Out would never ask. Off, the
    /// chance of not seeing one is tiny: (12/92)^15 for Counting, (64/100)^30 for Addition, (36/100)^15 for Subtraction.
    func testUsualQuestionsWithStartingOutOff() throws {
        for (activity, attempts) in [("Counting", 15), ("Addition", 30), ("Subtraction", 15)] {
            let start = openWithStartingOut(false, activity)
            var seen: [String] = []
            var bigger = false
            for asked in 1...attempts where !bigger {
                let right: Int
                switch activity {
                case "Counting":
                    right = missingCountingNumber()
                    let numbers = countingNumbers()
                    seen.append("\(numbers.min() ?? -1)…\(numbers.max() ?? -1)")
                    bigger = (numbers + [right]).contains { $0 > 20 }
                    XCTAssertTrue((numbers + [right]).allSatisfy { (0...100).contains($0) }, "Counting: \(numbers)")
                case "Addition":
                    let (a, b) = operands(using: "+")
                    right = a + b
                    seen.append("\(a) + \(b)")
                    bigger = right > 10
                    XCTAssertTrue((0...9).contains(a) && (0...9).contains(b), "Addition: \(a) + \(b)")
                default:
                    let (a, b) = operands(using: "minus")
                    right = a - b
                    seen.append("\(a) - \(b)")
                    bigger = a > 5
                    XCTAssertTrue((0...9).contains(a) && (0...a).contains(b), "Subtraction: \(a) - \(b)")
                }
                answer("\(right)", expecting: .correct)
                assertPoints(start + asked)
                waitForNextQuestion()
            }
            print("FBH|off|\(activity)|\(seen.joined(separator: ", "))")
            attachText("\(activity), Starting out off: questions", seen.joined(separator: "\n"))
            XCTAssertTrue(bigger, "\(activity) with Starting out off asked only Starting out questions: \(seen).")
        }
    }

    // MARK: - The largest text size

    func testStartingOutAtTheLargestTextSize() throws {
        extraLaunchArguments = Self.largestText
        launchApp()
        openYear(1)
        let toggle = startingOutSwitch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10), "Year 1 has no Starting out switch.")
        attachScreenshot("Year 1, largest text, Starting out off")
        attachText("Year 1, largest text: the switch", toggle.debugDescription)
        let window = windowFrame
        let headerBottom = max(homeButton.frame.maxY, pointsLabel.frame.maxY, settingsButton.frame.maxY)
        XCTAssertEqual(toggle.label, "Starting out")
        XCTAssertEqual(toggle.value as? String, "0")
        XCTAssertGreaterThanOrEqual(toggle.frame.minX, window.minX - 0.5, "The switch starts off the screen.")
        XCTAssertLessThanOrEqual(toggle.frame.maxX, window.maxX + 0.5, "The switch runs off the screen.")
        XCTAssertGreaterThanOrEqual(toggle.frame.minY, headerBottom - 0.5, "The switch starts under the header.")
        XCTAssertLessThanOrEqual(toggle.frame.maxY, window.maxY + 0.5, "The switch isn't all on the first screen.")
        XCTAssertTrue(toggle.isHittable, "The switch can't be tapped.")
        let counting = button("Counting")
        XCTAssertLessThanOrEqual(toggle.frame.maxY, counting.frame.minY + 0.5,
                                 "The switch \(toggle.frame) isn't above Counting \(counting.frame).")
        print("FBH|largest text|switch \(toggle.frame)|Counting \(counting.frame)|window \(window)|header \(headerBottom)")

        setStartingOut(true)
        attachScreenshot("Year 1, largest text, Starting out on")

        // The activities below it can still be reached and used.
        openActivity("Counting")
        let start = currentPoints()
        let missing = missingCountingNumber()
        let numbers = countingNumbers()
        XCTAssertTrue((numbers + [missing]).allSatisfy { (0...20).contains($0) }, "Counting goes above 20: \(numbers).")
        attachScreenshot("Counting, largest text, Starting out on")
        answer("\(missing)", expecting: .correct)
        assertPoints(start + 1)
    }

    /// On a small iPhone at the largest text size the Year 1 menu is taller than the screen. Subtraction, the last
    /// card, is scrolled to by dragging the menu, as a child would, then opened and played, with Starting Out on and,
    /// in the next test, off. Each starts from a freshly launched app.
    func testSubtractionCanBeScrolledToAndPlayedAtTheLargestTextSizeWithStartingOutOn() throws {
        try scrollToSubtractionAndPlayAtTheLargestTextSize(startingOut: true)
    }

    func testSubtractionCanBeScrolledToAndPlayedAtTheLargestTextSizeWithStartingOutOff() throws {
        try scrollToSubtractionAndPlayAtTheLargestTextSize(startingOut: false)
    }

    private func scrollToSubtractionAndPlayAtTheLargestTextSize(startingOut on: Bool) throws {
        let state = on ? "on" : "off"
        extraLaunchArguments = Self.largestText
        launchApp()
        openYear(1)
        XCTAssertTrue(startingOutSwitch.waitForExistence(timeout: 10), "Year 1 has no Starting out switch.")
        XCTAssertEqual(startingOutSwitch.value as? String, "0", "Starting out wasn't off when the app opened.")
        setStartingOut(on)
        attachScreenshot("Year 1, largest text, Starting out \(state), top of the menu")

        let subtraction = button("Subtraction")
        let (onFirstScreen, drags) = scrollMenuUntilShown(subtraction)
        attachScreenshot("Year 1, largest text, Starting out \(state), scrolled to Subtraction")
        print("FBH|largest text|Subtraction, Starting out \(state)|on the first screen \(onFirstScreen)|drags \(drags)|"
              + "card \(subtraction.frame)|window \(windowFrame)|scroll views \(app.scrollViews.count)")
        XCTAssertTrue(subtraction.isHittable, "Subtraction can't be tapped after scrolling to it.")
        XCTAssertEqual(subtraction.value as? String, (on ? Self.startingOutWords : Self.usualWords)["Subtraction"],
                       "Subtraction's words with Starting out \(state).")
        XCTAssertEqual(startingOutSwitch.value as? String, on ? "1" : "0", "Scrolling the menu changed the switch.")

        openActivity("Subtraction")
        let start = currentPoints()
        for asked in 1...2 {
            let (a, b) = operands(using: "minus")
            print("FBH|largest text|Subtraction, Starting out \(state)|\(a) - \(b)")
            let largest = on ? 5 : 9
            XCTAssertTrue((0...largest).contains(a) && (0...a).contains(b),
                          "Subtraction question \(asked) with Starting out \(state), \(a) - \(b), is out of range.")
            if asked == 1 {
                attachScreenshot("Subtraction, largest text, Starting out \(state)")
            }
            answer("\(a - b)", expecting: .correct)
            assertPoints(start + asked)
            waitForNextQuestion()
            assertPoints(start + asked)
        }
    }

    // MARK: - Helpers

    /// Checks the words under each Year 1 activity, which VoiceOver reads after its name.
    private func assertYearOneCards(_ words: [String: String], _ when: String,
                                    file: StaticString = #filePath, line: UInt = #line) {
        var seen: [String] = []
        for activity in ["Counting", "Addition", "Subtraction"] {
            let card = button(activity)
            XCTAssertTrue(card.waitForExistence(timeout: 5), "No \(activity) card \(when).", file: file, line: line)
            let value = card.value as? String
            seen.append("\(activity): \(value ?? "(none)")")
            XCTAssertEqual(value, words[activity], "\(activity)'s words \(when).", file: file, line: line)
        }
        print("FBH|cards|\(when)|\(seen.joined(separator: "; "))")
    }

    /// Drags the year menu up until `element` is wholly on the screen below the header, and says whether it already
    /// was and how many drags it took. The drags go up the left-hand edge of the menu, beside the cards rather than on
    /// them, slowly and with a hold at the end, so they scroll without tapping anything or running on.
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

    /// Launches the app, sets Starting Out on Year 1's menu, opens `activity` and returns the points.
    @discardableResult
    private func openWithStartingOut(_ on: Bool, _ activity: String,
                                     file: StaticString = #filePath, line: UInt = #line) -> Int {
        launchApp(file: file, line: line)
        openYear(1, file: file, line: line)
        XCTAssertTrue(startingOutSwitch.waitForExistence(timeout: 10), "Year 1 has no Starting out switch.",
                      file: file, line: line)
        XCTAssertEqual(startingOutSwitch.value as? String, "0", "Starting out wasn't off when the app opened.",
                       file: file, line: line)
        setStartingOut(on, file: file, line: line)
        openActivity(activity, file: file, line: line)
        return currentPoints(file: file, line: line)
    }

    /// Turns the switch on or off. The switch itself is at the right-hand end of the card, so it's tapped there: a tap
    /// on the words doesn't turn a switch.
    private func setStartingOut(_ on: Bool, file: StaticString = #filePath, line: UInt = #line) {
        let toggle = startingOutSwitch
        let wanted = on ? "1" : "0"
        guard toggle.value as? String != wanted else { return }
        let frame = toggle.frame
        toggle.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.width - 35, dy: frame.height / 2))
            .tap()
        if !waitQuickly(timeout: 3, until: { toggle.value as? String == wanted }) {
            // Some versions of iOS show the switch as a switch inside the switch.
            let inner = toggle.switches.firstMatch
            if inner.exists {
                inner.tap()
            }
        }
        XCTAssertTrue(waitQuickly(timeout: 3) { toggle.value as? String == wanted },
                      "Starting out didn't turn \(on ? "on" : "off").", file: file, line: line)
    }

    /// The nine numbers shown in a Counting question, in order.
    private func countingNumbers() -> [Int] {
        staticTextSnapshots().compactMap { Int($0.label) }.sorted()
    }
}
