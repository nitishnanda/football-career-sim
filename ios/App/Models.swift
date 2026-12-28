import Foundation

// What GAME (src/56-bridge.js) returns, shared by more than one screen. Each view has a file of its own (SeasonData, TeamData, ...),
// and each struct lists only the fields the app reads so far.

/// What start and act return.
struct GameState: Decodable, Sendable {
    var phase: String?
    var pending: String?
    /// What came of the action, ready to show.
    var note: String?
}

struct Fixture: Decodable, Sendable {
    var opp: String
    var oppId: Int?
    var home: Bool
    var neutral: Bool
    var comp: String
    /// "Sat 14 Nov · 15:00".
    var date: String

    /// "Everton at home", or just "Everton" on neutral ground. A national team, or an opponent not drawn yet, has no badge and is shown by name only.
    var title: String { oppId == nil || neutral ? opp : opp + (home ? " at home" : " away") }
    /// "Matchday 11" out of "Premier League · Matchday 11".
    var round: String { comp.components(separatedBy: " · ").last ?? comp }
}
