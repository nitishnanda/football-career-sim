import SwiftUI

/// The League tab, from docs/plan/mockup/League.dc.html. Every text comes ready-made from GAME.view('league').
/// At the accessibility text sizes the parts that sit side by side go under each other instead.
struct LeagueView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var width: CGFloat = 0
    @State private var part = Part.table
    @State private var competition: Int?   // nil is the league he plays in, which is the U18 one while he is there
    @State private var round: Int?         // nil is the next round and the last one
    @State private var header: Header?

    enum Part: String, CaseIterable { case table = "Table", matches = "Matches", leaders = "Leaders", cups = "Cups" }
    private struct Header: Equatable { var name: String; var when: String }

    private var params: [String: String] {
        var params: [String: String] = [:]
        if let competition { params["lg"] = "\(competition)" }
        if let round { params["round"] = "\(round)" }
        return params
    }

    var body: some View {
        Screen(title: header?.name ?? "League", subtitle: textSize.isAccessibilitySize ? nil : header?.when, titleMode: .inline) {
            Loaded(name: "league", params: params) { (league: LeagueData) in
                let big = textSize.isAccessibilitySize   // then the title is too big for the bar
                // iOS hides an item that is too wide behind a "…", so in the bar the title gets just the room next to the player's button
                let title = TitleMenu(league: league, width: big ? nil : max(0, width - 112)) { competition = $0; round = nil }
                let parts = Part.allCases.filter { $0 != .cups || !league.youth }
                VStack(alignment: .leading, spacing: 16) {
                    if big {
                        VStack(alignment: .leading, spacing: 4) {
                            title
                            Text(league.when.stacked(textSize)).accessibilityLabel(league.when).font(.subheadline).foregroundStyle(Theme.secondary)
                        }
                    }
                    Picker("Show", selection: $part) { ForEach(parts, id: \.self) { Text($0.rawValue) } }
                        .pickerStyle(.segmented)
                        .controlSize(.large)
                    VStack(alignment: .leading, spacing: 28) {
                        switch part {
                        case .table: TablePart(league: league)
                        case .matches: MatchesPart(league: league, round: $round)
                        case .leaders: LeadersPart(league: league)
                        case .cups: CupsPart(league: league)
                        }
                    }
                }
                .onChange(of: Header(name: league.name, when: league.when), initial: true) { header = $1; if !parts.contains(part) { part = .table } }
                .toolbar(removing: .title)   // the menu takes its place: in the system's own title spots it is centred, or shown twice after a scroll
                .toolbar {
                    if !big {
                        ToolbarItem(placement: .topBarLeading) { title.padding(.leading, -10) }.sharedBackgroundVisibility(.hidden)   // without the bar's own inset
                    }
                }
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

/// The title, which is also the menu of competitions: his own country's divisions, the other countries behind a name each, then Europe.
private struct TitleMenu: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var circle = 30.0
    let league: LeagueData
    let width: CGFloat?
    let pick: (Int) -> Void

    var body: some View {
        Menu { competitions } label: {
            HStack(spacing: 10) {
                Text(league.name).font(.largeTitle.bold()).foregroundStyle(.white).multilineTextAlignment(.leading).lineLimit(textSize.isAccessibilitySize ? nil : 1).minimumScaleFactor(0.6)
                Image(systemName: "chevron.down").font(.subheadline.bold()).foregroundStyle(Theme.accent).frame(width: circle, height: circle).background(Theme.fill, in: .circle)
            }
            .frame(width: width, alignment: .leading).frame(minHeight: Theme.tap).contentShape(.rect)
        }
        .menuOrder(.fixed)
        .accessibilityLabel("Competition")
        .accessibilityValue(league.name)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("competition")
    }

    @ViewBuilder private var competitions: some View {
        let countries = league.countries
        if let home = countries.first { choices(home.leagues) }
        ForEach(countries.dropFirst().dropLast(), id: \.name) { country in
            Menu(country.name) { choices(country.leagues) }
        }
        if let europe = countries.last { choices(europe.leagues) }
    }

    private func choices(_ leagues: [LeagueData.League]) -> some View {
        Picker("Competition", selection: Binding { league.id } set: { pick($0) }) { ForEach(leagues, id: \.id) { Text($0.name).tag($0.id) } }
            .pickerStyle(.inline)
            .labelsHidden()
    }
}

// MARK: - Table

private struct TablePart: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .subheadline) private var place = 28.0
    @ScaledMetric(relativeTo: .subheadline) private var game = 23.0
    @ScaledMetric(relativeTo: .subheadline) private var number = 37.0
    let league: LeagueData

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(league.tables.enumerated()), id: \.offset) { index, table in
                if let name = table.name { Heading(name).padding(.top, index > 0 ? 12 : 0) }
                card(table.places)
            }
            if let note = league.tableNote { Note(note) }
        }
    }

    private func card(_ places: [LeagueData.Place]) -> some View {
            VStack(spacing: 0) {
                if !textSize.isAccessibilitySize {
                    columns(Text("#"), Text("Club"), ["W", "D", "L"], "GD", "Pts", quiet: Theme.secondary, strong: .semibold)
                        .font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                        .padding(.top, 12).padding(.bottom, 8)
                        .accessibilityHidden(true)   // each row says what its numbers are
                }
                ForEach(Array(places.enumerated()), id: \.element.pos) { index, place in
                    row(place, next: places.indices.contains(index + 1) ? places[index + 1] : nil)
                }
            }
            .card()
            .clipShape(.rect(cornerRadius: Theme.radius))
    }

    /// quiet is for the numbers that matter less: everything but the points.
    private func columns(_ position: Text, _ club: some View, _ games: [String], _ difference: String, _ points: String, quiet: Color, strong: Font.Weight) -> some View {
        HStack(spacing: 0) {
            position.foregroundStyle(quiet).frame(width: place, alignment: .leading)
            club.frame(maxWidth: .infinity, alignment: .leading)
            ForEach(Array(games.enumerated()), id: \.offset) { Text($1).foregroundStyle(quiet).frame(width: game, alignment: .trailing) }
            Text(difference).foregroundStyle(quiet).frame(width: number, alignment: .trailing)
            Text(points).fontWeight(strong).frame(width: number, alignment: .trailing)
        }
        .monospacedDigit()
        .padding(.horizontal, Theme.padding)
    }

    private func row(_ place: LeagueData.Place, next: LeagueData.Place?) -> some View {
        let difference = place.gd.formatted(.number.sign(strategy: .always(includingZero: false)))
        let spoken = "Number \(place.pos), \(place.club), \(place.pts) point\(place.pts == 1 ? "" : "s"), won \(place.w), drawn \(place.d), lost \(place.l), goal difference \(difference)"
            + (place.zone.map { ". \($0)" } ?? "") + (place.me ? ". Your club" : "")
        return PageLink(page: .club(id: place.clubNo, name: place.club), spoken: spoken, identifier: "league-row") {
            VStack(spacing: 0) {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(place.pos)  \(place.club)")
                        Text("\(place.pts)\u{a0}\(place.pts == 1 ? "pt" : "pts"), GD\u{a0}\(difference), \(place.w)W\u{a0}\(place.d)D\u{a0}\(place.l)L").foregroundStyle(place.me ? .white : Theme.secondary)
                    }
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Theme.padding).padding(.vertical, 12)
                } else {
                    let name = HStack(spacing: 8) { ClubLogo(clubId: place.clubId); Text(place.club) }
                    columns(Text("\(place.pos)"), name, [place.w, place.d, place.l].map(String.init), difference, "\(place.pts)",
                            quiet: place.me ? .white : Theme.secondary, strong: place.me ? .bold : .semibold)
                        .padding(.vertical, 11).frame(minHeight: Theme.tap)
                }
                if let next {
                    if next.zone == place.zone { Line() } else { Rectangle().fill(Theme.dash).frame(height: 1.5) }
                }
            }
            .font(.subheadline)
            .fontWeight(place.me ? .bold : .regular)
            .background(place.me ? Theme.fill : .clear, in: Rectangle())   // without a shape iOS rounds it like the card
        }
    }
}

