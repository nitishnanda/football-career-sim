import SwiftUI

/// A stand-in with live data until Task 8 in docs/plan/PLAN.md builds the real screen.
struct SearchView: View {
    @State private var query = Launch.query

    var body: some View {
        Screen(title: "Search") {
            Loaded(name: "search", params: ["q": query]) { (found: SearchData) in
                if found.clubs.isEmpty && found.players.isEmpty {
                    Text(query.isEmpty ? "Search for a player or a club." : "Nothing found.").foregroundStyle(Theme.secondary)
                }
                if !found.clubs.isEmpty {
                    Card(title: "Clubs") { ForEach(found.clubs, id: \.id) { Row(label: $0.name, value: $0.league, first: $0.id == found.clubs.first?.id) } }
                }
                if !found.players.isEmpty {
                    Card(title: "Players") {
                        ForEach(Array(found.players.enumerated()), id: \.offset) { Row(label: "\($1.pos)  \($1.name)", value: "\($1.club) · \($1.ovr)", first: $0 == 0) }
                    }
                }
            }
        }
        .searchable(text: $query, placement: field, prompt: "Players and clubs")
    }

    /// iOS 26 puts the field at the bottom, in place of the tab bar. iOS 27 puts it under the title and hides it until you pull down, so keep it open there.
    private var field: SearchFieldPlacement {
        if #available(iOS 27, *) { .navigationBarDrawer(displayMode: .always) } else { .automatic }
    }
}
