import SwiftUI

/// What GAME.view('life') shows: his money and his life off the pitch. Every text comes ready-made.
struct LifeData: Decodable, Sendable {
    struct Deal: Decodable, Sendable { var name: String; var text: String }
    struct Offer: Decodable, Sendable { var index: Int; var name: String; var text: String }
    struct Choice: Decodable, Sendable { var key: String; var label: String; var text: String; var on: Bool }
    var bank: String; var since: String?; var wage: String?; var deal: Deal?; var offers: [Offer]; var styles: [Choice]; var staff: [Choice]; var last: [Fact]
}

struct LifePage: View {
    @Environment(Engine.self) private var engine
    let data: LifeData

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            PageTitle(title: "Money and life", note: data.since)
            Card(inset: .rows) {
                Tiles(facts: [Fact(label: "Saved", value: data.bank), Fact(label: "Wage a week", value: data.wage?.replacing(" a week", with: "") ?? "–")])
            }
            if let deal = data.deal { Card(title: "Your sponsor", inset: .rows) { Row(label: deal.name, value: deal.text, first: true) } }
            if !data.offers.isEmpty {
                Card(title: "Sponsor offers", inset: .rows) {
                    ForEach(data.offers, id: \.index) { offer in
                        VStack(alignment: .leading, spacing: 10) {
                            if offer.index > 0 { Line() }
                            Text(offer.name).fontWeight(.bold)
                            Text(offer.text).font(.footnote).foregroundStyle(Theme.secondary)
                            ActionButton("Sign", id: "deal-\(offer.index)", spoken: "Sign with \(offer.name)") { await engine.act("deal", offer.index) }
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
            choices("Lifestyle", data.styles, action: "style")
            choices("Your own staff", data.staff, action: "staff")
            if !data.last.isEmpty {
                Card(title: "Last season", inset: .rows) { ForEach(data.last, id: \.label) { Row(label: $0.label, value: $0.value, first: $0.label == data.last.first?.label) } }
            }
        }
    }

    @ViewBuilder private func choices(_ title: String, _ list: [LifeData.Choice], action: String) -> some View {
        if !list.isEmpty {
            Card(title: title, inset: .rows) {
                ForEach(list, id: \.key) { choice in
                    if choice.key != list.first?.key { Line() }
                    Button { Task { await engine.act(action, choice.key) } } label: {
                        Pair {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(choice.label).fontWeight(choice.on ? .bold : .regular)
                                Text(choice.text).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                            .multilineTextAlignment(.leading)
                        } trailing: {
                            Image(systemName: choice.on ? "checkmark.circle.fill" : "circle").foregroundStyle(choice.on ? Theme.accent : Theme.secondary)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .disabled(engine.busy)
                    .accessibilityAddTraits(choice.on ? .isSelected : [])
                    .accessibilityIdentifier("\(action)-\(choice.key)")
                }
            }
        }
    }
}
