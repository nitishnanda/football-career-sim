import SwiftUI

/// The Season tab once he has retired: what the career was worth, and the way to the next one. It is part of the save, so it is there again after the app was closed.
struct RetiredView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let name: String
    let legacy: SeasonData.Legacy
    @State private var asking = false
    @State private var exporting = false
    @Environment(Engine.self) private var engine
    @State private var career: CareerData?
    /// The season picked on the line. Nil is the last.
    @State private var picked: String?

    var body: some View {
        let beside = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .lastTextBaseline, spacing: 12))
        VStack(alignment: .leading, spacing: 8) {
            Text(name).display(44, .largeTitle)
            beside {
                Text("\(legacy.score)").display(124, .largeTitle).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).padding(.vertical, -12)   // the font leaves room for accents
                VStack(alignment: .leading, spacing: 0) {
                    Text(legacy.tier).display(28, .title2)
                    Text("legacy score").foregroundStyle(Theme.secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(legacy.tier). Legacy score \(legacy.score)")
        .accessibilityIdentifier("legacy")
        if let next = legacy.next { Text(next).foregroundStyle(Theme.secondary) }
        VStack(alignment: .leading, spacing: 0) {
            Tiles(facts: legacy.stats)
            ForEach(legacy.facts, id: \.label) { Row(label: $0.label, value: $0.value).accessibilityIdentifier("legacy-fact") }
        }
        if let career { story(career) }
        Trophies(trophies: legacy.trophies)
        ActionButton("New career") { asking = true }
            .modifier(KeepingTheCareer(asking: $asking, exporting: $exporting))
            .task(id: engine.revision) { career = try? await engine.view("career") }
    }

    /// The shape of the career: the line of his overall, his best season, and what he did for each club.
    @ViewBuilder private func story(_ career: CareerData) -> some View {
        let line = Array(career.seasons.filter { $0.ovr != nil }.reversed()), shown = line.firstIndex { $0.season == picked } ?? line.count - 1
        let senior = line.filter { !$0.youth && $0.apps > 0 }
        if !line.isEmpty {
            CareerLine(seasons: line, shown: shown) { picked = line[$0].season }
            Text("\(line[shown].season) · \(line[shown].team) · overall \(line[shown].ovr ?? 0)").font(.footnote).foregroundStyle(Theme.secondary)
            CareerBars(seasons: line, shown: shown, keeper: career.keeper)
        }
        // a keeper's best is by clean sheets, anyone else's by goals and assists; games settle a tie
        if let best = senior.max(by: { (career.keeper ? $0.cleanSheets ?? 0 : $0.goals + $0.assists, $0.apps) < (career.keeper ? $1.cleanSheets ?? 0 : $1.goals + $1.assists, $1.apps) }) {
            Card(title: "Best season", inset: .rows) {
                Row(label: "\(best.season) · \(best.club)", value: "Age \(best.age)")
                Tiles(facts: best.line.facts(keeper: career.keeper))
            }
        }
        if !senior.isEmpty {
            Card(title: "Club by club", inset: .rows) {
                ForEach(spells(senior, keeper: career.keeper), id: \.label) { Row(label: $0.label, value: $0.value).accessibilityIdentifier("legacy-club") }
            }
        }
    }

    private func spells(_ seasons: [CareerData.Season], keeper: Bool) -> [(label: String, value: String)] {
        var order: [String] = []
        let clubs = Dictionary(grouping: seasons, by: \.club)
        for season in seasons where !order.contains(season.club) { order.append(season.club) }
        return order.map { club in
            let all = clubs[club] ?? [], count = Set(all.map(\.season)).count
            let apps = all.reduce(0) { $0 + $1.apps }, made = all.reduce(0) { $0 + (keeper ? $1.cleanSheets ?? 0 : $1.goals) }
            return ("\(club) · \(count) season\(count == 1 ? "" : "s")", "\(apps) games, \(made) \(keeper ? "clean sheets" : "goals")")
        }
    }
}
