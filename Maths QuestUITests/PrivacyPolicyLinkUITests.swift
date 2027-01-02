//
//  PrivacyPolicyLinkUITests.swift
//  Maths QuestUITests
//

import XCTest

/// The privacy policy links on Settings, the main menu and Feedback. Apple's guideline 5.1.1(i) asks for one.
///
/// - It's on Settings, under the volume, with a heading and a line saying it's for grown-ups.
/// - It's at least 44 points tall, fits across the screen and can be scrolled into view, at the default and the
///   largest text size.
/// - On the main menu it's under the years, and every year still shows without scrolling.
/// - It opens the browser, and Settings is still there on the way back.
@MainActor
final class PrivacyPolicyLinkUITests: MathsQuestUITestCase {

    static let explanation = "For grown-ups: what information Maths Quest uses, and why."

    /// SwiftUI's `Link` is a button to XCUITest on some versions of iOS and a link on others.
    var policyLink: XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == 'Privacy Policy' AND (elementType == %d OR elementType == %d)",
                                  XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.link.rawValue))
            .firstMatch
    }

    func testSettingsHasThePrivacyPolicyLink() throws {
        try checkTheLink(largestText: false)
    }

    func testSettingsHasThePrivacyPolicyLinkAtTheLargestTextSize() throws {
        try checkTheLink(largestText: true)
    }

    func testThePrivacyPolicyLinkOpensTheBrowser() throws {
        launchApp()
        openFromSidebar("Settings")
        scrollToTheLink()
        tap(policyLink)
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 30), "The browser didn't open.")
        app.activate()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30), "Maths Quest didn't come back.")
        XCTAssertTrue(policyLink.waitForExistence(timeout: 10), "Settings isn't showing any more.")
    }

    func testTheMainMenuHasThePrivacyPolicyLink() throws {
        launchApp()
        XCTAssertTrue(policyLink.waitForExistence(timeout: 10), "The main menu has no privacy policy link.")
        attachScreenshot("Main menu")
        assertFullyVisible(button("Year 6"), "Year 6", within: windowFrame)
        XCTAssertGreaterThan(policyLink.frame.minY, button("Year 6").frame.minY, "The link isn't under the years.")
        scrollToTheLink()
        assertFullyVisible(policyLink, "The privacy policy link", within: windowFrame)
        XCTAssertGreaterThanOrEqual(policyLink.frame.height, 43.5, "The link is too short to tap easily.")
    }

    func testFeedbackHasThePrivacyPolicyLink() throws {
        launchApp()
        openFromSidebar("Feedback")
        XCTAssertTrue(feedbackPrivacyReminder.waitForExistence(timeout: 10), "Feedback didn't open.")
        XCTAssertTrue(policyLink.waitForExistence(timeout: 5), "Feedback has no privacy policy link.")
        attachScreenshot("Feedback")
        assertFullyVisible(policyLink, "The privacy policy link", within: windowFrame)
        XCTAssertGreaterThanOrEqual(policyLink.frame.height, 43.5, "The link is too short to tap easily.")
    }

    private func checkTheLink(largestText: Bool) throws {
        continueAfterFailure = true
        if largestText {
            extraLaunchArguments = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        let size = largestText ? ", largest text" : ""
        launchApp()
        openFromSidebar("Settings")
        XCTAssertTrue(policyLink.waitForExistence(timeout: 10), "Settings has no privacy policy link.")
        XCTAssertTrue(text("Privacy").exists, "The Privacy heading is missing.")
        XCTAssertTrue(text(Self.explanation).exists, "The line saying who it's for is missing.")
        XCTAssertGreaterThan(text("Privacy").frame.minY, app.sliders.firstMatch.frame.maxY,
                             "Privacy isn't under the volume.")
        attachScreenshot("Settings\(size), top")

        scrollToTheLink()
        attachScreenshot("Settings\(size), privacy")
        assertFullyVisible(policyLink, "The privacy policy link", within: windowFrame)
        XCTAssertGreaterThanOrEqual(policyLink.frame.height, 43.5, "The link is too short to tap easily.")
        let words = text(Self.explanation).frame
        XCTAssertGreaterThanOrEqual(words.minX, windowFrame.minX, "The words start off the screen.")
        XCTAssertLessThanOrEqual(words.maxX, windowFrame.maxX, "The words run off the screen.")
    }

    private func scrollToTheLink() {
        _ = policyLink.waitForExistence(timeout: 10)
        var swipes = 0
        while policyLink.frame.maxY > windowFrame.maxY - 8 && swipes < 8 {
            app.scrollViews.firstMatch.swipeUp()
            swipes += 1
            _ = waitForFrameToSettle(of: policyLink)
        }
    }
}
