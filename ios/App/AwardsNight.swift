import SwiftUI

/// The full screen for an awards night. The Ballon d'Or is opened from the bottom of the list up, one tap for each of the first three places.
struct AwardsNight: View {
    @Environment(Engine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var still
    let night: SeasonData.Night
    @State private var opened = 0   // how many of the first three places are out

    private var podium: [SeasonData.Night.Place] { Array(night.list.prefix(3)) }
    private var done: Bool { opened >= podium.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Awards night \(String(night.year))").font(.headline).foregroundStyle(Theme.secondary)
                    Text(night.ballonDor ?? "Young players").display(44, .largeTitle).accessibilityAddTraits(.isHeader)
                }
                if !night.list.isEmpty {
                    VStack(spacing: 10) {
                        ForEach(podium, id: \.rank) { place in
                            if place.rank > podium.count - opened { winner(place) } else { sealed(place.rank) }
                        }
                    }
                    Card(inset: .rows) {
                        ForEach(night.list.dropFirst(3), id: \.rank) { Row(label: "\($0.rank)  \($0.name)", value: $0.club, strong: $0.me, first: $0.rank == 4) }
                    }
                }
                if done {
                    if let mine = night.mine, !(night.list.first?.me ?? false) { Text(mine).fontWeight(.semibold) }
                    ForEach(night.prizes, id: \.name) { prize($0) }
                }
            }
            .padding(Theme.padding)
        }
        .safeAreaInset(edge: .bottom) {
            ActionButton(done ? "Continue" : opened == 0 ? "Open the envelope" : opened == podium.count - 1 ? "And the winner is" : "Next", id: "night-next") {
                if done { engine.night = nil } else { withAnimation(still ? nil : .spring(duration: 0.5, bounce: 0.3)) { opened += 1 } }
                if opened > 0, let out = podium.first(where: { $0.rank == podium.count - opened + 1 }) { AccessibilityNotification.Announcement("\(out.rank). \(out.name), \(out.club)").post() }
            }
            .padding(Theme.padding)
            .background(.black)
        }
        .background(.black)
        .accessibilityAddTraits(.isModal)
        .sensoryFeedback(.impact(weight: .medium), trigger: opened)
    }

    private func sealed(_ rank: Int) -> some View {
        Card { HStack { Text("\(rank)").display(30, .title); Spacer(); Image(systemName: "envelope.fill").foregroundStyle(Theme.secondary) } }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Place \(rank), not opened yet")
    }

    private func winner(_ place: SeasonData.Night.Place) -> some View {
        Card {
            HStack(spacing: 12) {
                Text("\(place.rank)").display(place.rank == 1 ? 44 : 30, .title).foregroundStyle(place.me ? Theme.accent : .white)
                ClubBadge(name: place.club, clubId: place.clubId, size: place.rank == 1 ? 56 : 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(place.name).display(place.rank == 1 ? 32 : 22, .title2).foregroundStyle(place.me ? Theme.accent : .white)
                    Text(place.club).font(.subheadline).foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .combine)
        .transition(.scale(scale: 0.92).combined(with: .opacity))
    }

    private func prize(_ prize: SeasonData.Night.Prize) -> some View {
        Card(title: prize.young && !prize.name.hasSuffix("Trophy") ? "\(prize.name) · best young player" : prize.name) {
            HStack(spacing: 10) {
                ClubBadge(name: prize.club, clubId: prize.clubId, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(prize.winner).fontWeight(.semibold).foregroundStyle(prize.me ? Theme.accent : .white)
                    Text([prize.club, prize.mine].compactMap(\.self).joined(separator: " · ")).font(.subheadline).foregroundStyle(Theme.secondary)
                }
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
