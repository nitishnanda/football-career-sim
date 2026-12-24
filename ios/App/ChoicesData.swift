import Foundation

/// Everything a new player can be. The keys go back to the engine as they came.
struct ChoicesData: Decodable, Sendable {
    struct Choice: Decodable, Sendable { var key: String; var label: String; var text: String? }
    struct Position: Decodable, Sendable { var key: String; var label: String; var sides: [Choice]; var styles: [Choice] }
    struct Height: Decodable, Sendable { var from: Double; var to: Double }
    struct Player: Decodable, Sendable {
        var name: String; var nat: String; var pos: String; var side: String; var arch: String; var foot: String
        var ht: Double; var frame: String; var tier: String; var startYear: String

        /// What GAME.start takes.
        var arguments: [String: Any] {
            ["name": name, "nat": nat, "pos": pos, "side": side, "arch": arch, "foot": foot, "ht": Int(ht), "frame": frame, "tier": tier, "startYear": startYear]
        }
    }

    var nations: [Choice]
    var positions: [Position]
    var feet: [Choice]
    var builds: [Choice]
    var height: Height
    var talents: [Choice]
    var eras: [Choice]
    var defaults: Player
}
