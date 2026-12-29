import Foundation

struct MatchData: Decodable, Sendable {
    /// Where something is along the match: 0 at kick-off, 1 at the end, stoppage time included.
    struct Tick: Decodable, Sendable { var at: Double; var label: String }
    struct Span: Decodable, Sendable { var from: Double; var to: Double }
    /// A goal, or the player coming on or going off, which has no side and no score. me is his goal or one he set up, which assisted tells apart.
    struct Event: Decodable, Sendable { var at: Double; var minute: String; var kind: String; var home: Bool?; var title: String; var text: String?; var score: String?; var me: Bool; var assisted: Bool }
    struct Best: Decodable, Sendable { var name: String; var rating: Double; var me: Bool }
    struct Verdict: Decodable, Sendable { var name: String; var text: String }
    /// One side of his game: a score from -1 to 1, how it is worked out, and what it adds to the rating.
    struct Side: Decodable, Sendable { var label: String; var score: Double; var shown: String; var sum: String; var points: String }
    /// His numbers that matter in his position: a few to show large, then the rest.
    struct Mine: Decodable, Sendable { var top: [Fact]; var rest: [Fact] }
    struct Breakdown: Decodable, Sendable { var rows: [Side]; var extra: String?; var kept: Bool; var rating: Double }
    /// Without an id he has no page, or he is the player himself. did is the part of the player's text with his goals and assists.
    struct Man: Decodable, Sendable { var id: Int?; var name: String; var pos: String; var job: String; var sub: Bool; var rating: Double; var text: String; var did: String?; var me: Bool }
    struct Team: Decodable, Sendable { var name: String; var clubNo: Int?; var clubId: Int?; var home: Bool; var men: [Man] }
    /// share is the home side's part of the two together, in per cent.
    struct Stat: Decodable, Sendable { var label: String; var home: String; var away: String; var share: Double }

    /// Where he was, on a pitch of 100 by 64, attacking to the right. shots are those that did not go in.
    struct Touches: Decodable, Sendable {
        struct Spot: Decodable, Sendable { var x: Double; var y: Double; var minute: String? }
        /// L or R for a wide player.
        var side: String?
        var touches: [Spot]; var goals: [Spot]; var assists: [Spot]; var shots: [Spot]; var facts: [Fact]
    }

    var score: SeasonData.Last
    /// Which of the two teams was his.
    var my: Int
    var ticks: [Tick]
    /// His time on the pitch, or nil when he did not play.
    var on: Span?
    var events: [Event]
    var best: Best?
    var verdict: Verdict?
    var warnings: [String]
    /// Nil when he did not play.
    var mine: Mine?
    var breakdown: Breakdown?
    /// Nil when he did not play.
    var touches: Touches?
    var teams: [Team]
    var stats: [Stat]
}
