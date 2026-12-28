import SwiftUI

/// The Season tab once he has retired: what the career was worth, and the way to the next one. It is part of the save, so it is there again after the app was closed.
struct RetiredView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let name: String
    let legacy: SeasonData.Legacy
    @State private var asking = false
    @State private var exporting = false

    var body: some View {
        let beside = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .lastTextBaseline, spacing: 12))
        VStack(alignment: .leading, spacing: 8) {
            Text(name).display(44, .largeTitle)
            beside {
                Text("\(legacy.score)").display(124, .largeTitle).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).padding(.vertical, -12)   // the font leaves room for accents
                VStack(alignment: .leading, spacing: 0) {
                    Text(legacy.tier).display(28, .title2)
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