// MARK: - Matches

private struct MatchesPart: View {
    let league: LeagueData
    @Binding var round: Int?

    var body: some View {
        let days = league.matchdays
        ForEach(Array(days.enumerated()), id: \.element.round) { index, day in
            VStack(alignment: .leading, spacing: 10) {
                if index == 0 { RoundPicker(rounds: league.rounds, shown: day.round, name: day.name, round: $round) } else { Heading(day.name) }
                MatchCard(matches: day.matches)
            }
        }
        if days.isEmpty { Card { Text("No matches yet.").foregroundStyle(Theme.secondary) } }
        if let note = league.matchNote { Note(note) }
    }
}

/// The heading of the round, which is also the menu of all rounds, with the one before and the one after next to it.
private struct RoundPicker: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let rounds: [LeagueData.Round]
    let shown: Int
    let name: String
    @Binding var round: Int?

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            Menu {
                Picker("Round", selection: $round) {
                    Text("Next and last").tag(Int?.none)
                    ForEach(rounds, id: \.round) { Text($0.name).tag(Optional($0.round)) }
                }
                .pickerStyle(.inline).labelsHidden()
            } label: {
                HStack(spacing: 8) {
                    Text(name).font(.title2.bold()).foregroundStyle(.white).multilineTextAlignment(.leading)
                    Image(systemName: "chevron.down").font(.footnote.bold()).foregroundStyle(Theme.accent)
                }
                .frame(minHeight: Theme.tap).contentShape(.rect)
            }
            .menuOrder(.fixed)
            .accessibilityLabel("Round")
            .accessibilityValue(name)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("round")
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                step("Previous round", "chevron.left", shown - 1)
                step("Next round", "chevron.right", shown + 1)
            }
        }
    }

    private func step(_ label: String, _ icon: String, _ to: Int) -> some View {
        let there = rounds.contains { $0.round == to }
        return Button { round = to } label: {
            Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(there ? Theme.accent : Theme.divider).frame(width: Theme.tap, height: Theme.tap).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!there)
        .accessibilityLabel(label)
        .accessibilityIdentifier(label)
    }
}

