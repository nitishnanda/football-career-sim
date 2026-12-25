import Foundation

struct SearchData: Decodable, Sendable {
    /// Without an id it is the player himself.
    struct Player: Decodable, Sendable { var id: Int?; var name: String; var job: String; var age: Int; var club: String; var clubId: Int?; var ovr: Int; var text: String; var me: Bool }

    var players: [Player]
    var clubs: [ClubLink]
}

/// What there is to look through before anything is typed.
struct BrowseData: Decodable, Sendable {
    struct Place: Decodable, Sendable { var key: String; var name: String; var text: String }

    var summary: String
    var countries: [Place]
    var europe: [Place]
}
