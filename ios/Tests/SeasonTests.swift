import SwiftUI
import Testing
import UIKit
@testable import FootballCareer

@MainActor struct RollingTests {
    @Observable final class Model { var number = 3; var above = 0.0 }
    /// Something with a position that can be read while it moves.
    private struct Marker: UIViewRepresentable {
        let view: UIView
        func makeUIView(context: Context) -> UIView { view }
        func updateUIView(_ view: UIView, context: Context) {}
    }
    private struct Sample: View {
        let model: Model, marker: UIView
        var body: some View {
            VStack(spacing: 0) {
                Color.clear.frame(height: model.above)
                HStack { Text("\(model.number)"); Marker(view: marker).frame(width: 20, height: 20) }.rolls(with: model.number)
                Spacer()
            }
        }
    }

    /// The score card above "Your season" gets taller or shorter with each match. The numbers go to their new place at once, and only their digits roll.
    @Test func onlyTheDigitsMove() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene), window = UIWindow(windowScene: scene), model = Model(), marker = UIView()
        window.rootViewController = UIHostingController(rootView: Sample(model: model, marker: marker))
        window.isHidden = false
        defer { window.isHidden = true }
        func place() -> Double { marker.convert(marker.bounds, to: window).minY }
        try await Task.sleep(for: .milliseconds(500))
        let before = place()
        model.number = 4
        model.above = 300
        var seen: [Double] = []
        for _ in 0..<60 { try await Task.sleep(for: .milliseconds(10)); seen.append(place()) }
        #expect(abs(seen.last! - before - 300) < 1)
        #expect(seen.allSatisfy { abs($0 - before) < 1 || abs($0 - before - 300) < 1 }, "the numbers flew from \(before): \(seen)")
    }
}

/// The two looks, and the colours of a rating.
@MainActor struct LookTests {
    @Test func aRatingHasTheColourOfTheNumberThatIsShown() {
        let bands: [(Double, UInt32)] = [(10, 0x5BB0FF), (8, 0x5BB0FF), (7.96, 0x5BB0FF), (7.94, 0x4CC38A), (7, 0x4CC38A), (6.94, 0xD8C14A), (6.5, 0xD8C14A), (6.44, 0xF0A04B), (6, 0xF0A04B), (5.94, 0xF2777A), (3, 0xF2777A)]
        for (rating, color) in bands { #expect(Theme.rating(rating) == Color(hex: color), "\(rating), shown as \(rating.rating)") }
    }

    /// Only the type and the blocks may differ: the same parts take the same width, and every text fits.
    @Test func bothLooksHaveTheSameLayout() {
        func size(_ look: Look) -> CGSize {
            UIHostingController(rootView: VStack { RatingPill(rating: 7.4, large: true); StatGrid(facts: [Fact(label: "Shots", value: "4"), Fact(label: "Passes completed", value: "23 of 31")]); Text("Everton").block(.play) }.environment(\.look, look)).sizeThatFits(in: CGSize(width: 361, height: 900))
        }
        #expect(size(.bold).width == size(.clean).width)
        #expect(abs(size(.bold).height - size(.clean).height) < 20)
    }
}

@MainActor struct BadgeTests {
    private actor Site {
        var asked = 0, online = false
        func answer() throws -> (Data, URLResponse) {
            asked += 1
            guard online else { throw URLError(.notConnectedToInternet) }
            return (UIGraphicsImageRenderer(size: .init(width: 2, height: 2)).pngData { _ in }, URLResponse())
        }
        func connect() { online = true }
    }

    /// Initials are for a logo that cannot be had, so nothing is missing until it has been tried. Once loaded it is there at once, and is never asked for again.
    @Test func aLogoIsLoadedOnce() async throws {
        let site = Site(), badges = Badges { _ in try await site.answer() }, url = try #require(ClubBadge.logo(42, show: true))
        #expect(badges.pictures.isEmpty && badges.missing.isEmpty)
        await badges.load(url)
        #expect(badges.pictures[url] == nil && badges.missing == [url], "no internet")
        await site.connect()
        await badges.load(url)
        #expect(badges.pictures[url] != nil && badges.missing.isEmpty)
        await badges.load(url)
        #expect(await site.asked == 2)
    }
}

/// The screen for another competition.
@Suite struct MomentTests {
    private func next(_ name: String, nat: Bool = false) -> Fixture {
        Fixture(opp: "Everton", oppId: 45, home: true, neutral: false, comp: name, name: name, round: "Round 1", badge: nat ? nil : 39, date: "",
                intl: nat ? .init(nat: "England", natId: 10, opp: "France", oppId: 2, comp: name) : nil)
    }

    @Test func leadsWithWhereHeIsGoing() {
        let player = SeasonData.Player(name: "A", club: "Arsenal", clubId: 42, pos: "ST", age: 20, ovr: 70, role: "Starter")
        let league = Moment.Competition(next("Premier League"))!, cup = next("FA Cup"), country = next("Qualifier", nat: true)
        #expect(league != Moment.Competition(cup))
        #expect(Moment(next: cup, to: Moment.Competition(cup)!, from: league, club: player).lead == "Next competition")
        let away = Moment(next: country, to: Moment.Competition(country)!, from: league, club: player)
        #expect(away.lead == "International duty" && away.match == "England v France" && away.badge == 10 && !away.league)
        #expect(Moment(next: cup, to: Moment.Competition(cup)!, from: Moment.Competition(country)!, club: player).lead == "Back to Arsenal")
    }
}
