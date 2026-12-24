import SwiftUI

/// The Season tab, from docs/plan/mockup/Main.dc.html. Every text comes ready-made from GAME.view('season').
/// At the accessibility text sizes the parts that sit side by side go under each other instead.
struct SeasonView: View {
    @Environment(Engine.self) private var engine

    var body: some View {
        Screen(title: "Season", subtitle: engine.season?.when, titleMode: .inlineLarge) {
            if let season = engine.season {
                if season.pending != nil { Loaded(name: "pending") { (choice: PendingData) in Decision(choice: choice) } }
                if season.phase != "play" { Outside(season: season) }
                if let last = season.last { LastMatch(last: last) }
                if season.phase == "play" { YourSeason(season: season) }
                if !season.recent.isEmpty { RecentMatches(matches: Array(season.recent.prefix(4))) }
                if let league = season.league, !season.table.isEmpty { LeagueTable(name: league, places: season.nearMe) }
            }
        }
    }
}

/// Before the first team and after retiring there is no season to show, only the player.
private struct Outside: View {
    @Environment(Engine.self) private var engine
    let season: SeasonData

    var body: some View {
        Card(title: season.player.name, inset: .rows) {
            Row(label: "Club", value: season.player.club, first: true)
            Row(label: "Position", value: season.player.pos)
            Row(label: "Overall", value: "\(season.player.ovr)")
        }
        if season.phase == "youth", season.pending == nil { ActionButton("Next year") { await engine.act("yr") } }
    }
}

private struct LastMatch: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var digits = 52.0
    let last: SeasonData.Last

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group { if textSize.isAccessibilitySize { tall } else { wide } }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken)
                .accessibilityIdentifier("last-match")
            Line()
            Pair {
                Text(last.you).font(.subheadline)
            } trailing: {
                if let rating = last.rating { RatingPill(rating: rating) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(last.you + (last.rating.map { ". Your rating \($0.rating)" } ?? ""))
        }
        .padding(EdgeInsets(top: 16, leading: 18, bottom: 6, trailing: 18))
        .card()
    }

    private var wide: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(last.title).frame(maxWidth: .infinity, alignment: .leading)
                Text(last.status)
            }
            .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            HStack(alignment: .top, spacing: 8) {
                side(last.home, last.homeId)
                HStack(spacing: 8) {
                    Text("\(last.hg)")
                    Text("–").fontWeight(.regular).foregroundStyle(Theme.dash)
                    Text("\(last.ag)")
                }
                .font(.system(size: digits, weight: .bold)).monospacedDigit().tracking(-1)
                .lineLimit(1).fixedSize()
                .frame(minHeight: 80)   // as tall as a badge and a name, so the score sits in the middle of them
                side(last.away, last.awayId)
            }
            .padding(.top, 14)
            .padding(.bottom, 12)
            if !last.scorers.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    goals(home: true).frame(maxWidth: .infinity, alignment: .leading)
                    goals(home: false, alignment: .trailing).multilineTextAlignment(.trailing)
                }
                .padding(.bottom, 12)
            }
        }
    }

    private var tall: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) { Text(last.title); Text(last.status) }
                .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
            tallSide(last.home, last.homeId, last.hg, home: true)
            tallSide(last.away, last.awayId, last.ag, home: false)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 12)
    }

    private func side(_ name: String, _ id: Int?) -> some View {
        VStack(spacing: 8) {
            ClubBadge(name: name, clubId: id)
            Text(name).font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func tallSide(_ name: String, _ id: Int?, _ score: Int, home: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                ClubBadge(name: name, clubId: id)
                Spacer()
                Text("\(score)").font(.largeTitle.bold()).monospacedDigit()
            }
            Text(name).font(.subheadline.weight(.semibold))
            goals(home: home)
        }
    }

    private func goals(home: Bool, alignment: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            ForEach(Array(last.scorers.filter { $0.home == home }.enumerated()), id: \.offset) { Text($1.text) }
        }
        .font(.footnote).foregroundStyle(Theme.secondary)
    }

    private var spoken: String {
        func scored(_ home: Bool, _ club: String) -> String {
            let names = last.scorers.filter { $0.home == home }.map { $0.text.replacing("'", with: "") }
            return names.isEmpty ? "" : ". \(club) goals: " + names.joined(separator: ", ")
        }
        return "Last match, \(last.title), \(last.status). \(last.home) \(last.hg), \(last.away) \(last.ag)" + scored(true, last.home) + scored(false, last.away)
    }
}

