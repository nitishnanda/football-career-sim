import Foundation

struct TeamData: Decodable, Sendable {
    struct Rival: Decodable, Sendable { var name: String; var ovr: Int }
    struct Man: Decodable, Sendable { var name: String; var pos: String; var ovr: Int; var me: Bool }

    var club: String
    var manager: String?
    var rival: Rival?
    var xi: [Man]
}
