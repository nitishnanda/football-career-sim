import SwiftUI

/// The pages that open from a name anywhere in the app: NavigationLink(value: Page...) or a LinkRow, inside a Screen.
enum Page: Hashable {
    /// The page of a man in a team, or nothing for one of the U18s, who has no id and no page.
    static func man(_ id: Int?, _ name: String, me: Bool) -> Page? { id == nil && !me ? nil : .player(id: id, name: name) }

    /// Without an id it is the player himself. The name goes along because the game gives the number of a player who stops to a new one.
    case player(id: Int?, name: String)
    case club(id: Int, name: String)
    /// A country, or a European competition.
    case place(key: String, name: String)
    /// The report of a match, by the key the game gave it.
    case match(key: String)
    case inbox
    case message(id: Int)
    /// A season of his own career.
    case season(String)
    case peaks
    case contract
    case compare
    /// The all-time lists of goals, assists and appearances, with me among them.
    case boards
    /// His money, his sponsor and how he lives.
    case life
    /// Every trophy and award, won or still to win.
    case cabinet
    case clubRecords
    case records
    /// Everybody in his team. first is the first team while he is in the U18s.
    case squad(first: Bool)
    /// A competition or a prize: its current round if it is a cup, and its winners by season.
    case history(String)
    case awards
    /// Every match I have had, and my record against each club.
    case matches
    case versus(String)
}

struct PageView: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let page: Page
    /// Whether the title at the top of the page has scrolled away.
    @State private var titleGone = false

    var body: some View {
        ScrollView {
            Group {
                switch page {
                case .player(let id, let name):
                    Loaded(name: "player", params: ["name": name].merging(id.map { ["id": "\($0)"] } ?? [:]) { $1 }, missing: "\(name) is no longer in the game.") { PlayerPage(player: $0) }
                case .club(let id, let name):
                    Loaded(name: "club", params: ["id": "\(id)"], missing: "\(name) is not in this game.") { ClubPage(club: $0) }
                case .place(let key, let name):
                    Loaded(name: "place", params: ["key": key], missing: "\(name) has not started yet.") { PlacePage(place: $0) }
                case .match(let key):
                    Loaded(name: "match", params: ["key": key], missing: "The report of this match is no longer kept.") { MatchPage(match: $0) }
                case .inbox:
                    Loaded(name: "inbox") { InboxPage(inbox: $0) }
                case .message(let id):
                    Loaded(name: "message", params: ["id": "\(id)"], missing: "This message is no longer kept.") { MessagePage(message: $0) }
                case .season(let name):
                    Loaded(name: "career") { SeasonPage(career: $0, name: name) }
                case .peaks:
                    Loaded(name: "career") { (career: CareerData) in PeaksPage(peaks: career.peaks) }
                case .compare:
                    Loaded(name: "career") { ComparePage(career: $0) }
                case .boards:
                    Loaded(name: "boards") { BoardsPage(data: $0) }
                case .cabinet:
                    Loaded(name: "cabinet") { CabinetPage(cabinet: $0) }
                case .records:
                    Loaded(name: "records") { RecordsPage(data: $0) }
                case .clubRecords:
                    Loaded(name: "clubRecords") { ClubRecordsPage(data: $0) }
                case .life:
                    Loaded(name: "life") { LifePage(data: $0) }
                case .contract:
                    Loaded(name: "career") { ContractPage(career: $0) }
                case .squad(let first):
                    Loaded(name: "team", params: first ? ["side": "first"] : [:]) { SquadPage(team: $0) }
                case .history(let name):
                    Loaded(name: "winners", params: ["name": name]) { HistoryPage(name: name, history: $0) }
                case .matches:
                    Loaded(name: "matches") { MatchesPage(history: $0) }
                case .versus(let name):
                    Loaded(name: "matches") { VersusPage(history: $0, name: name) }
                case .awards:
                    Loaded(name: "winners") { AwardsPage(winners: $0) }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.padding)
            .padding(.bottom, 24)
        }
        .scrollEdgeEffectStyle(.hard, for: .top)
        .onPreferenceChange(TitleGone.self) { titleGone = $0 }
        .background(Theme.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {   // takes the place of the system's title: the page starts with it, where a long name has room at every text size
                ZStack { if titleGone { Text(title).font(.headline).lineLimit(1).accessibilityIdentifier("bar-title") } }
                    .animation(titleGone && !calm ? .easeOut(duration: 0.2) : nil, value: titleGone)   // it leaves at once, so the two are never there together
            }
        }
    }

    private var title: String { switch page { case .player(_, let name), .club(_, let name), .place(_, let name): name; case .match: "Match report"; case .inbox: "Inbox"; case .message: "Message"; case .season(let name): name; case .peaks: "When you peak"; case .contract: "Contract and transfers"; case .compare: "Compare seasons"; case .boards: "All-time lists"; case .life: "Money and life"; case .cabinet: "Trophy cabinet"; case .clubRecords: "Club records"; case .records: "Records"; case .squad: "Full squad"; case .history(let name): name; case .awards: "Awards"; case .matches: "Matches"; case .versus(let name): name } }
}

