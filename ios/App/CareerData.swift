import Foundation

/// GAME.view('career'). It also sends `curve`, which is left out on purpose: next to his overall it would show how good he can get.
struct CareerData: Decodable, Sendable {
    struct Attribute: Decodable, Sendable { var key: String; var label: String; var value: Int; var parts: [Part] }
    struct Part: Decodable, Sendable { var key: String; var label: String; var value: Int }
    struct Peak: Decodable, Sendable { var key: String; var label: String; var from: Int; var to: Int }
    struct Contract: Decodable, Sendable {
        var until: Int?; var wage: Double?
        /// It has run out this summer, so any club can sign him.
        var free: Bool
    }
    /// A record or a round number he is on the way to, or has passed.
    struct Chase: Decodable, Sendable { var broken: Bool; var title: String; var detail: String; var mine: Int; var target: Int }
    struct Rival: Decodable, Sendable { var id: Int; var name: String; var club: String; var clubId: Int?; var age: Int; var ovr: Int; var apps: Int; var goals: Int; var assists: Int }
    struct Value: Decodable, Sendable { var season: String; var amount: Double; var text: String }
    struct Move: Decodable, Sendable {
        var season: String; var from: String; var to: String
        /// "transfer", "loan", or "return" from one.
        var kind: String
        /// "€45M" or "Free", and nil for a loan.
        var fee: String?
    }
    /// The seasons he won it in, in one league when it is an award that every league has.
    struct Won: Decodable, Sendable { var league: String?; var seasons: [String] }
    struct Trophy: Decodable, Sendable {
        var key: String; var name: String
        /// "trophy" with his team, "award" for himself.
        var kind: String
        var count: Int; var won: [Won]

        var icon: String { Self.icon(key, kind) }

        static func icon(_ key: String, _ kind: String) -> String {
            ["ucl": "star.fill", "wc": "globe", "euro": "flag.fill", "copa": "sun.max.fill", "afcon": "globe.europe.africa.fill", "asian": "globe.asia.australia.fill", "gold": "globe.americas.fill", "league": "crown.fill", "uel": "star", "uecl": "star.circle", "cup": "trophy.fill", "lcup": "trophy", "scup": "shield.fill",
             "bdo": "soccerball", "kopa": "sparkles", "gboy": "figure.soccer", "yashin": "hand.raised.fill", "gboot": "shoe.fill"][key] ?? (kind == "award" ? "medal.fill" : "trophy.fill")
        }
    }
    struct Country: Decodable, Sendable { var name: String; var badge: Int?; var caps: Int; var goals: Int; var assists: Int; var cleanSheets: Int?; var avg: Double?; var since: String?
        /// "First choice", "In the squad" and so on. Nil as a child and once retired.
        var status: String?
    }
    /// Since is the season the detail starts from, when there are older ones.
    struct Club: Decodable, Sendable { var apps: Int; var goals: Int; var assists: Int; var cleanSheets: Int?; var minutes: Int?; var avg: Double?; var since: String? }
    /// The competitions of a season for one team. The first group, of the team he was in, has no name.
    struct Group: Decodable, Sendable { var name: String?; var rows: [StatLine] }
    /// One he won in a season, with the league when it is an award that every league has.
    struct Prize: Decodable, Sendable {
        var key: String; var name: String; var kind: String; var league: String?
        var icon: String { Trophy.icon(key, kind) }
        var title: String { [league, name].compactMap(\.self).joined(separator: " ") }
    }
    struct Season: Decodable, Sendable {
        var season: String; var age: Int; var club: String; var clubId: Int?; var apps: Int; var goals: Int; var assists: Int; var cleanSheets: Int?; var avg: Double?; var loan: Bool
        /// The U18 team and the years before it.
        var youth: Bool
        /// Nil for the childhood years, which are only summed up.
        var ovr: Int?
        /// Nil when only the season's totals were saved.
        var groups: [Group]?
        var trophies: [Prize]
        /// Only for the season he is in.
        var stats: [Fact]?
    }

    var when: String
    var name: String
    var position: String
    /// "Striker · Poacher · Age 29".
    var about: String
    var ovr: Int
    /// Nil until the coaches have seen what it is.
    var style: String?
    /// "Injured, 3 matchdays out"
    var injured: String?
    /// The best so far.
    var peak: Int
    var value: String
    var peaks: [Peak]
    var attributes: [Attribute]
    var contract: Contract
    /// The newest first, like the seasons.
    var moves: [Move]
    /// Oldest first: the end of each senior season kept so far, then now. Amount is in millions.
    var values: [Value]
    /// Real players on his road this season.
    var rivals: [Rival]
    /// The biggest first.
    var trophies: [Trophy]
    var feats: Int; var chase: [Chase]
    var keeper: Bool
    var club: Club
    var country: Country
    var seasons: [Season]
}
