import SwiftUI

/// The report of one match. Every text comes ready-made from GAME.view('match').
/// At the accessibility text sizes the parts that sit side by side go under each other, and the timeline is only a list.
struct MatchPage: View {
    enum Part: String, CaseIterable { case overview = "Overview", teams = "Line-ups", stats = "Stats" }

    let match: MatchData
    @State var part = Part.overview

    var body: some View { Group { parts }.environment(\.flat, true) }

    @ViewBuilder private var parts: some View {
        PageTitle(title: "Match report")
        ScoreCard(match: match.score)
        Picker("Show", selection: $part.animation(.easeInOut(duration: 0.2))) { ForEach(Part.allCases, id: \.self) { Text($0.rawValue) } }
            .pickerStyle(.segmented)
            .controlSize(.large)
        switch part {
        case .overview:
            Timeline(match: match)
            if let mine = match.mine { Card(title: "Your match", inset: .rows) { StatGrid(facts: mine.top + mine.rest) } }
            Rating(match: match)
            if let touches = match.touches { TouchMap(touches: touches) }
            else if match.mine != nil { Card(title: "Touch map") { Text("Places were not recorded for this match.").foregroundStyle(Theme.secondary) } }
        case .teams:
            if match.teams.allSatisfy(\.men.isEmpty) { Card { Text("The line-ups of this match were not kept.").foregroundStyle(Theme.secondary) } }
            else { ForEach(match.teams, id: \.home) { LineUp(team: $0) } }
        case .stats:
            if match.stats.isEmpty { Card { Text("The stats of this match were not kept.").foregroundStyle(Theme.secondary) } }
            else { Stats(match: match) }
        }
    }
}

// MARK: - Overview

private struct Timeline: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var clock = 52.0
    let match: MatchData

    var body: some View {
        Card(title: "Timeline", inset: .rows) {
            if !textSize.isAccessibilitySize { picture.padding(.top, 6).padding(.bottom, 14).accessibilityHidden(true) }   // the rows say the same
            if match.events.isEmpty { Text("No goals").foregroundStyle(Theme.secondary).frame(minHeight: 48) }
            ForEach(Array(match.events.enumerated()), id: \.offset) { index, event in
                if index > 0 || !textSize.isAccessibilitySize { Line() }
                row(event)
            }
        }
    }

    /// The home side's goals above the line and the away side's below it. The white part of the line is his time on the pitch.
    private var picture: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                VStack(spacing: 6) {
                    ClubBadge(name: match.score.home, clubId: match.score.homeId, size: 26)
                    ClubBadge(name: match.score.away, clubId: match.score.awayId, size: 26)
                }
                GeometryReader { space in
                    let width = space.size.width, middle = 29.0
                    Capsule().fill(Theme.fill).frame(width: width, height: 6).position(x: width / 2, y: middle)
                    if let on = match.on { Capsule().fill(Theme.win).frame(width: width * (on.to - on.from), height: 6).position(x: width * (on.from + on.to) / 2, y: middle) }
                    ForEach(Array(match.events.enumerated()), id: \.offset) { _, event in
                        if let home = event.home {
                            Image(systemName: "soccerball").font(.system(size: 15, weight: event.me ? .bold : .regular)).foregroundStyle(event.me ? .white : Theme.secondary)
                                .position(x: width * event.at, y: home ? middle - 16 : middle + 16)
                        }
                    }
                    ForEach(match.ticks, id: \.label) { Text($0.label).font(.caption2).foregroundStyle(Theme.secondary).fixedSize().position(x: width * $0.at, y: 66) }
                }
                .frame(height: 74)
                .padding(.trailing, 8)
            }
            if match.on != nil { Text("The white line is your time on the pitch.").font(.footnote).foregroundStyle(Theme.secondary) }
        }
    }

    private func row(_ event: MatchData.Event) -> some View {
        let minute = Text(event.minute).font(.subheadline).foregroundStyle(Theme.secondary).monospacedDigit()
        let names = VStack(alignment: .leading, spacing: 0) {
            Text(event.title).fontWeight(event.me && !event.assisted ? .bold : .regular)
            if let text = event.text { Text(text).font(.footnote).fontWeight(event.assisted ? .bold : .regular).foregroundStyle(event.assisted ? .white : Theme.secondary) }
        }
        return Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) { icon(event); minute; Spacer(); score(event) }
                    names
                }
                .padding(.vertical, 14)
            } else {
                HStack(spacing: 12) { minute.frame(width: clock, alignment: .leading); icon(event); names.frame(maxWidth: .infinity, alignment: .leading); score(event) }
                    .padding(.vertical, 8).frame(minHeight: 52)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(event))
        .accessibilityIdentifier("event")
    }

    @ViewBuilder private func icon(_ event: MatchData.Event) -> some View {
        if let home = event.home {
            ClubBadge(name: home ? match.score.home : match.score.away, clubId: home ? match.score.homeId : match.score.awayId, size: 28)
        } else {
            EventMark(event: event)
        }
    }

    @ViewBuilder private func score(_ event: MatchData.Event) -> some View { if let score = event.score { Text(score).fontWeight(.semibold).monospacedDigit().fixedSize() } }

    private func spoken(_ event: MatchData.Event) -> String {
        let minute = event.minute.replacing("'", with: ""), when = minute + (minute == "1" ? " minute, " : " minutes, ")
        guard let home = event.home, let score = event.score else { return when + event.title }
        return when + "goal for \(home ? match.score.home : match.score.away), \(event.title). " + (event.text.map { $0 + ". " } ?? "") + score.replacing("–", with: " to ")
    }
}

