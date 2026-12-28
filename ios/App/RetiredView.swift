import SwiftUI

/// The Season tab once he has retired: what the career was worth, and the way to the next one. It is part of the save, so it is there again after the app was closed.
struct RetiredView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var size = 100.0
    let name: String
    let legacy: SeasonData.Legacy
    @State private var asking = false
    @State private var exporting = false

    var body: some View {
        let beside = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .lastTextBaseline, spacing: 12))
        VStack(alignment: .leading, spacing: 8) {
            Text(name).font(.title2.bold())
            beside {
                Text("\(legacy.score)").font(.system(size: size, weight: .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).padding(.vertical, -size * 0.1)   // the font leaves room for accents
                VStack(alignment: .leading, spacing: 0) {
                    Text(legacy.tier).font(.title2.bold())
                    Text("legacy score").foregroundStyle(Theme.secondary)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name), \(legacy.tier). Legacy score \(legacy.score)")
        .accessibilityIdentifier("legacy")
        VStack(alignment: .leading, spacing: 0) {
            Tiles(facts: legacy.stats)
            ForEach(legacy.facts, id: \.label) { Row(label: $0.label, value: $0.value).accessibilityIdentifier("legacy-fact") }
        }
        Trophies(trophies: legacy.trophies)
        ActionButton("New career") { asking = true }
            .modifier(KeepingTheCareer(asking: $asking, exporting: $exporting))
    }
}
