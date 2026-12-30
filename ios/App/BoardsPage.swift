import SwiftUI

/// What GAME.view('boards') shows: the real top tens as they stood that season, with me where my total puts me.
struct BoardsData: Decodable, Sendable {
    struct Entry: Decodable, Sendable { var rank: Int?; var name: String; var total: Int; var me: Bool }
    struct Board: Decodable, Sendable, Identifiable { var id: String; var comp: String; var title: String; var asOf: String; var rows: [Entry]; var gap: String? }
    var boards: [Board]
}

struct BoardsPage: View {
    let data: BoardsData
    @State private var comp: String?

    var body: some View {
        var seen: [String] = []
        for board in data.boards where !seen.contains(board.comp) { seen.append(board.comp) }
        let shown = comp.flatMap { seen.contains($0) ? $0 : nil } ?? seen.first
        return VStack(alignment: .leading, spacing: 16) {
            PageTitle(title: "All-time lists", note: data.boards.first?.asOf)
            if let shown {
                Picker("Competition", selection: Binding { shown } set: { comp = $0 }) { ForEach(seen, id: \.self) { Text($0).tag($0) } }
                    .pickerStyle(.menu).tint(Theme.accent).frame(minHeight: Theme.tap).accessibilityIdentifier("boards-comp")
                ForEach(data.boards.filter { $0.comp == shown }) { board in
                    Card(title: board.title, inset: .rows) {
                        ForEach(Array(board.rows.enumerated()), id: \.offset) { index, row in
                            Row(label: "\(row.rank.map { "\($0). " } ?? "")\(row.name)", value: "\(row.total)", strong: row.me, first: index == 0)
                        }
                        if let gap = board.gap { Text(gap).font(.footnote).foregroundStyle(Theme.secondary).padding(.vertical, 10) }
                    }
                }
            } else {
                Text("No confirmed all-time list exists here for this season.").foregroundStyle(Theme.secondary).accessibilityIdentifier("boards-none")
            }
        }
    }
}
