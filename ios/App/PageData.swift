import Foundation

/// A club to show in a list and to open. id is the game's own number for it, clubId the one for its logo.
struct ClubLink: Decodable, Sendable { var id: Int; var name: String; var clubId: Int?; var text: String }

struct Fact: Decodable, Sendable { var label: String; var value: String }

struct PlaceData: Decodable, Sendable {
    /// A division. A European competition has one group without a name.
    struct Group: Decodable, Sendable { var name: String?; var clubs: [ClubLink] }

    var name: String
    var groups: [Group]
}

struct PlayerData: Decodable, Sendable {
    var name: String
    var summary: String
    var club: ClubLink
    var stats: [Fact]
    var more: [Fact]
    var facts: [Fact]
    var attributes: [Fact]
}

struct ClubData: Decodable, Sendable {
    struct Result: Decodable, Sendable { var id: Int; var name: String; var gf: Int; var ga: Int; var result: String; var text: String }
    /// Without an id it is the player himself.
    struct Man: Decodable, Sendable { var id: Int?; var name: String; var pos: String; var job: String; var ovr: Int; var text: String; var me: Bool }

    var name: String
    var clubId: Int?
    var summary: String
    var stats: [Fact]
    var facts: [Fact]
    var next: [ClubLink]
    var results: [Result]
    var squad: [Man]
}
