import SwiftUI

/// The Career tab: his overall through the years, and everything that belongs to it. At the accessibility text sizes the parts that sit side by side go under each other instead.
struct CareerView: View {
    var body: some View {
        Screen(title: "Career", titleMode: .inlineLarge) {
            Loaded(name: "career") { CareerContent(career: $0) }
        }
    }
}

struct CareerContent: View {
    let career: CareerData
    /// The season he picked on the line. Nil is the newest one, also when another has begun.
    @State private var picked: String?

    var body: some View {
        let line = Array(career.seasons.filter { $0.ovr != nil }.reversed()), shown = line.firstIndex { $0.season == picked } ?? line.count - 1
        VStack(alignment: .leading, spacing: 16) {
            Player(career: career).padding(.top, 6)
            if line.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("No overall yet").display(28, .title2)
                    Text("You get one with the U18s, at 15.").foregroundStyle(Theme.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("overall")
                if let year = career.seasons.first { SeasonCard(season: year, keeper: career.keeper) }
            } else {
                Overall(season: line[shown], before: shown > 0 ? line[shown - 1] : nil, peak: career.peak, big: shown != line.count - 1)
                CareerLine(seasons: line, shown: shown) { picked = line[$0].season }
                    .sensoryFeedback(.selection, trigger: picked) { $1 != nil }
                SeasonCard(season: line[shown], keeper: career.keeper)
                CareerBars(seasons: line, shown: shown, keeper: career.keeper)
            }
        }
        .onChange(of: career.seasons.first?.season) { picked = nil }
        if !career.rivals.isEmpty {
            Card(title: "Rivals", inset: .rows) {
                ForEach(Array(career.rivals.enumerated()), id: \.element.id) { at, rival in
                    LinkRow(page: .player(id: rival.id, name: rival.name), title: rival.name, note: "\(rival.club) · \(rival.age) · \(rival.goals) goal\(rival.goals == 1 ? "" : "s"), \(rival.assists) assist\(rival.assists == 1 ? "" : "s") this season",
                            value: "\(rival.ovr)", first: at == 0, spoken: "\(rival.name), \(rival.club), age \(rival.age), overall \(rival.ovr)", identifier: "rival") {
                        ClubBadge(name: rival.club, clubId: rival.clubId, size: 40)
                    }
                }
            }
        }
        Chase(title: "To chase", chase: career.chase.filter { !$0.broken })
        Chase(title: "Records broken", chase: career.chase.filter(\.broken))
        Trophies(trophies: career.trophies)
        Attributes(attributes: career.attributes)
        AllTime(career: career)
        LinkRow(page: .cabinet, title: "Trophy cabinet", first: false)
        LinkRow(page: .life, title: "Money and life", first: false)
        LinkRow(page: .clubRecords, title: "Club records", first: false)
        if career.feats > 0 { LinkRow(page: .records, title: "Records", first: false) }
        LinkRow(page: .boards, title: "All-time lists", first: false)
        LinkRow(page: .contract, title: "Contract and transfers", first: false)
        LinkRow(page: .matches, title: "Matches and head-to-head", first: false)
        if career.seasons.count > 1 { LinkRow(page: .compare, title: "Compare seasons", first: false) }
    }
}

/// His card: who he is and what he is rated, with how he is today when that is out of the ordinary.
/// Before the U18s he has no rating, so it is only his name and position.
private struct Player: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(Engine.self) private var engine
    let career: CareerData

    var body: some View {
        let about = career.position + " · " + career.country.name, today = career.injured ?? (engine.season?.phase == "retired" ? career.when : nil)
        let latest = career.seasons.first { $0.ovr != nil }, big = textSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: 12) {
            if let latest {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: -6) {
                        Text("\(career.ovr)").display(80, .largeTitle).monospacedDigit().foregroundStyle(Theme.accent)
                        Text("overall").font(.footnote.weight(.semibold)).foregroundStyle(Theme.secondary)
                    }
                    Spacer(minLength: 0)
                    if !big {
                        ClubBadge(name: career.country.name, clubId: career.country.badge, size: 48)
                        ClubBadge(name: latest.club, clubId: latest.clubId, size: 48)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(career.name).display(name: career.name, 40)
                Text((latest == nil ? about : [career.about, latest?.club ?? ""].joined(separator: " · ")).stacked(textSize)).font(.subheadline).foregroundStyle(Theme.secondary)
            }
            if latest != nil {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: big ? 2 : 3), alignment: .leading, spacing: 8) {
                    ForEach(career.attributes, id: \.key) { group in
                        HStack(spacing: 6) {
                            Text("\(group.value)").font(.title3.weight(.bold)).monospacedDigit()
                            Text(group.label).font(.footnote).foregroundStyle(Theme.secondary)
                        }
                    }
                }
            }
            if let today { Label(today, systemImage: career.injured == nil ? "flag.checkered" : "cross.case.fill").font(.subheadline.weight(.semibold)) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.padding)
        .background(Theme.card, in: .rect(cornerRadius: Theme.radius))
        .overlay { RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.accent, lineWidth: 1.5) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(([career.name, career.position, career.country.name, today].compactMap(\.self) + (latest.map { _ in ["overall \(career.ovr)"] + career.attributes.map { "\($0.label) \($0.value)" } } ?? [])).joined(separator: ", "))
        .accessibilityIdentifier("player")
    }
}

