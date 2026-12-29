import Foundation

struct LeagueData: Decodable, Sendable {
    // clubNo, homeNo and awayNo open the page of a club, the id of a player opens his; without one it is the player himself, or one of the U18s, who have no page.
    struct League: Decodable, Sendable { var id: Int; var name: String; var country: String }
    struct Place: Decodable, Sendable {
        var pos: Int; var club: String; var clubId: Int?; var clubNo: Int; var p: Int; var w: Int; var d: Int; var l: Int; var gd: Int; var pts: Int; var me: Bool
        /// What the place leads to, such as "Champions League place". A line goes where it changes.
        var zone: String?
        /// The last five results of the season, oldest first, such as "WWDLW". Nil where the game keeps none, which is in Europe.
        var form: String?
        /// "Group A" where a European competition is played in groups.
        var group: String?
    }
    /// Where his club is: the gap to the top and to the next place that matters, and every club from the top to three below it, the highest first.
    struct Standing: Decodable, Sendable {
        struct Near: Decodable, Sendable { var club: String; var clubId: Int?; var pos: Int; var pts: Int; var me: Bool }
        var place: String; var of: Int; var pts: Int
        /// Which table of Europe it is, and after how many games. Nil at home.
        var `where`: String?; var after: String?; var top: String?; var next: String?; var near: [Near]
    }
    struct Own: Decodable, Sendable { var goals: Int }
    struct Round: Decodable, Sendable { var round: Int; var name: String }
    /// A league match, or a cup tie, which has no round of its own.
    struct Match: Decodable, Sendable {
        var round: Int?; var name: String?
        var home: String; var homeId: Int?; var homeNo: Int; var away: String; var awayId: Int?; var awayNo: Int; var hg: Int?; var ag: Int?; var note: String?; var played: Bool; var me: Bool
    }
    struct Leader: Decodable, Sendable { var rank: Int?; var id: Int?; var name: String; var club: String; var clubId: Int?; var value: Double; var me: Bool }
    struct Leaders: Decodable, Sendable {
        /// His own row, when he is below the first thirty.
        struct Mine: Decodable, Sendable { var goals: Leader?; var assists: Leader? }
        var goals: [Leader]; var assists: [Leader]; var rating: [Leader]; var mine: Mine?
    }
    /// The first ones, whom the chances are shared between, and the player himself wherever he is. Without a pct he is not one of them.
    struct Runner: Decodable, Sendable { var rank: Int; var id: Int?; var name: String; var club: String; var clubId: Int?; var goals: Int; var assists: Int; var pct: Int?; var me: Bool }
    struct Club: Decodable, Sendable { var id: Int; var name: String }
    /// club is the one the line names, if it names one.
    struct Line: Decodable, Sendable { var title: String; var text: String?; var value: String; var club: Club? }
    /// draw is the round the cup is in, or its last one: who plays whom, or the results.
    struct Cup: Decodable, Sendable { var name: String; var rows: [Line]; var draw: Draw? }
    struct Draw: Decodable, Sendable { var round: String?; var ties: [Match] }

    var id: Int
    /// The U18 leagues have ids from 1000. They have no cups, and only goals and assists to lead in.
    var youth: Bool { id >= 1000 }
    var name: String
    var when: String
    var leagues: [League]
    var table: [Place]
    var tableNote: String?
    /// Nil when his club is not in this table, and before the first match.
    var mine: Standing?
    /// His own total here, where he plays in it.
    var you: Own?
    var rounds: [Round]
    var matches: [Match]
    var matchNote: String?
    var leaders: Leaders
    var race: [Runner]
    /// The Young Player race, for players of 21 or under.
    var young: [Runner]
    var cups: [Cup]
    /// The domestic cups of each country, for the menu.
    struct CupNames: Decodable, Sendable { var country: String; var names: [String] }
    var cupNames: [CupNames]

    /// The competitions for the menu, a country at a time, in the order they came: his own country first, Europe last.
    var countries: [(name: String, leagues: [League])] {
        leagues.reduce(into: []) { groups, league in
            if groups.last?.name == league.country { groups[groups.count - 1].leagues.append(league) } else { groups.append((league.country, [league])) }
        }
    }

    /// The table, or one for each group in the order they came.
    var tables: [(name: String?, places: [Place])] {
        table.reduce(into: []) { tables, place in
            if !tables.isEmpty, tables.last?.name == place.group { tables[tables.count - 1].places.append(place) } else { tables.append((place.group, [place])) }
        }
    }

    /// The matches a round at a time, in the order they came: the next round, then the last one.
    var matchdays: [(round: Int, name: String, matches: [Match])] {
        matches.reduce(into: []) { days, match in
            if days.last?.round == match.round { days[days.count - 1].matches.append(match) } else { days.append((match.round ?? 0, match.name ?? "", [match])) }
        }
    }
}

/// GAME.view('winners'): the list of competitions and prizes, or the winners of one.
struct WinnersData: Decodable, Sendable {
    struct Winner: Decodable, Sendable { var season: String; var winner: String; var club: String?; var clubId: Int?; var title: String?; var me: Bool }
    var names: [String]
    var rows: [Winner]
    /// This season's cup: where it is, who plays whom, and how his club is doing.
    var cup: LeagueData.Cup?
}
