import Foundation

struct LeagueData: Decodable, Sendable {
    struct Place: Decodable, Sendable { var pos: Int; var club: String; var p: Int; var gd: Int; var pts: Int; var me: Bool }
    struct League: Decodable, Sendable { var id: Int; var name: String }

    var leagues: [League]
    var table: [Place]
}
