import SwiftUI

/// A club's initials in a circle, with its logo in their place once the picture has loaded. Both match the website.
/// The name next to it is what VoiceOver reads.
struct ClubBadge: View {
    let name: String
    let clubId: Int?
    var size: CGFloat = 52

    /// ShowLogos in Info.plist, set by SHOW_LOGOS in project.yml. On for personal builds; an App Store build must turn it off (SHOW_LOGOS=NO).
    static let showLogos = Bundle.main.object(forInfoDictionaryKey: "ShowLogos") as? String == "YES"

    var body: some View {
        ZStack {
            Circle().fill(Theme.fill)
            if let url = Self.logo(clubId) {
                AsyncImage(url: url) { $0.resizable().scaledToFit().padding(size * 0.15) } placeholder: { letters }   // stays when there is no internet
            } else { letters }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var letters: some View {
        Text(Self.initials(name)).font(.system(size: size * 0.29, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
    }

    static func logo(_ clubId: Int?, show: Bool = ClubBadge.showLogos) -> URL? {
        guard show, let clubId else { return nil }
        return URL(string: "https://media.api-sports.io/football/teams/\(clubId).png")
    }

    /// "Arsenal" is ARS, "Nottingham Forest" is NF. A youth team wears its club's badge.
    static func initials(_ name: String) -> String {
        let words = name.replacing(" U18", with: "").filter { $0.isLetter || $0 == " " }.split(separator: " ")
        guard let first = words.first else { return "?" }
        return (words.count > 1 ? String(words.prefix(3).compactMap(\.first)) : String(first.prefix(3))).uppercased()
    }
}