/// What he is on the way to: real records as they stood that season, then round numbers. The ones he has passed are filled.
private struct Chase: View {
    let title: String
    let chase: [CareerData.Chase]

    var body: some View {
        if !chase.isEmpty {
            Card(title: title) {
                ForEach(Array(chase.enumerated()), id: \.offset) { at, one in
                    if at > 0 { Line() }
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(one.title).fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(one.mine) / \(one.target)").monospacedDigit().foregroundStyle(Theme.secondary)
                        }
                        ProgressView(value: Double(min(one.mine, one.target)), total: Double(max(one.target, 1))).tint(Theme.accent).accessibilityHidden(true)   // the numbers above say it
                        Text(one.detail).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    .padding(.vertical, 10)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("chase")
                }
            }
        }
    }
}

/// The big number of the season picked on the line, and how it moved.
private struct Overall: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var size = 100.0
    let season: CareerData.Season
    let before: CareerData.Season?
    let peak: Int
    let big: Bool   // not for the newest season, whose number is on the card above

    var body: some View {
        let huge = textSize.isAccessibilitySize, ovr = season.ovr ?? 0
        let beside = huge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
        VStack(alignment: .leading, spacing: 2) {
            if big { beside {
                Text("\(ovr)").display(size * 1.15, .largeTitle).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).rolls(with: ovr).padding(.vertical, -size * 0.1)   // the font leaves room for accents
                Text("overall").font(.title2).foregroundStyle(Theme.secondary)
            } }
            beside {
                if let before {
                    let change = ovr - (before.ovr ?? 0)
                    let after = huge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 6))
                    after {
                        if change != 0 { HStack(spacing: 6) { Image(systemName: change > 0 ? "arrow.up" : "arrow.down"); Text("\(abs(change))").monospacedDigit().rolls(with: change) } }
                        Text((change == 0 ? "No change since " : "since ") + before.season).fontWeight(.regular).foregroundStyle(Theme.secondary)
                    }
                } else { Text("First season").foregroundStyle(Theme.secondary) }
                if !huge { Spacer(minLength: 0) }
                HStack(spacing: 6) { Text("Peak so far").fontWeight(.regular).foregroundStyle(Theme.secondary); Text("\(peak)").monospacedDigit() }
            }
            .fontWeight(.semibold)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Overall \(ovr) in \(season.season), \(moved(ovr)). Peak so far \(peak)")
        .accessibilityIdentifier("overall")
    }

    private func moved(_ ovr: Int) -> String {
        guard let before else { return "first season" }
        let change = ovr - (before.ovr ?? 0)
        return change == 0 ? "no change since \(before.season)" : "\(change > 0 ? "up" : "down") \(abs(change)) since \(before.season)"
    }
}

