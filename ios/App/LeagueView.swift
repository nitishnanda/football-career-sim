import SwiftUI

/// A stand-in with live data until Task 6 in docs/plan/PLAN.md builds the real screen.
struct LeagueView: View {
    var body: some View {
        Screen(title: "League") {
            Loaded(name: "league", params: ["tab": "table"]) { (league: LeagueData) in
                Card(title: "Table") {
                    ForEach(league.table, id: \.pos) { Row(label: "\($0.pos)  \($0.club)", value: "\($0.p) · \($0.gd > 0 ? "+" : "")\($0.gd) · \($0.pts)", strong: $0.me, first: $0.pos == 1) }
                }
                Text("Played, goal difference, points. \(league.leagues.count) competitions in the game.").font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
    }
}
