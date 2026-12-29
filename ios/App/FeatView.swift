import SwiftUI

/// The full screen for a debut, a trophy or an award: all that came at once, on one screen. It waits for a tap.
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
            .containerRelativeFrame(.vertical, alignment: .center) { height, _ in height }
            .opacity(there || still ? 1 : 0)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            Button { engine.feats = [] } label: { Text("Continue").font(.headline).foregroundStyle(.black).frame(maxWidth: .infinity, minHeight: Theme.tap) }
                .buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(Theme.accent)
                .padding(Theme.padding)
        }
        .background(.black)
        .accessibilityAddTraits(.isModal)
        .accessibilityIdentifier("feat")
        .sensoryFeedback(.success, trigger: there) { $1 }
        .task(id: feats) {
            there = false
            withAnimation(still ? nil : .spring(duration: 0.7, bounce: 0.4)) { there = true }
            AccessibilityNotification.ScreenChanged().post()
        }
    }

    private func icon(_ kind: String) -> String { kind == "trophy" ? "trophy.fill" : kind == "award" ? "star.circle.fill" : "figure.soccer" }
}