private struct Rating: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var name = 92.0
    @ScaledMetric private var number = 56.0
    @State private var open = false
    let match: MatchData

    var body: some View {
        if let rating = match.score.rating { mine(rating) }
        if let best = match.best {
            Card(title: "Best on the pitch", inset: .rows) {
                LinkRow(page: nil, title: best.name, rating: best.rating, strong: best.me, first: true, spoken: "Best on the pitch: \(best.name), \(best.rating.rating)", identifier: "best")
            }
        }
    }

    private func mine(_ rating: Double) -> some View {
        Card(title: "Your rating", inset: .rows) {
            Pair { Text("You").fontWeight(.bold) } trailing: { RatingPill(rating: rating) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Your rating, \(rating.rating)")
                .accessibilityIdentifier("my-rating")
            ForEach(match.warnings, id: \.self) { warning in Line(); Text(warning).padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading) }
            if let verdict = match.verdict {
                Line()
                VStack(alignment: .leading, spacing: 2) {
                    Text("“\(verdict.text)”")
                    Text(verdict.name).font(.footnote).foregroundStyle(Theme.secondary)
                }
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
            }
            if let breakdown = match.breakdown {
                ForEach(breakdown.rows, id: \.label) { side in Line(); bar(side) }
                Line()
                DisclosureGroup(isExpanded: $open) { sums(breakdown) } label: {
                    Text("How it adds up").foregroundStyle(Theme.accent).multilineTextAlignment(.leading).frame(minHeight: 48).accessibilityIdentifier("adds-up")
                }
                .tint(Theme.accent)
            }
        }
    }

    /// From the middle out: to the right for better than usual, to the left for worse.
    private func bar(_ side: MatchData.Side) -> some View {
        let label = Text(side.label), shown = Text(side.shown).fontWeight(.semibold).monospacedDigit()
        let line = GeometryReader { space in
            let half = space.size.width / 2, long = half * min(1, abs(side.score))
            Capsule().fill(Theme.fill).frame(height: 3).position(x: half, y: 8)
            Capsule().fill(side.score < 0 ? Theme.dash : Theme.win).frame(width: long, height: 3).position(x: half + (side.score < 0 ? -long : long) / 2, y: 8)
            Rectangle().fill(Theme.secondary).frame(width: 1, height: 12).position(x: half, y: 8)
        }
        .frame(height: 16)
        return Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) { label; shown; line }.padding(.vertical, 14)
            } else {
                HStack(spacing: 12) { label.lineLimit(1).frame(width: name, alignment: .leading); line; shown.frame(width: number, alignment: .trailing) }.frame(minHeight: 48)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(side.label), \(side.shown)")
        .accessibilityIdentifier("side")
    }

    private func sums(_ breakdown: MatchData.Breakdown) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sum("Starting point", nil, "6.50")
            ForEach(breakdown.rows, id: \.label) { sum($0.label, $0.sum, $0.points) }
            if let extra = breakdown.extra { sum("Standout game", nil, extra) }
            sum("Rating", breakdown.kept ? "Kept between 3 and 10" : nil, breakdown.rating.rating, strong: true)
            Text("Each side of your game counts for more or less depending on your position. A good score adds up to 4 points for its share, a bad one takes off up to 3.")
                .font(.footnote).foregroundStyle(Theme.secondary).padding(.vertical, 12)
        }
    }

    private func sum(_ label: String, _ note: String?, _ value: String, strong: Bool = false) -> some View {
        VStack(spacing: 0) {
            Line()
            Pair {
                VStack(alignment: .leading, spacing: 0) {
                    Text(label)
                    if let note { Text(note).font(.footnote).foregroundStyle(Theme.secondary).monospacedDigit() }
                }
                .multilineTextAlignment(.leading)
            } trailing: { Text(value).monospacedDigit() }
            .fontWeight(strong ? .bold : .regular)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([label, note].compactMap(\.self).joined(separator: " ") + ", " + value)
        .accessibilityIdentifier("sum")
    }
}

