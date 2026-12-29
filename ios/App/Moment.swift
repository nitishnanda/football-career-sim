import Foundation

/// The next match has moved to another competition: what the screen that says so shows.
struct Moment: Equatable, Sendable {
    struct Competition: Equatable, Sendable {
        var name: String
        /// With his country.
        var abroad: Bool

        init?(_ next: Fixture) {
            guard let name = next.name else { return nil }
            self.name = name
            abroad = next.intl != nil
        }
    }

    /// "International duty", "Back to Arsenal" or "Next competition".
    var lead: String
    var name: String
    var round: String
    /// The badge of the competition, or of his country.
    var badge: Int?
    var badgeName: String
    var league: Bool
    /// "England v France", or "Everton at home".
    var match: String

    init(next: Fixture, to: Competition, from: Competition, club: SeasonData.Player) {
        lead = to.abroad ? "International duty" : from.abroad ? "Back to \(club.club)" : "Next competition"
        name = to.name
        round = next.round ?? ""
        badge = next.intl?.natId ?? next.badge
        badgeName = next.intl?.nat ?? to.name
        league = next.intl == nil
        match = next.headline
    }
}
