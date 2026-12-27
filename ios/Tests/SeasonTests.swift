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