private struct MatchCard: View {
    let matches: [LeagueData.Match]

    var body: some View {
        Card(inset: .rows) {
            ForEach(Array(matches.enumerated()), id: \.offset) { index, match in
                if index > 0 { Line() }
                MatchRow(match: match)
            }
        }
    }
}

private struct MatchRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var middle = 48.0
    let match: LeagueData.Match

    var body: some View {
        VStack(spacing: 2) {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    club(match.home, match.homeNo) { tall(match.home, match.hg) }
                    club(match.away, match.awayNo) { tall(match.away, match.ag) }
                    if match.hg == nil { Text(match.played ? "Played" : "Not played yet").foregroundStyle(Theme.secondary) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                HStack(spacing: 0) {
                    club(match.home, match.homeNo) { Text(match.home).frame(maxWidth: .infinity, alignment: .trailing); ClubLogo(clubId: match.homeId) }.multilineTextAlignment(.trailing)
                    score.frame(width: middle)
                    club(match.away, match.awayNo) { ClubLogo(clubId: match.awayId); Text(match.away).frame(maxWidth: .infinity, alignment: .leading) }.multilineTextAlignment(.leading)
                }
            }
            if let note = match.note { Text(note).font(.footnote).foregroundStyle(Theme.secondary).frame(maxWidth: .infinity, alignment: textSize.isAccessibilitySize ? .leading : .center) }
        }
        .fontWeight(match.me ? .bold : .regular)
        .padding(.bottom, match.note == nil ? 0 : 6)
        .padding(.vertical, textSize.isAccessibilitySize ? 14 : 0)
        .accessibilityElement(children: .combine)   // VoiceOver offers the two pages as actions
        .accessibilityLabel(spoken)
        .accessibilityIdentifier("match-row")
    }

    @ViewBuilder private var score: some View {
        if let hg = match.hg, let ag = match.ag { Text("\(hg)–\(ag)").fontWeight(.semibold).monospacedDigit() }
        else { Text(match.played ? "played" : "v").font(match.played ? .footnote : .body).fontWeight(match.played ? .regular : .semibold).foregroundStyle(Theme.secondary) }
    }

    /// One of the two clubs, with everything on its side of the score to tap.
    private func club(_ name: String, _ number: Int, @ViewBuilder _ label: () -> some View) -> some View {
        NavigationLink(value: Page.club(id: number, name: name)) { HStack(spacing: 6, content: label).padding(.vertical, 6).frame(minHeight: 48).contentShape(.rect) }
            .buttonStyle(.plain)
            .accessibilityLabel(name)
    }

    private func tall(_ club: String, _ goals: Int?) -> some View {
        HStack(alignment: .firstTextBaseline) { Text(club); Spacer(); if let goals { Text("\(goals)").fontWeight(.semibold).monospacedDigit() } }
    }

    private var spoken: String {
        let what = if let hg = match.hg, let ag = match.ag { "\(match.home) \(hg), \(match.away) \(ag)" } else { "\(match.home) against \(match.away), " + (match.played ? "played" : "not played yet") }
        return what + (match.note.map { ". \($0)" } ?? "")
    }
}

