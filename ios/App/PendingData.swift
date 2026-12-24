import Foundation

/// Whatever is waiting for a choice.
struct PendingData: Decodable, Sendable {
    struct Option: Decodable, Sendable { var index: Int?; var kind: String?; var title: String; var text: String; var canAccept: Bool? }

    var type: String
    var title: String
    var text: String
    var options: [Option]
}
