import SwiftUI

/// Whatever the game is waiting for. Swiping it away decides nothing: the Season screen and the bar above the tabs bring it back.
struct DecisionSheet: View {
    @Environment(Engine.self) private var engine
    @State private var choice: PendingData?   // stays as it was while the sheet closes

    var body: some View {
        SheetFrame(title: choice?.title ?? "", intro: choice?.text, leave: "Decide later", main: main) { await engine.act(choice?.type == "academy" ? "sign" : "cont") } content: {
            if let choice {
                switch choice.type {
                case "academy": Academies(choice: choice)
                case "offers": SeasonEnd(choice: choice)
                default: TrainingFocus(choice: choice)
                }
            }
        }
        .task(id: engine.revision) {
            do { if let new: PendingData = try await engine.view("pending") { choice = new } } catch { engine.message = error.localizedDescription }
        }
    }

    private var main: String? {
        switch choice?.type {
        case nil, "offers": nil
        case "academy": "Join this academy"
        default: "Continue"
        }
    }
}

/// On the Season screen while something is waiting.
struct WaitingCard: View {
    @Environment(Engine.self) private var engine

    var body: some View {
        Loaded(name: "pending") { (choice: PendingData) in
            Card(title: "Decision waiting") {
                Text(choice.title).fontWeight(.semibold)
                Text("The game goes on once you have chosen.").font(.subheadline).foregroundStyle(Theme.secondary)
            }
            ActionButton("Choose now") { engine.sheet = .decision }
        }
    }
}

private struct Academies: View {
    @Environment(Engine.self) private var engine
    let choice: PendingData

    var body: some View {
        Card(inset: .rows) {
            ForEach(choice.options, id: \.index) { option in
                ChoiceRow(title: option.title, text: option.text, badge: option.club.map { ($0, option.clubId) }, chosen: option.index == choice.selected, first: option.index == 0) {
                    Task { await engine.act("acad", option.index) }
                }
            }
        }
    }
}

/// What he trains, by group. A goalkeeper trains the groups themselves.
private struct TrainingFocus: View {
    @Environment(Engine.self) private var engine
    let choice: PendingData
    @State private var open: String?

    var body: some View {
        let groups = choice.options.reduce(into: [String]()) { if let group = $1.group, $0.last != group { $0.append(group) } }
        Card(title: "Training focus", inset: .rows) {
            ForEach(groups, id: \.self) { group in
                let options = choice.options.filter { $0.group == group }
                if options.count == 1 {
                    row(options[0], first: group == groups.first)
                } else {
                    if group != groups.first { Line() }
                    DisclosureGroup(isExpanded: Binding { open == group } set: { open = $0 ? group : nil }) {
                        VStack(spacing: 0) { ForEach(options, id: \.key) { row($0, first: false) } }
                    } label: {
                        Pair {
                            Text(group).foregroundStyle(.white)
                        } trailing: {
                            Text(options.first { $0.key == choice.focus }?.title ?? "").foregroundStyle(Theme.accent)
                        }
                    }
                }
            }
        }
        .onAppear { open = choice.options.first { $0.key == choice.focus }?.group }
    }

    private func row(_ option: PendingData.Option, first: Bool) -> some View {
        ChoiceRow(title: option.title, text: option.text, value: option.value.map(String.init), chosen: option.key == choice.focus, first: first) {
            Task { await engine.act("focus", option.key) }
        }
    }
}

private struct Stats: View {
    let title: String
    let stats: [PendingData.Stat]

    var body: some View {
        Card(title: title, inset: .rows) { ForEach(stats, id: \.label) { Row(label: $0.label, value: $0.value, first: $0.label == stats.first?.label) } }
    }
}

/// The season that just ended, then what can happen next. The engine says which buttons each offer has.
private struct SeasonEnd: View {
    @Environment(Engine.self) private var engine
    let choice: PendingData
    @State private var accepting: PendingData.Option?

