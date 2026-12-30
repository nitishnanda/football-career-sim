import SwiftUI

/// The `clubRecords` view: the records of every club he has played for, the real ones where they are known.
struct ClubRecordsData: Decodable, Sendable {
    struct Line: Decodable, Sendable { var label: String; var value: String; var text: String }
    struct Club: Decodable, Sendable { var name: String; var note: String?; var rows: [Line] }
    var clubs: [Club]
}

struct ClubRecordsPage: View {
    let data: ClubRecordsData

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PageTitle(title: "Club records", note: "Real records as they stood this season, or the best in your save")
            if data.clubs.isEmpty { Text("Play a senior game and your club appears here.").foregroundStyle(Theme.secondary) }
            ForEach(data.clubs, id: \.name) { club in
                Card(title: club.name, inset: .rows) {
                    ForEach(Array(club.rows.enumerated()), id: \.offset) { index, line in
                        VStack(alignment: .leading, spacing: 0) {
                            Row(label: line.label, value: line.value, first: index == 0)
                            Text(line.text).font(.footnote).foregroundStyle(Theme.secondary).padding(.bottom, 8)
                        }
                        .accessibilityElement(children: .combine)
                    }
                    if let note = club.note { Text(note).font(.footnote).foregroundStyle(Theme.secondary).padding(.vertical, 8) }
                }
            }
        }
    }
}