// MARK: - The pages. Every text comes ready-made from GAME.view('player'), 'club' and 'place'

private struct PlayerPage: View {
    let player: PlayerData

    var body: some View {
        PageTitle(title: player.name, note: player.summary)
        Card(inset: .rows) {
            LinkRow(page: .club(id: player.club.id, name: player.club.name), title: player.club.name, note: player.club.text, first: true) { ClubBadge(name: player.club.name, clubId: player.club.clubId, size: 40) }
            ForEach(player.facts, id: \.label) { Row(label: $0.label, value: $0.value) }
        }
        Card(title: "This season", inset: .rows) { Tiles(facts: player.stats); ForEach(player.more, id: \.label) { Row(label: $0.label, value: $0.value) } }
        Card(title: "Attributes", inset: .rows) { ForEach(player.attributes, id: \.label) { Row(label: $0.label, value: $0.value, first: $0.label == player.attributes.first?.label) } }
    }
}

private struct ClubPage: View {
    let club: ClubData

    var body: some View {
        PageTitle(title: club.name, note: club.summary, badge: club)
        Card(inset: .rows) { Tiles(facts: club.stats); ForEach(club.facts, id: \.label) { Row(label: $0.label, value: $0.value) } }
        if !club.next.isEmpty { ClubCard(title: "Next in the league", clubs: club.next) }
        if !club.results.isEmpty {
            Card(title: "League results", inset: .rows) {
                ForEach(Array(club.results.enumerated()), id: \.offset) { index, match in
                    LinkRow(page: .club(id: match.id, name: match.name), title: match.name, note: match.text, value: "\(match.gf)–\(match.ga)", first: index == 0,
                            spoken: "\(["W": "Won", "L": "Lost"][match.result] ?? "Drew") \(match.gf) to \(match.ga) against \(match.name), \(match.text.replacing(" · ", with: ", "))") {
                        Mark(text: match.result, size: 28, style: .footnote, light: match.result == "W")
                    }
                }
            }
        }
        Card(title: "Squad", inset: .rows) {
            ForEach(Array(club.squad.enumerated()), id: \.offset) { index, man in
                LinkRow(page: .player(id: man.id, name: man.name), title: man.name.orYou(man.me), note: man.text, value: "\(man.ovr)", strong: man.me, first: index == 0,
                        spoken: "\(man.name.orYou(man.me)), \(man.job), \(man.text), overall \(man.ovr)") { Mark(text: man.pos, size: 36, style: .caption) }
            }
        }
    }
}

private struct PlacePage: View {
    let place: PlaceData

    var body: some View {
        PageTitle(title: place.name)
        ForEach(Array(place.groups.enumerated()), id: \.offset) { ClubCard(title: $1.name, clubs: $1.clubs) }
    }
}

// MARK: - Parts

