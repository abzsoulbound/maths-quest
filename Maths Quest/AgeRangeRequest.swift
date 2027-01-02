import DeclaredAgeRange
import SwiftUI

/// Some places, such as Texas and California, have laws that make an app ask the App Store for the player's age range.
/// iOS says who they apply to, so there's no list of places here, and everyone else is never asked.
///
/// The answer changes nothing: every player already gets the version made for children, with child-directed ads only.
/// So the range is dropped as soon as it arrives. It's never saved, shown or sent anywhere. Only the fact that there
/// was an answer is kept, so that nobody is asked again at every launch.
enum AgeRangeRequest {
    static let answeredKey = "AgeRangeAnswered"
    /// The ages the laws divide children at.
    static let ageGates = (13, 16, 18)

    /// `isRequired` and `ask` throw when iOS can't answer. Nothing is saved then, so the next launch tries again.
    @MainActor
    static func askIfRequired(defaults: UserDefaults = .standard, isRequired: () async throws -> Bool,
                              ask: () async throws -> Void) async {
        guard !defaults.bool(forKey: answeredKey) else { return }
        do {
            guard try await isRequired() else { return }
            try await ask()
            defaults.set(true, forKey: answeredKey)
        } catch {}
    }
}

extension View {
    /// Asks for the age range when this first appears, if the law where the player is needs it. iOS versions before
    /// 26.4 can't say whether it does, so nothing happens on them.
    @ViewBuilder
    func asksForAgeRangeIfRequired() -> some View {
        if #available(iOS 26.4, *) {
            modifier(AgeRangeRequestModifier())
        } else {
            self
        }
    }
}

@available(iOS 26.4, *)
private struct AgeRangeRequestModifier: ViewModifier {
    @Environment(\.requestAgeRange) private var requestAgeRange
    @State private var hasAsked = false

    func body(content: Content) -> some View {
        content.task {
            guard !hasAsked else { return }
            hasAsked = true
            #if DEBUG
            guard !ProcessInfo.processInfo.arguments.contains(UITestFirestore.launchArgument) else { return }
            #endif
            await AgeRangeRequest.askIfRequired {
                try await AgeRangeService.shared.requiredRegulatoryFeatures.contains(.declaredAgeRangeRequired)
            } ask: {
                let gates = AgeRangeRequest.ageGates
                _ = try await requestAgeRange(ageGates: gates.0, gates.1, gates.2)
            }
        }
    }
}