/// The season picked on the line, which opens its page. Childhood was never more than its totals, so that opens nothing.
private struct SeasonCard: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let season: CareerData.Season
    let keeper: Bool

    var body: some View {
        let won = season.trophies.map(\.title), big = textSize.isAccessibilitySize, about = "\(season.season) · Age \(season.age)"
        PageLink(page: season.ovr == nil ? nil : .season(season.season),
                 spoken: "\(season.season), age \(season.age), \(season.line.spoken(keeper: keeper))" + (season.avg == nil ? ", no rating" : "") + (won.isEmpty ? "" : ". Won " + won.joined(separator: ", ")), identifier: "season-card") {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    if !big { ClubBadge(name: season.club, clubId: season.clubId, size: 44) }
                    VStack(alignment: .leading, spacing: 0) {
                        Text(season.team).font(.headline)
                        Text(about.stacked(textSize)).font(.subheadline).foregroundStyle(Theme.secondary).monospacedDigit()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if season.ovr != nil { Arrow() }
                }
                .padding(.top, Theme.padding)
                Tiles(facts: season.line.facts(keeper: keeper))
                if season.ovr != nil {
                    Line()
                    Group {
                        if won.isEmpty { Text("No trophies").foregroundStyle(Theme.secondary) } else {
                            VStack(alignment: .leading, spacing: 6) { ForEach(Array(season.trophies.enumerated()), id: \.offset) { Label($1.title, systemImage: $1.icon) } }
                        }
                    }
                    .font(.subheadline)
                    .padding(.vertical, 14)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)   // or very large text is cut off instead of wrapped
            .padding(.horizontal, Theme.padding)
            .card()
        }
    }
}

/// Things in rows of the same width. What is inside the open one goes under its row, and pressing another closes it.
private struct OpenGrid<Item, Tile: View, Inside: View>: View {
    @Environment(\.accessibilityReduceMotion) private var calm
    let items: [Item]
    let name: KeyPath<Item, String>
    let columns: Int
    var spacing = 8.0
    @Binding var open: String?
    @ViewBuilder let tile: (Item, Bool) -> Tile
    @ViewBuilder let inside: (Item) -> Inside

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            ForEach(Array(stride(from: 0, to: items.count, by: columns)), id: \.self) { start in
                let row = items[start..<min(start + columns, items.count)]
                HStack(spacing: 8) {
                    ForEach(row, id: name) { item in
                        let isOpen = open == item[keyPath: name]
                        Button { withAnimation(calm ? nil : .snappy) { open = isOpen ? nil : item[keyPath: name] } } label: { tile(item, isOpen).contentShape(.rect) }.buttonStyle(.plain)
                    }
                    ForEach(row.count..<columns, id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }   // a short row keeps its tiles the same size
                }
                .fixedSize(horizontal: false, vertical: true)   // all as tall as the one with the longest name
                if let item = row.first(where: { $0[keyPath: name] == open }) {
                    VStack(alignment: .leading, spacing: 10) { inside(item) }.font(.subheadline).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: .rect(cornerRadius: 14))
                }
            }
        }
    }
}

/// A tile for each trophy, those with his team and then his own. Pressing one shows the seasons.
struct Trophies: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let trophies: [CareerData.Trophy]
    @State private var open: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Heading("Trophies")
            if trophies.isEmpty { Text("Nothing won yet").foregroundStyle(Theme.secondary) }
            section("Team", trophies.filter { $0.kind != "award" })
            section("Personal", trophies.filter { $0.kind == "award" })
        }
    }

    @ViewBuilder private func section(_ title: String, _ won: [CareerData.Trophy]) -> some View {
        let total = won.reduce(0) { $0 + $1.count }
        if !won.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack { Text(title).fontWeight(.semibold).frame(maxWidth: .infinity, alignment: .leading); Text("\(total)").monospacedDigit().foregroundStyle(Theme.secondary) }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(title), \(total) in all")
                    .accessibilityAddTraits(.isHeader)
                OpenGrid(items: won, name: \.name, columns: textSize.stacksColumns ? 1 : 3, open: $open) { trophy, isOpen in
                    tile(trophy, isOpen)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(trophy.name), won \(trophy.count == 1 ? "once" : "\(trophy.count) times")")
                        .accessibilityValue(isOpen ? "expanded" : "collapsed")
                        .accessibilityIdentifier("trophy")
                } inside: { trophy in
                    ForEach(trophy.won, id: \.league) { won in
                        VStack(alignment: .leading, spacing: 0) {
                            Text(won.league ?? trophy.name).fontWeight(.semibold)
                            Text(won.seasons.joined(separator: ", ")).monospacedDigit().foregroundStyle(Theme.secondary)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("trophy-seasons")
                    }
                }
            }
        }
    }

    private func tile(_ trophy: CareerData.Trophy, _ isOpen: Bool) -> some View {
        let icon = Image(systemName: trophy.icon).font(.title2), count = Text("×\(trophy.count)").font(.title3.bold()).monospacedDigit()
        return Group {
            if textSize.stacksColumns {
                VStack(alignment: .leading, spacing: 6) { HStack(spacing: 12) { icon; count }; Text(trophy.name).multilineTextAlignment(.leading) }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
            } else {
                VStack(spacing: 4) { icon.frame(height: 30); count; Text(trophy.name).font(.footnote).multilineTextAlignment(.center) }
                    .padding(.vertical, 12).padding(.horizontal, 4).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .background(Theme.card, in: .rect(cornerRadius: 14))
        .overlay { if isOpen { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.accent, lineWidth: 1.5) } }
    }
}

