import SwiftUI

/// The messages of the career, as in the website's inbox. Offers are not listed: they are a decision, which has a sheet of its own.
/// Every text comes ready-made from GAME.view('inbox') and 'message'.
struct InboxPage: View {
    /// The website's filters, without the two for offers.
    enum Part: String, CaseIterable { case all = "All", national = "National", medical = "Medical" }

    @Environment(Engine.self) private var engine
    @Environment(\.dynamicTypeSize) private var textSize
    let inbox: InboxData
    @State private var part = Part.all

    var body: some View {
        PageTitle(title: "Inbox", note: inbox.unread == 0 ? "Nothing unread" : "\(inbox.unread) unread")
        if engine.season?.pending != nil { WaitingCard() }
        if inbox.messages.isEmpty {
            Card { Text("No messages yet. Offers arrive at the end of each season.").foregroundStyle(Theme.secondary) }
        } else {
            Picker("Show", selection: $part.animation(.easeInOut(duration: 0.2))) { ForEach(Part.allCases, id: \.self) { Text($0.rawValue) } }
                .pickerStyle(.segmented)
                .controlSize(.large)
            let shown = inbox.messages.filter { part == .all || $0.kind == part.rawValue.lowercased() }
            if shown.isEmpty { Card { Text("Nothing here.").foregroundStyle(Theme.secondary) } } else {
                ShortList(title: "Messages", items: shown, limit: 10, all: "Show all \(shown.count)") { message, first in
                    if !first { Line() }
                    MessageRow(message: message)
                }
            }
            if inbox.unread > 0 { ActionButton("Mark all as read", quiet: true) { await engine.read("all") } }
        }
        if !inbox.decisions.isEmpty {
            ShortList(title: "Past decisions", items: inbox.decisions, limit: 5, all: "Show the last \(inbox.decisions.count)") {
                LinkRow(page: nil, title: $0.text.stacked(textSize), note: $0.when, first: $1, spoken: $0.text.replacing(" · ", with: ", ") + ". " + $0.when, identifier: "past-decision")
            }
        }
    }
}

private struct MessageRow: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .footnote) private var dot = 9.0
    let message: InboxData.Message

    var body: some View {
        PageLink(page: .message(id: message.id), spoken: spoken, identifier: "message") {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        if message.unread { Circle().fill(Theme.accent).frame(width: dot, height: dot) }
                        Text(textSize.isAccessibilitySize ? message.from : message.from + " · " + message.when).font(.footnote).foregroundStyle(Theme.secondary)
                    }
                    Text(message.title).fontWeight(message.unread ? .bold : .regular)
                    if textSize.isAccessibilitySize { Text(message.when.stacked(textSize)).font(.footnote).foregroundStyle(Theme.secondary) }
                    else { Text(message.text).font(.subheadline).foregroundStyle(Theme.secondary).lineLimit(2) }   // the start of it, as on the website
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Arrow()
            }
            .padding(.vertical, 12)
        }
        .accessibilityInputLabels([message.title])
    }

    private var spoken: String { (message.unread ? "Unread. " : "") + "\(message.title). \(message.from), \(message.when.replacing(" · ", with: ", "))" }
}

/// One message in full. Opening it marks it as read.
struct MessagePage: View {
    @Environment(Engine.self) private var engine
    let message: InboxData.Message

    var body: some View {
        PageTitle(title: message.title, note: message.from + " · " + message.when)
        Card { Text(message.text).accessibilityIdentifier("message-text") }
            .onAppear { if message.unread { Task { await engine.read(message.id) } } }   // not .task, which stops when the page closes
    }
}

/// The way to the inbox, with the number of unread messages.
struct InboxButton: View {
    let unread: Int
    let textSize: DynamicTypeSize   // from outside the toolbar, which limits it

    var body: some View {
        let large = textSize.isAccessibilitySize, full = unread == 0 ? "Inbox" : "Inbox, \(unread) unread"
        NavigationLink(value: Page.inbox) { Label("Inbox", systemImage: "tray") }
            .badge(large ? 0 : unread)   // it would grow until it hides the icon. The one on the tab keeps its size
            .accessibilityLabel(large ? full : "Inbox")   // VoiceOver reads the badge itself, and a toolbar drops accessibilityValue
            .accessibilityIdentifier("inbox")
            .accessibilityShowsLargeContentViewer { Label(full, systemImage: "tray") }
    }
}
