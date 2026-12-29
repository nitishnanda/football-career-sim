import SwiftUI

/// Club logos that have loaded, kept while the app runs so that one is never loaded twice.
@MainActor @Observable final class Badges {
    static let shared = Badges()
    private(set) var pictures: [URL: UIImage] = [:]
    /// Logos that could not be loaded, for now.
    private(set) var missing: Set<URL> = []
    @ObservationIgnored private let fetch: @Sendable (URL) async throws -> (Data, URLResponse)

    init(fetch: @escaping @Sendable (URL) async throws -> (Data, URLResponse) = { try await URLSession.shared.data(from: $0) }) { self.fetch = fetch }

    func load(_ url: URL?) async {
        guard let url, pictures[url] == nil else { return }
        let picture = (try? await fetch(url)).flatMap { UIImage(data: $0.0) }
        if let picture { pictures[url] = picture; missing.remove(url) } else if !Task.isCancelled { missing.insert(url) }
    }

    func load(ahead clubs: [Int]) async {
        await withTaskGroup { group in for club in clubs { group.addTask { await self.load(ClubBadge.logo(club)) } } }
    }
}

/// A club's logo in a circle, or its initials when there is no logo or no internet. While the logo loads the circle is empty, so the initials never flash. Both match the website.
/// The name next to it is what VoiceOver reads.
struct ClubBadge: View {
    let name: String
    let clubId: Int?
    var size: CGFloat = 52
    /// The id is of a competition, not of a team.
    var league = false

    /// ShowLogos in Info.plist, set by SHOW_LOGOS in project.yml. On for personal builds; an App Store build must turn it off (SHOW_LOGOS=NO).
    static let showLogos = Bundle.main.object(forInfoDictionaryKey: "ShowLogos") as? String == "YES"

    var body: some View {
        ZStack {
            Circle().fill(league && clubId != nil ? Color.white : Theme.fill)   // most competitions draw theirs dark
            if let url = Self.logo(clubId, league: league) {
                if let picture = Badges.shared.pictures[url] { Image(uiImage: picture).resizable().scaledToFit().padding(size * 0.15) } else if Badges.shared.missing.contains(url) { letters }
            } else { letters }
        }
        .task(id: clubId) { await Badges.shared.load(Self.logo(clubId, league: league)) }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var letters: some View {
        Text(Self.initials(name)).foregroundStyle(league && clubId != nil ? Color.black : .white).font(.system(size: size * 0.29, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
    }

    static func logo(_ clubId: Int?, league: Bool = false, show: Bool = ClubBadge.showLogos) -> URL? {
        guard show, let clubId else { return nil }
        return URL(string: "https://media.api-sports.io/football/\(league ? "leagues" : "teams")/\(clubId).png")
    }

    /// "Arsenal" is ARS, "Nottingham Forest" is NF. A youth team wears its club's badge.
    static func initials(_ name: String) -> String {
        let words = name.replacing(" U18", with: "").filter { $0.isLetter || $0 == " " }.split(separator: " ")
        guard let first = words.first else { return "?" }
        return (words.count > 1 ? String(words.prefix(3).compactMap(\.first)) : String(first.prefix(3))).uppercased()
    }
}
