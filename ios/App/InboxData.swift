import Foundation

struct InboxData: Decodable, Sendable {
    /// kind is club, national, medical or agent, and from is the same in words.
    struct Message: Decodable, Sendable { var id: Int; var kind: String; var from: String; var title: String; var text: String; var when: String; var unread: Bool }
    struct Decision: Decodable, Sendable { var text: String; var when: String }

    var unread: Int
    var messages: [Message]
    var decisions: [Decision]
}