// MARK: - Line-ups

private struct LineUp: View {
    let team: MatchData.Team

    var body: some View {
        Card(inset: .rows) {
            LinkRow(page: team.clubNo.map { .club(id: $0, name: team.name) }, title: team.name, note: team.home ? "Home" : "Away", strong: true, first: true) { ClubBadge(name: team.name, clubId: team.clubId, size: 40) }
            rows(team.men.filter { !$0.sub })
            let subs = team.men.filter(\.sub)
            if !subs.isEmpty {
                Line()
                Text("Came on").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary).padding(.top, 16).padding(.bottom, 8).accessibilityAddTraits(.isHeader)
                rows(subs)
            }
        }
    }

    private func rows(_ men: [MatchData.Man]) -> some View {
        ForEach(Array(men.enumerated()), id: \.offset) { _, man in
            LinkRow(page: man.me ? .player(id: nil, name: man.name) : man.id.map { .player(id: $0, name: man.name) }, title: man.name.orYou(man.me), note: man.text, strongNote: man.did, rating: man.rating, strong: man.me, first: false,
                    spoken: "\(man.name.orYou(man.me)), \(man.job), rating \(man.rating.rating). \(man.text.replacing(" · ", with: ", ").replacing("'", with: " minutes"))", identifier: "man") { Mark(text: man.pos, size: 36, style: .caption) }
        }
    }
}

// MARK: - Stats

/// Both sides of every stat, with a line shared out between them: white for the home side, grey for the away side.
private struct Stats: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let match: MatchData

    var body: some View {
        let tall = textSize.isAccessibilitySize, home = match.score.home, away = match.score.away
        Card(title: "Team stats", inset: .rows) {
            if !tall {
                HStack(spacing: 10) {
                    ClubBadge(name: home, clubId: match.score.homeId, size: 28)
                    Text(home).frame(maxWidth: .infinity, alignment: .leading)
                    Text(away).multilineTextAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
                    ClubBadge(name: away, clubId: match.score.awayId, size: 28)
                }
                .font(.subheadline.weight(.semibold))
                .padding(.vertical, 14)
                .accessibilityHidden(true)   // each row says whose its numbers are
            }
            ForEach(match.stats, id: \.label) { stat in
                if !tall || stat.label != match.stats.first?.label { Line() }
                VStack(alignment: .leading, spacing: 8) {
                    if tall {
                        Text(stat.label).foregroundStyle(Theme.secondary)
                        ForEach([(home, stat.home), (away, stat.away)], id: \.0) { club, value in
                            HStack(alignment: .firstTextBaseline) { Text(club); Spacer(); Text(value).fontWeight(.semibold).fixedSize() }
                        }
                    } else {
                        HStack {
                            Text(stat.home).fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading)
                            Text(stat.label).font(.subheadline).foregroundStyle(Theme.secondary).fixedSize()
                            Text(stat.away).fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .trailing)
                        }
                    }
                    GeometryReader { space in
                        HStack(spacing: 4) {
                            Capsule().fill(Theme.win).frame(width: max(0, space.size.width - 4) * stat.share / 100)
                            Capsule().fill(Theme.dash)
                        }
                    }
                    .frame(height: 6)
                }
                .monospacedDigit()
                .padding(.vertical, 12)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(stat.label): \(home) \(stat.home), \(away) \(stat.away)")
                .accessibilityIdentifier("stat")
            }
        }
    }
}
