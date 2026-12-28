import SwiftUI
import Testing
@testable import FootballCareer

/// The inbox, its unread count, and the headlines.
@MainActor struct InboxTests {
    private let store = SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString))

    private func played() async throws -> (Engine, InboxData) {
        let engine = Engine(store: store)
        await engine.boot()
        await engine.playDemo()
        return (engine, try await inbox(engine))
    }

    private func inbox(_ engine: Engine) async throws -> InboxData { try #require(try await engine.view("inbox") as InboxData?) }

    @Test func theInboxAndTheHeadlinesArrive() async throws {
        let (engine, inbox) = try await played(), season = try #require(engine.season)
        #expect(inbox.unread > 5)
        #expect(season.unread < inbox.unread && season.mail.count == min(3, season.unread), "the badge counts only what matters")
        #expect(!inbox.decisions.isEmpty)
        #expect(season.news.count > 5)
        for kind in Set(season.news.map(\.kind)) { #expect(UIImage(systemName: SeasonData.Headline.icon(kind)) != nil, "no icon for \(kind)") }
        let first = try #require(inbox.messages.first), same = try #require(try await engine.view("message", ["id": "\(first.id)"]) as InboxData.Message?)
        #expect(same.title == first.title)
        #expect(try await engine.view("message", ["id": "999999"]) as InboxData.Message? == nil)
    }

    @Test func aMessageThatWasReadStaysRead() async throws {
        let (engine, before) = try await played(), message = try #require(before.messages.first { $0.unread })
        await engine.read(message.id)
        await engine.settle()

        let again = Engine(store: store)
        await again.boot()
        let after = try await inbox(again)
        #expect(after.unread == before.unread - 1)
        #expect(after.messages.first { $0.id == message.id }?.unread == false)
        await again.read("all")
        #expect(again.season?.unread == 0)
    }

    /// Opening a message while a season is being played has to wait for its turn, not get lost.
    @Test func readingWhileTheGameIsBusyIsNotLost() async throws {
        let (engine, before) = try await played(), message = try #require(before.messages.first { $0.unread })
        let season = Task { await engine.playSeason() }
        while !engine.busy { await Task.yield() }
        await engine.read(message.id)
        await season.value
        #expect(try await inbox(engine).messages.first { $0.id == message.id }?.unread == false)
    }

    /// Reading is not a move in the game, so what came of the last one stays on the Season screen.
    @Test func readingKeepsTheLastOutcome() async throws {
        let engine = Engine(store: store)
        await engine.boot()
        await engine.playDemo(until: "offers")
        await engine.act("cons")
        let note = try #require(engine.note)
        await engine.read("all")
        #expect(engine.note == note)
        #expect(engine.season?.unread == 0)
    }
}

extension VoiceOverTests {
    @Test(arguments: [false, true]) func readsTheInbox(largestText: Bool) async throws {
        try turnAccessibilityOn()
        let engine = Engine(store: SaveStore(folder: .temporaryDirectory.appending(path: UUID().uuidString)))
        await engine.boot()
        await engine.playDemo()
        let inbox = try #require(try await engine.view("inbox") as InboxData?), message = try #require(inbox.messages.first)
        let read = try await reading(NavigationStack { ScrollView { VStack { InboxPage(inbox: inbox) } } }.environment(engine), largestText: largestText, until: ["Past decisions"])
        for item in read { print("VOICEOVER inbox \(largestText ? "largest" : "usual"): \(item)") }
        #expect(!read.contains(""), "something has no name")
        #expect(read.contains("Inbox, \(inbox.unread) unread"))
        #expect(read.contains("Mark all as read"))
        #expect(read.filter { $0.wholeMatch(of: /(Unread\. )?.+\. (Club|National team|Medical staff|Your agent), 20\d\d\/\d\d(, Week \d+)?/) != nil }.count == min(10, inbox.messages.count))
        #expect(read.contains { $0.hasPrefix("Unread. \(message.title). ") })

        let page = try await reading(NavigationStack { ScrollView { VStack { MessagePage(message: message) } } }.environment(engine), largestText: largestText, until: [message.text])
        for item in page { print("VOICEOVER message \(largestText ? "largest" : "usual"): \(item)") }
        #expect(page.contains { $0.hasPrefix(message.title + ", " + message.from) })
        var left = inbox.unread
        for _ in 0..<100 where left == inbox.unread { try await Task.sleep(for: .milliseconds(50)); left = try #require(try await engine.view("inbox") as InboxData?).unread }
        #expect(left == inbox.unread - 1, "opening it did not mark it as read")
    }
}
