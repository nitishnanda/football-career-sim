import SwiftUI

/// The first time he is in the first team. It stays until he presses the button.
struct FirstTeamView: View {
    @Environment(Engine.self) private var engine
    @State private var shown = false
    let promotion: SeasonData.Promotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 16) {
                    ClubBadge(name: promotion.club, clubId: promotion.clubId, size: 96)
                    Text("You're in the first team").display(44, .largeTitle).accessibilityAddTraits(.isHeader).accessibilityIdentifier("first-team")
                    Text("\(promotion.club) have moved you up at \(promotion.age).").foregroundStyle(Theme.secondary)
                }
                Card(inset: .rows) {
                    Row(label: "Your role", value: promotion.role, first: true)
                    if let first = promotion.first {
                        Row(label: "First match", value: first.title)
                        Row(label: "Competition", value: first.comp.components(separatedBy: " · ")[0])
                    }
                }
                Card(title: "Ahead of you", inset: .rows) {
                    if promotion.ahead.isEmpty {
                        Row(label: "Nobody. The place is yours to lose.", value: "", first: true)
                    } else {
                        ForEach(Array(promotion.ahead.enumerated()), id: \.offset) { Row(label: $1.name, value: "\($1.ovr) overall", first: $0 == 0) }
                    }
                }
                if promotion.u18.apps > 0 {
                    Card(title: "What you did for the U18s", inset: .rows) {
                        Row(label: "Apps", value: "\(promotion.u18.apps)", first: true)
                        Row(label: "Goals", value: "\(promotion.u18.goals)")
                        Row(label: "Assists", value: "\(promotion.u18.assists)")
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.padding).padding(.vertical, 24)
        }
        .background(Theme.background)
        .modifier(MainButton(title: "Let's go") { await engine.act("promo") })
        .sensoryFeedback(.success, trigger: shown)
        .onAppear { shown = true }
        .tint(Theme.accent).preferredColorScheme(.dark)
    }
}