// MARK: - Leaders

private struct LeadersPart: View {
    let league: LeagueData

    var body: some View {
        let leaders = league.leaders
        list("Goals", leaders.goals.prefix(5)) { "\(Int($0))" }
        // the game counts only goals in Europe, and has no ratings of the other U18 teams
        if league.id < 100 || league.youth { list("Assists", leaders.assists.prefix(5)) { "\(Int($0))" } }
        if league.id < 100 {
            list("Average rating", leaders.rating.prefix(3)) { $0.formatted(.number.precision(.fractionLength(2))) }
        }
        race("Ballon d'Or race", league.race, of: "ten", note: "The chance of winning it as things stand, for players in the top divisions. The goals and assists are from the league. European trophies and Champions League knockout ties count for more than domestic form. A league title adds less than winning the Champions League.")
        race("Young Player race", league.young, of: "eight", note: "The best players of 21 or under in the top divisions, on their league form this season. The percentages compare the first eight.")
    }

    /// The first five, and the player himself wherever he is. Nothing when it is too early in the season to tell.
    @ViewBuilder private func race(_ title: String, _ men: [LeagueData.Runner], of size: String, note: String) -> some View {
        if !men.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Card(title: title, inset: .rows) {
                    ForEach(men.filter { $0.rank <= 5 || $0.me }, id: \.rank) { man in
                        LeaderRow(rank: man.rank, id: man.id, name: man.name, club: man.club, clubId: man.clubId, value: man.pct.map { "\($0)%" } ?? "–", me: man.me,
                                  note: "\(man.goals) goal\(man.goals == 1 ? "" : "s") · \(man.assists) assist\(man.assists == 1 ? "" : "s")", outside: size)
                    }
                }
                Note(note)
            }
        }
    }

    private func list(_ title: String, _ men: ArraySlice<LeagueData.Leader>, value: @escaping (Double) -> String) -> some View {
        Card(title: title, inset: .rows) {
            if men.isEmpty { Text("Nothing yet").foregroundStyle(Theme.secondary).padding(.vertical, 12).frame(minHeight: 48) }
            ForEach(Array(men.enumerated()), id: \.offset) { LeaderRow(rank: $0 + 1, id: $1.id, name: $1.name, club: $1.club, clubId: $1.clubId, value: value($1.value), me: $1.me) }
        }
    }
}