private struct YourSeason: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let season: SeasonData

    var body: some View {
        let stats = season.stats, average = stats.avg?.formatted(.number.precision(.fractionLength(2)))
        let shown = [("Apps", "\(stats.apps)"), ("Goals", "\(stats.goals)"), ("Assists", "\(stats.assists)"), ("Rating", average ?? "–")]
        Card(title: "Your season", inset: .rows) {
            if textSize.isAccessibilitySize {
                ForEach(shown, id: \.0) { Row(label: $0, value: $1, first: $0 == "Apps") }
            } else {
                HStack(spacing: 0) {
                    ForEach(shown, id: \.0) { name, value in
                        VStack(spacing: 0) {
                            Text(value).font(.title.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                            Text(name).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 14)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Apps \(stats.apps), goals \(stats.goals), assists \(stats.assists), " + (average.map { "average rating \($0)" } ?? "no rating yet"))
            }
            Row(label: "Squad role", value: season.player.role)
            Row(label: "Fitness", value: season.fitness)
            FocusMenu(season: season)
        }
    }
}

private struct FocusMenu: View {
    @Environment(Engine.self) private var engine
    let season: SeasonData

    var body: some View {
        Line()
        Menu {
            ForEach(season.focuses, id: \.name) { group in
                if let name = group.name { Menu(name) { choices(group) } } else { choices(group) }
            }
        } label: {
            Pair {
                Text("Training focus").foregroundStyle(.white)
            } trailing: {
                HStack(spacing: 6) {
                    Text(chosen).multilineTextAlignment(.leading)
                    Image(systemName: "chevron.up.chevron.down").font(.footnote.weight(.semibold))
                }
                .foregroundStyle(Theme.accent)
            }
            .contentShape(.rect)
        }
        .menuOrder(.fixed)
        .disabled(engine.busy)
        .accessibilityLabel("Training focus")
        .accessibilityValue(chosen)
        .accessibilityIdentifier("focus")
    }

    private var chosen: String { season.focus?.label ?? "Choose" }

    private func choices(_ group: SeasonData.FocusGroup) -> some View {
        Picker(group.name ?? "Training focus", selection: Binding { season.focus?.key ?? "" } set: { key in Task { await engine.act("focus", key) } }) {
            ForEach(group.options, id: \.key) { Text($0.label).tag($0.key) }
        }
        .pickerStyle(.inline)
        .labelsHidden()
    }
}

private struct RecentMatches: View {
    let matches: [SeasonData.Match]

    var body: some View {
        Card(title: "Recent matches", inset: .rows) {
            ForEach(Array(matches.enumerated()), id: \.offset) { index, match in
                if index > 0 { Line() }
                RecentMatch(match: match)
            }
        }
    }
}

private struct RecentMatch: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .footnote) private var circle = 28.0
    let match: SeasonData.Match

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) { result; score; Spacer(minLength: 0); rating }
                    opponent
                }
                .padding(.vertical, 14)
            } else {
                HStack(spacing: 12) { result; opponent.frame(maxWidth: .infinity, alignment: .leading); score; rating }.frame(minHeight: 62)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityIdentifier("recent-match")
    }

    private var won: Bool { match.result == "W" }

    private var result: some View {
        Text(match.result).font(.footnote.bold()).foregroundStyle(won ? .black : .white)
            .frame(width: circle, height: circle)
            .background(won ? Theme.win : Theme.fill, in: .circle)
    }

    private var opponent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(match.opp)
            Text(match.note.stacked(textSize)).font(.footnote).foregroundStyle(Theme.secondary)
        }
    }

    private var score: some View { Text("\(match.gf)–\(match.ga)").fontWeight(.semibold).monospacedDigit().fixedSize() }

    private var rating: some View { RatingPill(rating: match.rating) }

    private var spoken: String {
        let how = ["W": "Won", "L": "Lost"][match.result] ?? "Drew"
        return "\(how) \(match.gf) to \(match.ga) against \(match.opp). \(match.note.replacing(" · ", with: ", ")). " + (match.rating.map { "Your rating \($0.rating)" } ?? "No rating")
    }
}

/// The five places around the player's club.
private struct LeagueTable: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var place = 30.0
    @ScaledMetric private var number = 56.0
    let name: String
    let places: [SeasonData.Place]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Heading(name)
            VStack(spacing: 0) {
                if !textSize.isAccessibilitySize {
                    columns("#", "Club", "GD", "Pts", quiet: Theme.secondary, strong: .semibold)
                        .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                        .padding(.top, 12).padding(.bottom, 8)
                        .accessibilityHidden(true)   // each row says what its numbers are
                }
                ForEach(places, id: \.pos) { row($0) }
            }
            .card()
            .clipShape(.rect(cornerRadius: Theme.radius))
        }
    }

    /// quiet is for the numbers that matter less: the place and the goal difference.
    private func columns(_ position: String, _ club: String, _ difference: String, _ points: String, quiet: Color, strong: Font.Weight) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(position).foregroundStyle(quiet).frame(width: place, alignment: .leading)
            Text(club).frame(maxWidth: .infinity, alignment: .leading)
            Text(difference).foregroundStyle(quiet).frame(width: number, alignment: .trailing)
            Text(points).fontWeight(strong).frame(width: number, alignment: .trailing)
        }
        .padding(.horizontal, Theme.padding)
        .monospacedDigit()
    }

    private func row(_ place: SeasonData.Place) -> some View {
        let difference = place.gd.formatted(.number.sign(strategy: .always(includingZero: false)))
        return VStack(spacing: 0) {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(place.pos)  \(place.club)")
                    Text("GD \(difference) · \(place.pts) pts".stacked(textSize)).foregroundStyle(place.me ? .white : Theme.secondary)
                }
                .fontWeight(place.me ? .bold : .regular)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Theme.padding).padding(.vertical, 12)
            } else {
                columns("\(place.pos)", place.club, difference, "\(place.pts)", quiet: place.me ? .white : Theme.secondary, strong: place.me ? .bold : .semibold)
                    .fontWeight(place.me ? .bold : .regular)
                    .padding(.vertical, 11)
            }
            if place.pos != places.last?.pos { Line() }
        }
        .background(place.me ? Theme.fill : .clear, in: Rectangle())   // without a shape iOS rounds it like the card
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Number \(place.pos), \(place.club), \(place.pts) points, goal difference \(difference)" + (place.me ? ". Your club" : ""))
        .accessibilityIdentifier("table-row")
    }
}

/// A match rating in a grey box, or a dash for a match he did not play in.
private struct RatingPill: View {
    let rating: Double?

    var body: some View {
        Text(rating?.rating ?? "–").font(.subheadline.bold()).monospacedDigit().lineLimit(1).fixedSize()
            .padding(.horizontal, 8).padding(.vertical, 3)
            .frame(minWidth: 40)
            .background(Theme.fill, in: .rect(cornerRadius: 9))
    }
}

private extension Double {
    var rating: String { formatted(.number.precision(.fractionLength(1))) }
}
