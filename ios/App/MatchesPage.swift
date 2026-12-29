import SwiftUI

/// GAME.view('matches'): every match kept, newest season first, and the record against each club.
struct MatchesData: Decodable, Sendable {
    struct Match: Decodable, Sendable {
        var opp: String; var oppId: Int?; var comp: String; var home: Bool; var neutral: Bool
        /// Against a club, not a country.
        var club: Bool
        var gf: Int; var ga: Int; var result: String; var rating: Double?; var goals: Int; var assists: Int; var minutes: Int; var report: String?
    }
    struct Season: Decodable, Sendable { var season: String; var matches: [Match] }
    struct Record: Decodable, Sendable { var opp: String; var oppId: Int?; var played: Int; var won: Int; var drawn: Int; var lost: Int; var gf: Int; var ga: Int; var goals: Int; var assists: Int }
    /// The season it has been kept from, for a career that is older than that.
    var from: String?
    var seasons: [Season]
    var against: [Record]
}

struct MatchesPage: View {
    let history: MatchesData

    var body: some View {
        PageTitle(title: "Matches", note: history.from.map { "Kept from \($0). Earlier matches were not saved." })
        if history.seasons.isEmpty { Text("No matches yet").foregroundStyle(Theme.secondary) }
        if !history.against.isEmpty {
            ShortList(title: "Head-to-head", items: history.against, limit: 5, all: "Show all \(history.against.count) clubs") { one, first in
                LinkRow(page: .versus(one.opp), title: one.opp, note: "Won \(one.won) · drawn \(one.drawn) · lost \(one.lost)", value: "\(one.played)", first: first,
                        spoken: "\(one.opp), played \(one.played), won \(one.won), drawn \(one.drawn), lost \(one.lost)")
            }
        }
        ForEach(history.seasons, id: \.season) { season in
            ShortList(title: season.season, items: season.matches, limit: history.seasons.first?.season == season.season ? 10 : 3, all: "Show all \(season.matches.count) matches") { match, first in
                HistoryRow(match: match, first: first)
            }
        }
    }
}

/// My record against one club, and every time we met.
struct VersusPage: View {
    let history: MatchesData
    let name: String

    var body: some View {
        PageTitle(title: name, note: history.from.map { "Counted from \($0)." })
        if let record = history.against.first(where: { $0.opp == name }) {
            Card(inset: .rows) {
                ForEach(Array([("Played", record.played), ("Won", record.won), ("Drawn", record.drawn), ("Lost", record.lost), ("Goals for", record.gf), ("Goals against", record.ga),
                               ("Your goals", record.goals), ("Your assists", record.assists)].enumerated()), id: \.offset) { at, row in
                    Row(label: row.0, value: "\(row.1)", first: at == 0)
                }
            }
        }
        let met = history.seasons.flatMap { season in season.matches.filter { $0.opp == name }.map { (season.season, $0) } }
        ShortList(title: "Meetings", items: met, limit: 8, all: "Show all \(met.count)") { meeting, first in
            HistoryRow(match: meeting.1, season: meeting.0, first: first, versus: false)
        }
    }
}

/// A match: the score, and what I did in it. It opens the report while the game keeps it, and otherwise the record against the club.
private struct HistoryRow: View {
    let match: MatchesData.Match
    var season: String?
    var first = false
    var versus = true

    var body: some View {
        let did = [match.goals > 0 ? "\(match.goals) goal\(match.goals > 1 ? "s" : "")" : nil, match.assists > 0 ? "\(match.assists) assist\(match.assists > 1 ? "s" : "")" : nil,
                   match.minutes > 0 ? "\(match.minutes) min" : "did not play"].compactMap(\.self)
        let title = "\(match.result) \(match.gf)–\(match.ga) \(match.home || match.neutral ? "v" : "at") \(match.opp)"
        LinkRow(page: match.report.map { .match(key: $0) } ?? (versus && match.club ? .versus(match.opp) : nil), title: title,
                note: ([season, match.comp].compactMap(\.self) + did).joined(separator: " · "), rating: match.rating, first: first, identifier: "history-match")
    }
}
