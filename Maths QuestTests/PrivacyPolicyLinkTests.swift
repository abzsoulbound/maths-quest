//
//  PrivacyPolicyLinkTests.swift
//  Maths QuestTests
//
//  The privacy policy link on the Settings screen, which Apple's guideline 5.1.1(i) asks every app to have.
//

import Foundation
import Testing
@testable import Maths_Quest

struct PrivacyPolicyLinkTests {
    /// The address App Store Connect gives for the policy. Change both together.
    @Test func theLinkIsTheAddressInAppStoreConnect() {
        #expect(PrivacyPolicy.url.absoluteString == "https://sites.google.com/view/mathsquestprivacypolicy")
    }

    /// It's a secure web page, and nothing about the player is added to the address.
    @Test func theLinkIsSecureAndCarriesNothing() {
        #expect(PrivacyPolicy.url.scheme == "https")
        #expect(PrivacyPolicy.url.query == nil)
        #expect(PrivacyPolicy.url.fragment == nil)
    }
}