/// Six groups. Pressing one shows what it is made of. A goalkeeper's groups have no parts.
private struct Attributes: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let attributes: [CareerData.Attribute]
    @State private var open: String?

    var body: some View {
        let big = textSize.isAccessibilitySize
        let title = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout())
        VStack(alignment: .leading, spacing: 6) {
            title {
                Heading("Your game")
                if !big { Spacer() }
                NavigationLink(value: Page.peaks) {
                    HStack(spacing: 4) { Text("When you peak"); Image(systemName: "chevron.right").font(.footnote.weight(.semibold)) }.foregroundStyle(Theme.accent).frame(minHeight: Theme.tap).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("When you peak")
                .accessibilityIdentifier("peaks")
            }
            OpenGrid(items: attributes, name: \.key, columns: big ? 1 : textSize.stacksColumns ? 2 : 3, spacing: 14, open: $open) { group, isOpen in
                number(group, isOpen)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(group.label)
                    .accessibilityValue("\(group.value)" + (group.parts.isEmpty ? "" : isOpen ? ", expanded" : ", collapsed"))
                    .accessibilityIdentifier("attribute-" + group.key)
            } inside: { group in
                ForEach(group.parts, id: \.key) { part in
                    HStack(spacing: 12) {
                        Text(part.label).foregroundStyle(Theme.secondary).frame(maxWidth: .infinity, alignment: .leading)
                        Text("\(part.value)").monospacedDigit().fontWeight(.semibold)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("part")
                }
            }
        }
    }

    private func number(_ group: CareerData.Attribute, _ isOpen: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(group.value)").display(40, .largeTitle).monospacedDigit().foregroundStyle(isOpen ? Theme.accent : .white)
            HStack(spacing: 5) {
                Text(group.label).font(.subheadline).foregroundStyle(Theme.secondary)
                if !group.parts.isEmpty { Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Theme.accent).rotationEffect(.degrees(isOpen ? 180 : 0)) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The totals of the club career or of the country, with the sheet that has everything behind them.
private struct AllTime: View {
    @Environment(Engine.self) private var engine
    let career: CareerData
    @State private var part = Part.club
    enum Part: String, CaseIterable { case club = "Club", country = "Country" }

    var body: some View {
        let club = career.club, country = career.country, home = part == .country, apps = home ? country.caps : club.apps, since = home ? country.since : club.since
        let total = home ? StatLine(name: "", apps: country.caps, goals: country.goals, assists: country.assists, cleanSheets: country.cleanSheets, avg: country.avg)
            : StatLine(name: "", apps: club.apps, goals: club.goals, assists: club.assists, cleanSheets: club.cleanSheets, avg: club.avg)
        Card(title: "All time", inset: EdgeInsets(top: Theme.padding, leading: Theme.padding, bottom: apps > 0 ? 0 : Theme.padding, trailing: Theme.padding)) {
            Picker("Show", selection: $part.animation(.easeInOut(duration: 0.2))) { ForEach(Part.allCases, id: \.self) { Text($0.rawValue) } }.pickerStyle(.segmented).controlSize(.large)
            if apps == 0 { Text(home ? "No matches for \(country.name) yet" : "No club matches yet").foregroundStyle(Theme.secondary).padding(.vertical, 16) } else {
                Tiles(facts: total.facts(keeper: career.keeper, apps: home ? "Caps" : "Apps"))
                if career.keeper, let since { Text("Clean sheets count from \(since).").font(.footnote).foregroundStyle(Theme.secondary).padding(.bottom, 12) }
            }
            if home, let status = country.status { Row(label: country.name, value: status).accessibilityIdentifier("country-status") }
            if apps > 0 {
                Line()
                Button { engine.sheet = home ? .country : .club } label: {
                    HStack(spacing: 12) { Text(home ? "Full country stats" : "Full club stats").multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading); Arrow() }.padding(.vertical, 8).frame(minHeight: 60).contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(home ? "open-country" : "open-club")
            }
        }
    }
}