    var body: some View {
        Stats(title: "Your season", stats: (choice.stats ?? []) + list("Trophies", choice.honours) + list("Awards", choice.awards))
        if let new = choice.reinvention { reinvention(new) }
        Card(title: "Before you choose", inset: .rows) {
            Row(label: "Decisions left", value: "\(choice.decisionsLeft ?? 0)", strong: true, first: true).accessibilityIdentifier("decisions-left")
            Line()
            VStack(alignment: .leading, spacing: 12) {
                Text("Countering, pushing a bid, asking to leave and asking for advice each use one.").font(.subheadline).foregroundStyle(Theme.secondary)
                if choice.canAdvise == true { ActionButton("Ask your manager for advice", quiet: true, id: "cons") { await engine.act("cons") } }
            }
            .padding(.vertical, 14)
            if let agent = choice.agent {
                Line()
                DisclosureGroup {
                    Text(agent).font(.subheadline).foregroundStyle(Theme.secondary).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 14)
                } label: { Text("What your agent says").multilineTextAlignment(.leading).foregroundStyle(.white).frame(minHeight: 48) }
            }
        }
        VStack(alignment: .leading, spacing: 10) {
            Heading("Your options")
            VStack(spacing: 12) { ForEach(choice.options, id: \.index) { Offer(offer: $0) { accepting = $0 } } }
        }
        .alert(retiring ? "Retire from football?" : (accepting?.title ?? "") + "?", isPresented: Binding { accepting != nil } set: { if !$0 { accepting = nil } }, presenting: accepting) { offer in
            Button(retiring ? "Retire" : "Accept", role: retiring ? .destructive : nil) { Task { await engine.act("acc", offer.index) } }
            Button("Cancel", role: .cancel) {}
        } message: { _ in Text(retiring ? "This ends your playing career for good." : "The next season starts and your other offers are gone.") }
        if let champions = choice.champions {
            Card(title: "Champions", inset: .rows) { ForEach(champions, id: \.name) { Row(label: $0.name, value: $0.club, first: $0.name == champions.first?.name) } }
        }
        if let voted = choice.ballonDor, !voted.isEmpty {
            Card(title: choice.ballonDorName ?? "Ballon d'Or", inset: .rows) {
                ForEach(Array(voted.enumerated()), id: \.offset) { Row(label: "\($0 + 1)  \($1.name)", value: $1.club, strong: $1.me, first: $0 == 0) }
            }
        }
    }

    private var retiring: Bool { accepting?.kind == "retire" }

    private func list(_ label: String, _ names: [String]?) -> [PendingData.Stat] {
        guard let names, !names.isEmpty else { return [] }
        return [.init(label: label, value: names.joined(separator: ", "))]
    }

    private func reinvention(_ new: PendingData.Reinvention) -> some View {
        Card(title: new.title) {
            VStack(alignment: .leading, spacing: 16) {
                Text(new.text)
                ForEach(new.options, id: \.index) { option in
                    Line()
                    VStack(alignment: .leading, spacing: 4) { Text(option.title).bold(); Text(option.text).font(.subheadline).foregroundStyle(Theme.secondary) }
                        .accessibilityElement(children: .combine)
                    ActionButton("Switch to this role", id: "rein-\(option.index ?? 0)", spoken: "Switch to " + option.title) { await engine.act("rein", option.index) }
                }
                Line()
                ActionButton("Keep my game as it is", quiet: true, id: "reinx") { await engine.act("reinx") }
            }
        }
    }
}

/// One offer, with only the buttons the engine allows.
private struct Offer: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var textSize
    let offer: PendingData.Option
    let accept: (PendingData.Option) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        if let club = offer.club, !textSize.isAccessibilitySize { ClubBadge(name: club, clubId: offer.clubId, size: 40) }
                        VStack(alignment: .leading, spacing: 0) {
                            Text(offer.title).font(.headline)
                            if let league = offer.league { Text(league).font(.footnote).foregroundStyle(Theme.secondary) }
                        }
                    }
                    Text(offer.text.stacked(textSize)).font(.subheadline)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel([offer.title, offer.league, offer.text].compactMap(\.self).joined(separator: ", "))
                .accessibilityIdentifier("offer-\(offer.index ?? 0)")
                if let more = offer.more, !more.isEmpty {
                    DisclosureGroup {
                        VStack(spacing: 0) { ForEach(more, id: \.label) { Row(label: $0.label, value: $0.value).accessibilityIdentifier("offer-fact") } }
                    } label: {
                        Text("More about this offer").foregroundStyle(Theme.accent).multilineTextAlignment(.leading).frame(minHeight: Theme.tap)
                            .accessibilityLabel("More about this offer: " + offer.title).accessibilityInputLabels(["More about this offer"]).accessibilityIdentifier("more-\(offer.index ?? 0)")
                    }
                    .tint(Theme.accent)
                }
                if offer.canAccept == true { button(offer.kind == "retire" ? "Retire" : "Accept", "acc", quiet: offer.kind == "retire") { accept(offer) } }
                let more = [("Push the bid", "push", offer.canPush), ("Ask to leave", "ask", offer.canAsk), ("Counter on wages", "ctr", offer.canCounter), ("Reject", "rej", offer.canReject)].filter { $0.2 == true }
                if !more.isEmpty {
                    let across = textSize.isAccessibilitySize ? 1 : 2
                    Grid(horizontalSpacing: 10, verticalSpacing: 10) {   // not a lazy one, which hides what is off the screen from VoiceOver
                        ForEach(Array(stride(from: 0, to: more.count, by: across)), id: \.self) { row in
                            GridRow { ForEach(more[row..<min(row + across, more.count)], id: \.1) { label, action, _ in button(label, action, quiet: true) { await engine.act(action, offer.index) } } }
                        }
                    }
                }
            }
        }
    }

    private func button(_ label: String, _ action: String, quiet: Bool, run: @escaping @MainActor () async -> Void) -> some View {
        ActionButton(label, quiet: quiet, id: "\(action)-\(offer.index ?? 0)", spoken: label + ": " + offer.title, action: run)
    }
}