/// True once the title of a page is behind the bar.
private struct TitleGone: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

/// The name at the top of a page, with a line about it. VoiceOver reads them as one heading.
struct PageTitle: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let title: String
    var note: String?
    var badge: ClubData?
    @State private var gone = false

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 14))
        layout {
            if let badge { ClubBadge(name: badge.name, clubId: badge.clubId, size: 60) }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).display(42, .largeTitle)
                    .onGeometryChange(for: Bool.self) { $0.frame(in: .scrollView).maxY <= 0 } action: { gone = $0 }   // zero is the bottom of the bar
                    .opacity(gone ? 0 : 1)   // or it shines through the bar, behind the name there
                if let note { Text(note.stacked(textSize)).font(.subheadline).foregroundStyle(Theme.secondary) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([title, note?.replacing(" · ", with: ", ")].compactMap(\.self).joined(separator: ", "))
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("page-title")
        .preference(key: TitleGone.self, value: gone)
    }
}

/// A card with the first few of a list, and a button for the rest.
struct ShortList<Item, RowView: View>: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let title: String
    let items: [Item]
    let limit: Int
    let all: String
    @ViewBuilder let row: (Item, Bool) -> RowView
    @State private var open = false

    var body: some View {
        Card(title: title, inset: .rows) {
            ForEach(Array(items.prefix(open ? items.count : limit).enumerated()), id: \.offset) { index, item in
                row(item, index == 0)
            }
            if items.count > limit {
                Line()
                Button { withAnimation(calm ? nil : .snappy) { open.toggle() } } label: {
                    Text(open ? "Show fewer" : all).fontWeight(.semibold).foregroundStyle(Theme.accent).multilineTextAlignment(.leading)
                        .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 48, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("more-" + title)
            }
        }
    }
}

/// Clubs with their logos, each a way to its page.
struct ClubCard: View {
    var title: String?
    let clubs: [ClubLink]

    var body: some View {
        Card(title: title, inset: .rows) {
            ForEach(Array(clubs.enumerated()), id: \.offset) { index, club in
                LinkRow(page: .club(id: club.id, name: club.name), title: club.name, note: club.text, first: index == 0) { ClubBadge(name: club.name, clubId: club.clubId, size: 36) }
            }
        }
    }
}

/// Something to tap that opens a page, or just shows what is inside when there is none. VoiceOver reads it as one item.
struct PageLink<Label: View>: View {
    let page: Page?
    let spoken: String
    let identifier: String
    @ViewBuilder var label: Label

    var body: some View {
        if let page {
            NavigationLink(value: page) { label.contentShape(.rect) }.buttonStyle(.plain).accessibilityLabel(spoken).accessibilityIdentifier(identifier)
        } else {
            label.accessibilityElement(children: .ignore).accessibilityLabel(spoken).accessibilityIdentifier(identifier)
        }
    }
}

/// What shows that a line opens a page.
struct Arrow: View {
    var body: some View { Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.dash).accessibilityHidden(true) }
}

