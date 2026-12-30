import SwiftUI

/// The full screen for a debut, a trophy, an award, an injury or a return: all that came at once, on one screen. It waits for a tap.
struct FeatView: View {
    @Environment(Engine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var still
    let feats: [SeasonData.Feat]
    @State private var there = false

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                ForEach(Array(feats.enumerated()), id: \.element.id) { at, feat in
                    VStack(spacing: 12) {
                        Image(systemName: icon(feat.kind))
                            .font(.system(size: at == 0 ? 112 : 56))
                            .foregroundStyle(Theme.accent)
                            .scaleEffect(there || still ? 1 : 0.4)
                            .accessibilityHidden(true)
                        Text(feat.title).display(at == 0 ? 54 : 34, .largeTitle)
                        Text(feat.detail).foregroundStyle(Theme.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .multilineTextAlignment(.center)
            .padding(Theme.padding * 2)
            .frame(maxWidth: .infinity)
            .opacity(there || still ? 1 : 0)
        }
        .scrollBounceBehavior(.basedOnSize)
        .defaultScrollAnchor(.center, for: .alignment)   // centred when short, and grows past the screen when long
        .safeAreaInset(edge: .bottom) {
            Button { engine.feats = [] } label: { Text("Continue").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity, minHeight: Theme.tap) }
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(Theme.accent)
                .padding(Theme.padding)
                .background(.black)
        }
        .background(.black)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("feat")
        .sensoryFeedback(trigger: there) { $1 ? (feats.first?.kind == "injury" ? .warning : .success) : nil }
        .task(id: feats) {
            there = false
            withAnimation(still ? nil : .spring(duration: 0.7, bounce: 0.4)) { there = true }
            AccessibilityNotification.ScreenChanged().post()
        }
    }

    private func icon(_ kind: String) -> String {
        switch kind {
        case "trophy": "trophy.fill"
        case "award": "star.circle.fill"
        case "record": "rosette"
        case "injury": "cross.case.fill"
        case "fit": "checkmark.circle.fill"
        default: "figure.soccer"
        }
    }
}

extension SeasonData.Feat {
    static let fit = SeasonData.Feat(id: "fit", kind: "fit", title: "You are fit", detail: "Available for selection again")
}
