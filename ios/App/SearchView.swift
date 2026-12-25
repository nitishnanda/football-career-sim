import SwiftUI

/// The Search tab, from docs/plan/mockup/Search.dc.html. Every text comes ready-made from GAME.view('browse') and GAME.view('search').
struct SearchView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var query = Launch.query
    @State private var summary: String?

    var body: some View {
        Screen(title: "Search", subtitle: summary, titleMode: .inlineLarge) {
            Loaded(name: "browse") { (browse: BrowseData) in
                Group {
                    if query.allSatisfy(\.isWhitespace) {
                        places("Browse", browse.countries)
                        if !browse.europe.isEmpty { places("Europe", browse.europe) }
                    } else {
                        Loaded(name: "search", params: ["q": query]) { Results(found: $0) }
                    }
                }
                .onChange(of: browse.summary, initial: true) { summary = $1 }
            }
        }
        .searchable(text: $query, placement: field, prompt: textSize.isAccessibilitySize ? "Search" : "Players and clubs")   // the field has one line, which cuts off a longer text
        .autocorrectionDisabled()   // it does not know the names
    }

    private func places(_ title: String, _ places: [BrowseData.Place]) -> some View {
        Card(title: title, inset: .rows) {
            ForEach(places, id: \.key) { LinkRow(page: .place(key: $0.key, name: $0.name), title: $0.name, note: $0.text, first: $0.key == places.first?.key) }
        }
    }

    /// iOS 26 puts the field at the bottom, in place of the tab bar. iOS 27 puts it under the title and hides it until you pull down, so keep it open there.
    private var field: SearchFieldPlacement {
        if #available(iOS 27, *) { .navigationBarDrawer(displayMode: .always) } else { .automatic }
    }
}

private struct Results: View {
    let found: SearchData

    var body: some View {
        if found.clubs.isEmpty && found.players.isEmpty {
            Text("No players or clubs match that.").foregroundStyle(Theme.secondary).multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.top, 24)
        }
        if !found.clubs.isEmpty { ClubCard(title: "Clubs", clubs: found.clubs) }
        if !found.players.isEmpty {
            Card(title: "Players", inset: .rows) {
                ForEach(Array(found.players.enumerated()), id: \.offset) { index, man in
                    LinkRow(page: .player(id: man.id, name: man.name), title: man.name.orYou(man.me), note: man.text, value: "\(man.ovr)", strong: man.me, first: index == 0,
                            spoken: "\(man.name.orYou(man.me)), \(man.job), \(man.club), age \(man.age), overall \(man.ovr)") { ClubBadge(name: man.club, clubId: man.clubId, size: 36) }
                }
            }
        }
    }
}
