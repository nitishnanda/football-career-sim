import SwiftUI

/// A stand-in with live data until Task 5 in docs/plan/PLAN.md builds the real screen.
struct TeamView: View {
    var body: some View {
        Screen(title: "Team") {
            Loaded(name: "team") { (team: TeamData) in
                Card(title: team.club) {
                    Row(label: "Manager", value: team.manager ?? "None", first: true)
                    Row(label: "In your spot", value: team.rival.map { "\($0.name) · \($0.ovr)" } ?? "Nobody")
                }
                if !team.xi.isEmpty {
                    Card(title: "Line-up") {
                        ForEach(Array(team.xi.enumerated()), id: \.offset) { Row(label: "\($1.pos)  \($1.name)", value: "\($1.ovr)", strong: $1.me, first: $0 == 0) }
                    }
                }
            }
        }
    }
}