/// A line of a list that opens a page: a badge or mark, a name with a note under it, a value, and an arrow. VoiceOver reads it as one item.
struct LinkRow<Leading: View>: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let page: Page?
    let title: String
    var note: String?
    /// The part of the note that stands out.
    var strongNote: String?
    var value: String?
    /// A match rating in place of the value.
    var rating: Double?
    var strong = false
    var first = false
    /// What VoiceOver says when it is more than the title and the note.
    var spoken: String?
    /// What the tests find it by, when it is not the title.
    var identifier: String?
    @ViewBuilder var leading: Leading

    var body: some View {
        VStack(spacing: 0) {
            if !first { Line() }
            PageLink(page: page, spoken: spoken ?? [title, note?.replacing(" · ", with: ", ")].compactMap(\.self).joined(separator: ", "), identifier: identifier ?? "link-" + title) {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 8) {
                        if Leading.self != EmptyView.self || value != nil || rating != nil {
                            HStack(spacing: 12) { leading; number; Spacer(); arrow }   // not beside the name, which needs the whole width
                            names
                        } else { HStack(spacing: 12) { names; arrow } }
                    }
                    .padding(.vertical, 14)
                } else {
                    HStack(spacing: 12) { leading; names; number; arrow }.padding(.vertical, 8).frame(minHeight: 60)
                }
            }
            .accessibilityInputLabels([title])
        }
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).fontWeight(strong ? .bold : .regular)
            if let note { Text(marked(note)).font(.footnote).foregroundStyle(Theme.secondary) }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func marked(_ note: String) -> AttributedString {
        var text = AttributedString(note.stacked(textSize))
        if let strongNote, let range = text.range(of: strongNote.stacked(textSize)) {
            text[range].font = .footnote.bold()
            text[range].foregroundColor = .white
        }
        return text
    }

    @ViewBuilder private var number: some View { if let rating { RatingPill(rating: rating) } else if let value { Text(value).fontWeight(.semibold).monospacedDigit().fixedSize() } }

    @ViewBuilder private var arrow: some View { if page != nil { Arrow() } }
}

extension LinkRow where Leading == EmptyView {
    init(page: Page?, title: String, note: String? = nil, value: String? = nil, rating: Double? = nil, strong: Bool = false, first: Bool, spoken: String? = nil, identifier: String? = nil) {
        self.init(page: page, title: title, note: note, value: value, rating: rating, strong: strong, first: first, spoken: spoken, identifier: identifier) { EmptyView() }
    }
}

/// Three or four numbers side by side, or a row each when the text is very large.
struct Tiles: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let facts: [Fact]

    var body: some View {
        if textSize.isAccessibilitySize {
            ForEach(facts, id: \.label) { Row(label: $0.label, value: $0.value, first: $0.label == facts.first?.label) }
        } else {
            HStack(spacing: 0) {
                ForEach(facts, id: \.label) { fact in
                    VStack(spacing: 0) {
                        Text(fact.value).display(36).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                        Text(fact.label).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.top, 16)
            .padding(.bottom, 14)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(facts.map { "\($0.label) \($0.value == "–" ? "none yet" : $0.value)" }.joined(separator: ", "))
        }
    }
}

/// Numbers in a tight grid, three to a line, or a row each when the text is very large.
struct StatGrid: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let facts: [Fact]

    var body: some View {
        if textSize.isAccessibilitySize {
            ForEach(facts, id: \.label) { Row(label: $0.label, value: $0.value, first: $0.label == facts.first?.label).accessibilityIdentifier("my-stat") }
        } else {
            Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 12) {
                ForEach(Array(stride(from: 0, to: facts.count, by: 3)), id: \.self) { start in
                    GridRow {
                        ForEach(start..<start + 3, id: \.self) { if $0 < facts.count { cell(facts[$0]) } else { Color.clear.frame(height: 0) } }   // three columns, however few there are
                    }
                }
            }
            .padding(.top, 6)
        }
    }

    private func cell(_ fact: Fact) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(fact.value).display(32).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
            Text(fact.label).font(.footnote).foregroundStyle(Theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(fact.label), \(fact.value)")
        .accessibilityIdentifier("my-stat")
    }
}

/// A position, a result or a number in a circle, which grows with the text.
struct Mark: View {
    let text: String
    @ScaledMetric private var size: CGFloat
    let style: Font.TextStyle
    let light: Bool

    init(text: String, size: CGFloat, style: Font.TextStyle, light: Bool = false) {
        self.text = text; self.style = style; self.light = light
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
    }

    var body: some View {
        Text(text).font(.system(style).bold()).monospacedDigit().foregroundStyle(light ? .black : .white).lineLimit(1).minimumScaleFactor(0.7)
            .frame(width: size, height: size)
            .background(light ? Theme.win : Theme.fill, in: .circle)
    }
}

extension String {
    func orYou(_ me: Bool) -> String { me ? self + " (you)" : self }
}
