import Foundation

/// GAME.view('career'). It also sends `curve`, which is left out on purpose: next to his overall it would show how good he can get.
struct CareerData: Decodable, Sendable {
    struct Attribute: Decodable, Sendable { var key: String; var label: String; var value: Int; var parts: [Part] }
    struct Part: Decodable, Sendable { var key: String; var label: String; var value: Int }
    struct Peak: Decodable, Sendable { var key: String; var label: String; var from: Int; var to: Int }
    struct Contract: Decodable, Sendable { var until: Int?; var wage: Double? }
    struct Trophy: Decodable, Sendable { var name: String; var kind: String; var count: Int; var seasons: [String] }
    struct Country: Decodable, Sendable { var name: String; var caps: Int; var goals: Int; var assists: Int; var cleanSheets: Int?; var avg: Double?; var since: String? }
    /// Since is the season the detail starts from, when there are older ones.
    struct Club: Decodable, Sendable { var apps: Int; var goals: Int; var assists: Int; var cleanSheets: Int?; var minutes: Int?; var avg: Double?; var since: String? }
    /// The competitions of a season for one team. The first group, of the team he was in, has no name.
    struct Group: Decodable, Sendable { var name: String?; var rows: [StatLine] }
    struct Season: Decodable, Sendable {
        var season: String; var club: String; var apps: Int; var goals: Int; var assists: Int; var cleanSheets: Int?; var avg: Double?; var loan: Bool
        /// Nil for the childhood years, which are only summed up.
        var ovr: Int?
        /// Nil when only the season's totals were saved.
        var groups: [Group]?
    }

    var when: String
    var name: String
    var about: String
    var ovr: Int
    var style: String?
    var value: String
    var peaks: [Peak]
    var attributes: [Attribute]
    var contract: Contract
    var trophies: [Trophy]
    var keeper: Bool
    var club: Club
    var country: Country
    var seasons: [Season]
}