private struct LeaderRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .footnote) private var circle = 28.0
    let rank: Int
    let id: Int?
    let name: String
    let club: String
    let clubId: Int?
    let value: String
    let me: Bool
    var note: String?
    /// How many a race is between, for a player who is not one of them.
    var outside = "ten"

    var body: some View {
        VStack(spacing: 0) {
            if rank > 1 { Line() }
            PageLink(page: page, spoken: ["Number \(rank)", name, club, note?.replacing(" · ", with: ", "), value == "–" ? "outside the top \(outside)" : value].compactMap(\.self).joined(separator: ", ") + (me ? ". You" : ""), identifier: "leader-row") {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 8) { HStack(spacing: 12) { place; Spacer(minLength: 0); number; arrow }; names }.padding(.vertical, 14)
                } else {
                    HStack(spacing: 12) { place; names.frame(maxWidth: .infinity, alignment: .leading); number; arrow }.padding(.vertical, 8).frame(minHeight: 60)
                }
            }
            .fontWeight(me ? .bold : .regular)
        }
    }

    private var page: Page? { .man(id, name, me: me) }

    @ViewBuilder private var arrow: some View { if page != nil { Arrow() } }

    private var place: some View { Text("\(rank)").font(.footnote.bold()).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 2).frame(width: circle, height: circle).background(Theme.fill, in: .circle) }

    private var number: some View { Text(value).fontWeight(me ? .bold : .semibold).monospacedDigit().fixedSize() }

    private var names: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name)
            HStack(spacing: 6) { ClubLogo(clubId: clubId, size: 16); Text(club) }.font(.footnote).foregroundStyle(Theme.secondary)
            if let note { Text(note.stacked(textSize)).font(.footnote).foregroundStyle(Theme.secondary) }
        }
    }
}

// MARK: - Cups

private struct CupsPart: View {
    let league: LeagueData

    var body: some View {
        ForEach(league.cups, id: \.name) { cup in
            Card(title: cup.name, inset: .rows) {
                ForEach(Array(cup.rows.enumerated()), id: \.offset) { CupLine(line: $1, first: $0 == 0) }
                if let draw = league.cup, draw.name == cup.name, !draw.ties.isEmpty { DrawList(draw: draw) }
            }
        }
        if league.cups.isEmpty { Card { Text("The cups start with the season.").foregroundStyle(Theme.secondary) } }
    }
}

private struct CupLine: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let line: LeagueData.Line
    let first: Bool

    var body: some View {
        VStack(spacing: 0) {
            if !first { Line() }
            PageLink(page: line.club.map { .club(id: $0.id, name: $0.name) }, spoken: [line.title, line.text, line.value].compactMap(\.self).joined(separator: ", "), identifier: "cup-row") {
                Pair {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(line.title)
                        if let text = line.text { Text(text).font(.footnote).foregroundStyle(Theme.secondary) }
                    }
                    .multilineTextAlignment(.leading)
                } trailing: {
                    HStack(spacing: 12) {
                        Text(line.value).fontWeight(line.text == nil ? .regular : .semibold).foregroundStyle(line.text == nil ? Theme.secondary : .white).monospacedDigit()
                        if line.club != nil { Arrow() }
                    }
                }
                .frame(minHeight: line.text == nil ? 48 : 60)
            }
        }
    }
}

/// The ties of the round a cup is in, once asked for.
private struct DrawList: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let draw: LeagueData.Draw
    @State private var open = false

    var body: some View {
        Line()
        Button { withAnimation(calm ? nil : .snappy) { open.toggle() } } label: {
            Text((open ? "Hide the " : "Show the ") + (draw.round ?? "round").lowercased() + (draw.ties.count == 1 ? "" : " matches")).fontWeight(.semibold).foregroundStyle(Theme.accent).multilineTextAlignment(.leading)
                .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("draw")
        if open { ForEach(Array(draw.ties.enumerated()), id: \.offset) { Line(); MatchRow(match: $1) } }
    }
}

// MARK: - Parts

private struct Note: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.footnote).foregroundStyle(Theme.secondary) }
}

/// The logo next to a club's name in a list. With logos off there is nothing: initials would be too small to read.
private struct ClubLogo: View {
    let clubId: Int?
    var size: CGFloat = 20

    var body: some View {
        if let url = ClubBadge.logo(clubId) {
            ZStack { if let picture = Badges.shared.pictures[url] { Image(uiImage: picture).resizable().scaledToFit() } }
                .frame(width: size, height: size).accessibilityHidden(true)
                .task(id: url) { await Badges.shared.load(url) }
        }
    }
}
