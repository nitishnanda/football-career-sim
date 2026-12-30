import Foundation

struct SeasonData: Decodable, Sendable {
    struct Player: Decodable, Sendable { var name: String; var club: String; var clubId: Int?; var pos: String; var age: Int; var ovr: Int; var role: String
        /// How much his overall has changed since the season began. Nil outside a season.
        var gain: Int?
    }
    /// After a block of matches, until the next one.
    struct CheckIn: Decodable, Sendable { var text: String }
    /// His first place in the first team, until he has seen it.
    struct Promotion: Decodable, Sendable {
        struct Rival: Decodable, Sendable { var name: String; var ovr: Int }
        struct Youth: Decodable, Sendable { var apps: Int; var goals: Int; var assists: Int }
        var club: String; var clubId: Int?; var age: Int; var role: String; var ahead: [Rival]; var first: Fixture?; var u18: Youth
    }
    /// What the whole career was worth, once he has retired.
    struct Legacy: Decodable, Sendable { var tier: String; var score: Int; var stats: [Fact]; var facts: [Fact]; var trophies: [CareerData.Trophy]; var next: String? }
    struct Scorer: Decodable, Sendable { var home: Bool; var text: String }
    struct Last: Decodable, Sendable {
        /// W, D or L for his side. A shoot-out is won or lost.
        var result: String
        var home: String; var homeId: Int?; var away: String; var awayId: Int?; var hg: Int; var ag: Int; var rating: Double?; var goals: Int; var assists: Int
        var title: String; var status: String; var scorers: [Scorer]; var you: String
        /// The minutes of his own goals and assists: "23', 67'".
        var goalsAt: String?; var assistsAt: String?
        /// What opens its report.
        var report: String
    }
    /// Something worth a screen of its own: a debut, a trophy or an award. kind is "debut", "trophy" or "award".
    struct Feat: Decodable, Equatable, Sendable { var id: String; var kind: String; var title: String; var detail: String }
    /// An awards night: the Ballon d'Or list, best first, when there was one that year, and the other prizes given with it.
    struct Night: Decodable, Equatable, Sendable {
        struct Place: Decodable, Equatable, Sendable { var rank: Int; var name: String; var club: String; var clubId: Int?; var me: Bool }
        /// mine says where I came when I did not win it. young is for the ones with an age limit.
        struct Prize: Decodable, Equatable, Sendable { var name: String; var winner: String; var club: String; var clubId: Int?; var me: Bool; var mine: String?; var young: Bool }
        var id: String; var year: Int; var ballonDor: String?; var list: [Place]; var mine: String?; var prizes: [Prize]
    }
    struct Stats: Decodable, Equatable, Sendable { var apps: Int; var goals: Int; var assists: Int; var avg: Double? }
    /// His season next to that of the player he competes with: his total, then both per 90 minutes. best is 0 when he has more, 1 when the other does, nil when they are level or there is nothing to compare.
    struct Compare: Decodable, Sendable {
        struct Rival: Decodable, Sendable { var name: String; var full: String }
        struct Row: Decodable, Sendable { var label: String; var total: String; var per: String; var his: String?; var best: Int? }
        var games: Int; var minutes: Int; var avg: Double?; var rival: Rival?; var rows: [Row]
    }
    /// An unread message that matters.
    struct Mail: Decodable, Sendable { var id: Int; var title: String; var from: String }
    /// His club shots on half a pitch, 100 by 62 with the goal at the top. The first group is all of them, and the others do not overlap.
    /// `missing` shots were taken before places were recorded. `heat` counts his touches in squares of the whole pitch, `across` to a row.
    struct Shots: Decodable, Sendable {
        struct Group: Decodable, Sendable { var key: String; var label: String; var shots: Int; var goals: Int; var xg: String; var rate: String? }
        struct Shot: Decodable, Sendable { var x: Double; var y: Double; var xg: Double; var kind: String; var goal: Bool; var last: Bool }
        var groups: [Group]; var shots: [Shot]; var missing: Int; var heat: [Int]; var across: Int
    }
    /// GAME.view('progress'): the attributes that moved.
    struct Progress: Decodable, Sendable {
        struct Change: Decodable, Sendable { var label: String; var from: Int; var to: Int; var change: Int }
        struct Span: Decodable, Sendable { var rows: [Change]; var note: String? }
        var month: Span; var season: Span; var note: String?
    }
    struct Focus: Decodable, Sendable { var key: String; var label: String }
    struct FocusGroup: Decodable, Sendable { var name: String?; var options: [Focus] }
    struct Match: Decodable, Sendable { var opp: String; var gf: Int; var ga: Int; var result: String; var rating: Double?; var goals: Int; var assists: Int; var note: String; var report: String? }
    struct Place: Decodable, Sendable { var pos: Int; var club: String; var p: Int; var gd: Int; var pts: Int; var me: Bool }

    struct Buzz: Decodable, Sendable {
        struct Post: Decodable, Sendable { var from: String; var text: String }
        var text: String; var when: String; var posts: [Post]
    }
    struct Headline: Decodable, Sendable {
        var kind: String; var text: String; var when: String
        /// The same subjects as on the website: a hat-trick, a big win, the player himself, an injury, a transfer, a new manager, a cup.
        static func icon(_ kind: String) -> String {
            ["hat": "soccerball", "big": "flame", "me": "star", "inj": "cross.case", "tr": "arrow.left.arrow.right", "mg": "chair", "cup": "trophy"][kind] ?? "newspaper"
        }
    }

    /// Nil for a goalkeeper and before the first team.
    var shots: Shots?
    /// Nil outside a season.
    var compare: Compare?
    var phase: String
    var pending: String?
    var when: String
    var seasonLabel: String
    var league: String?
    var player: Player
    var check: CheckIn?
    /// A question for me, which can be left unanswered.
    struct Ask: Decodable, Sendable { struct Option: Decodable, Sendable { var index: Int; var title: String; var text: String }; var title: String; var text: String; var options: [Option] }
    var ask: Ask?
    var promotion: Promotion?
    var legacy: Legacy?
    var last: Last?
    var fitness: String
    var stats: Stats
    var focus: Focus?
    var focuses: [FocusGroup]
    var recent: [Match]
    var table: [Place]
    var next: Fixture?
    var feats: [Feat]
    /// The last awards night there was.
    var night: Night?
    /// While he is out: what it is, how long, how many matches and the date he should be back. kind is "injury".
    var injury: Feat?
    /// Why he is not playing for his country in the break that comes.
    var callUp: String?
    /// The badges of the next opponents, up to a whole block of matches, to load before they are needed.
    var ahead: [Int]
    /// How many unread messages matter: offers, injuries, call-ups, his place in the team, a new manager, trophies.
    var unread: Int
    /// The newest of them.
    var mail: [Mail]
    var news: [Headline]
    /// What people say about the player, newest first.
    var buzz: [Buzz]

    /// Three places to show: his club between the one above and the one below, or the first or last three.
    var nearMe: [Place] { Self.near(table) }

    static func near(_ table: [Place]) -> [Place] {
        let mine = table.firstIndex(where: \.me) ?? 0
        return Array(table[max(0, min(mine - 1, table.count - 3))...].prefix(3))
    }
}
