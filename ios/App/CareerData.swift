import Foundation

struct CareerData: Decodable, Sendable {
    struct Attribute: Decodable, Sendable { var key: String; var label: String; var value: Int }
    struct Peak: Decodable, Sendable { var key: String; var label: String; var from: Int; var to: Int }
    struct Contract: Decodable, Sendable { var until: Int?; var wage: Double? }

    var ovr: Int
    var style: String?
    var value: String
    var peaks: [Peak]
    var attributes: [Attribute]
    var contract: Contract
}
