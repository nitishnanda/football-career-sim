import SwiftUI

/// The end of a season, a page at a time: my season, then the rest of football, and last the offers. A page with nothing to say is left out.
struct SeasonReview: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var calm
    let choice: PendingData
    @State private var shown = Step.season

    private enum Step: Hashable { case season, honours, standing, champions, vote, young, scorers, offers }

    private var steps: [Step] {
        guard let recap = choice.recap else { return [.offers] }
        var all: [Step] = [.season]
        if !(choice.honours ?? []).isEmpty || !(choice.awards ?? []).isEmpty || !recap.milestones.isEmpty { all.append(.honours) }
        all.append(.standing)
        if !(choice.champions ?? []).isEmpty { all.append(.champions) }
        if !(choice.ballonDor ?? []).isEmpty { all.append(.vote) }
        if !recap.young.isEmpty { all.append(.young) }
        if !recap.scorers.isEmpty { all.append(.scorers) }
        return all + [.offers]
    }

    var body: some View {
        NavigationStack {
            TabView(selection: $shown) {
                ForEach(steps, id: \.self) { step in
                    ScrollViewReader { scroll in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 28) { page(step) }
                                .id("top")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, Theme.padding)
                                .padding(.bottom, step == .offers ? 140 : 56)   // the last offer scrolls clear of the bottom; elsewhere, clear of the page dots
                        }
                        .scrollEdgeEffectStyle(.hard, for: .top)
                        .onChange(of: engine.revision) {   // what came of a choice is at the top
                            if step == .offers, engine.note != nil { withAnimation(calm ? nil : .default) { scroll.scrollTo("top", anchor: .top) } }
                        }
                    }
                    .tag(step)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: shown == .offers ? .never : .always))   // or the dots lie over the offers
            .background(Theme.background)
            .modifier(MainButton(title: shown == .offers ? nil : "Next") {
                if let at = steps.firstIndex(of: shown), at + 1 < steps.count { withAnimation(calm ? nil : .snappy) { shown = steps[at + 1] } }
            })
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Decide later", systemImage: "xmark") { dismiss() }.tint(.white) }
                if shown != .offers {
                    ToolbarItem(placement: .primaryAction) { Button("Skip to offers") { withAnimation(calm ? nil : .snappy) { shown = .offers } }.tint(.white).accessibilityIdentifier("skip-recap") }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationBackground(Theme.background)
        .presentationDragIndicator(.visible)
        .modifier(Messages())
    }

    private func title(_ text: String, note: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(text).display(40, .largeTitle).accessibilityAddTraits(.isHeader).accessibilityIdentifier("sheet-title")
            if let note { Text(note).foregroundStyle(Theme.secondary) }
        }
    }

    @ViewBuilder private func page(_ step: Step) -> some View {
        switch step {
        case .season:
            title(choice.recap?.headline ?? "", note: choice.title)
            RecapTiles(tiles: choice.recap?.tiles ?? [])
        case .honours:
            title("What you won")
            lines("Trophies", choice.honours ?? [], icon: "trophy.fill")
            lines("Awards", choice.awards ?? [], icon: "star.circle.fill")
            lines("Milestones", choice.recap?.milestones ?? [], icon: "flag.fill")
        case .standing:
            title("Where you stand")
            let rows = choice.recap?.standing ?? []
            Card(inset: .rows) { ForEach(Array(rows.enumerated()), id: \.offset) { Row(label: $1.label, value: $1.value, first: $0 == 0) } }
        case .champions:
            title("Champions")
            Card(inset: .rows) {
                ForEach(Array((choice.champions ?? []).enumerated()), id: \.offset) { at, one in
                    LinkRow(page: nil, title: one.club, note: one.name, first: at == 0, spoken: "\(one.name), \(one.club)") { ClubBadge(name: one.club, clubId: one.clubId, size: 40) }
                }
            }
        case .vote:
            title(choice.ballonDorName ?? "Ballon d'Or", note: choice.recap?.vote)
            Card(inset: .rows) {
                ForEach(Array((choice.ballonDor ?? []).enumerated()), id: \.offset) { Row(label: "\($0 + 1)  \($1.name)", value: $1.club, strong: $1.me, first: $0 == 0) }
            }
        case .young:
            title("Young players")
            ForEach(choice.recap?.young ?? [], id: \.name) { prize in
                Card(title: prize.name, inset: .rows) {
                    LinkRow(page: nil, title: prize.winner, note: prize.club, first: true) { ClubBadge(name: prize.club, clubId: prize.clubId, size: 40) }
                    if let mine = prize.mine {   // apart from the winner, so it cannot be read as theirs
                        Line()
                        Text(mine).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    }
                }
            }
        case .scorers:
            title("Top scorers")
            Card(inset: .rows) {
                ForEach(Array((choice.recap?.scorers ?? []).enumerated()), id: \.offset) { at, one in
                    LinkRow(page: nil, title: one.name, note: [one.league, one.mine].compactMap(\.self).joined(separator: "\n"), value: "\(one.goals)", first: at == 0)
                }
            }
        case .offers:
            title("What next", note: choice.text)
            NoteCard()
            SeasonOffers(choice: choice)
        }
    }

    @ViewBuilder private func lines(_ name: String, _ items: [String], icon: String) -> some View {
        if !items.isEmpty {
            Card(title: name, inset: .rows) {
                ForEach(Array(items.enumerated()), id: \.offset) { at, item in
                    if at > 0 { Line() }
                    Label { Text(item) } icon: { Image(systemName: icon).foregroundStyle(Theme.accent) }.frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                }
            }
        }
    }
}

/// The numbers of the season, two to a row, each with how it moved.
private struct RecapTiles: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let tiles: [PendingData.Recap.Tile]

    var body: some View {
        let across = textSize.isAccessibilitySize ? 1 : 2
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            ForEach(Array(stride(from: 0, to: tiles.count, by: across)), id: \.self) { row in
                GridRow {
                    ForEach(tiles[row..<min(row + across, tiles.count)], id: \.label) { tile in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tile.label).font(.footnote).foregroundStyle(Theme.secondary)
                            if let rating = tile.rating { RatingPill(rating: rating, large: true) } else { Text(tile.value).display(40, .largeTitle).monospacedDigit() }
                            if let change = tile.change {
                                Label(change, systemImage: tile.up == nil ? "equal" : tile.up == true ? "arrow.up" : "arrow.down")
                                    .font(.footnote.weight(.semibold)).foregroundStyle(tile.up == true ? Theme.accent : Theme.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(Theme.padding)
                        .background(Theme.card, in: .rect(cornerRadius: Theme.radius))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel([tile.label, tile.value, tile.change.map { $0 == "Same" ? "same as last season" : "\($0) on last season" }].compactMap(\.self).joined(separator: ", "))
                    }
                }
            }
        }
    }
}
