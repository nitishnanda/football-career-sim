import Foundation

/// One line of career totals. Nil is what was not saved at the time, or clean sheets of somebody who is not a goalkeeper.
struct StatLine: Decodable, Sendable {
    var name: String
    var apps: Int
    var goals: Int
    var assists: Int
    var cleanSheets: Int?
    var minutes: Int?
    var avg: Double?
    var won: Int?
    var drawn: Int?
    var lost: Int?
}

/// GAME.view('stats'), of the club career or of the country.
struct StatsData: Decodable, Sendable {
    struct Section: Decodable, Sendable {
        var key: String; var title: String; var rows: [StatLine]
        /// Everything from the seasons before `since`, in one line.
        var before: StatLine?
    }
    struct Record: Decodable, Sendable { var label: String; var value: String; var text: String? }

    var keeper: Bool
    /// The season the detail starts from, when there are older ones.
    var since: String?
    var total: StatLine
    var sections: [Section]
    var records: [Record]
}
