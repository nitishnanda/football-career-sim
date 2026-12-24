import Foundation

struct SearchData: Decodable, Sendable {
    struct Player: Decodable, Sendable { var name: String; var pos: String; var club: String; var ovr: Int }
    struct Club: Decodable, Sendable { var id: Int; var name: String; var league: String }

    var players: [Player]
    var clubs: [Club]
}
