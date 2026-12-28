import SwiftUI

/// A new player. Every list comes from GAME.view('choices'), which works before there is a career.
struct CreateSheet: View {
    var onStarted: () -> Void = {}
    @Environment(Engine.self) private var engine
    @State private var choices: ChoicesData?
    @State private var player: ChoicesData.Player?
    @FocusState private var typing: Bool
    @State private var field = CGRect.zero

    var body: some View {
        SheetFrame(title: "Create your player", intro: engine.season.map { "This takes the place of \($0.player.name)'s career." }, leave: "Cancel", main: engine.season == nil ? "Start career" : "Replace and start") {
            if let player { await engine.start(player.arguments, onStarted: onStarted) }
        } content: {
            if let choices, let player = Binding($player) { form(choices, player) }
        }
        .simultaneousGesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).onChanged { if typing, !field.contains($0.startLocation) { typing = false } })   // a touch anywhere else closes the keyboard, and still does its own work
        .task {
            guard choices == nil else { return }
            do {
                choices = try await engine.view("choices")
                player = choices?.defaults
            } catch { engine.message = error.localizedDescription }
        }
    }

    @ViewBuilder private func form(_ choices: ChoicesData, _ player: Binding<ChoicesData.Player>) -> some View {
        let position = choices.positions.first { $0.key == player.wrappedValue.pos }
        Card(title: "Player", inset: .rows) {
            Pair {
                Text("Name").accessibilityHidden(true)
            } trailing: {
                TextField("Name", text: player.name, prompt: Text("Your player").foregroundStyle(Theme.secondary))
                    .textInputAutocapitalization(.words).autocorrectionDisabled().submitLabel(.done)
                    .focused($typing)
                    .frame(minHeight: Theme.tap)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { field = $0 }
                    .accessibilityLabel("Name").accessibilityIdentifier("name")
            }
            MenuRow(label: "Nationality", options: choices.nations, key: player.nat)
            MenuRow(label: "Position", options: choices.positions.map { .init(key: $0.key, label: $0.label) }, key: Binding { player.wrappedValue.pos } set: { new in
                player.wrappedValue.pos = new
                // each position has its own styles, so one picked before no longer fits
                if choices.positions.first(where: { $0.key == new })?.styles.contains(where: { $0.key == player.wrappedValue.arch }) != true { player.wrappedValue.arch = choices.defaults.arch }
            })
            if let sides = position?.sides, !sides.isEmpty { MenuRow(label: "Side", options: sides, key: player.side) }
            MenuRow(label: "Foot", options: choices.feet, key: player.foot)
        }
        Card(title: "Body", inset: .rows) {
            let height = "\(Int(player.wrappedValue.ht)) cm"
            VStack(alignment: .leading, spacing: 0) {
                Pair { Text("Height") } trailing: { Text(height).foregroundStyle(Theme.secondary).monospacedDigit() }.accessibilityHidden(true)
                Slider(value: Binding { player.wrappedValue.ht } set: { player.wrappedValue.ht = $0.rounded() }, in: choices.height.from...choices.height.to)   // a step would draw dots
                    .accessibilityLabel("Height").accessibilityValue(height)
                    .accessibilityAdjustableAction { way in
                        let new = player.wrappedValue.ht + (way == .increment ? 1 : -1)
                        player.wrappedValue.ht = min(max(new, choices.height.from), choices.height.to)
                    }
                    .padding(.bottom, 8)
            }
            MenuRow(label: "Build", options: choices.builds, key: player.frame)
        }
        list("Playing style", position?.styles ?? [], player.arch)
        list("Talent", choices.talents, player.tier)
        list("Era", choices.eras, player.startYear)
    }

    private func list(_ title: String, _ options: [ChoicesData.Choice], _ key: Binding<String>) -> some View {
        Card(title: title, inset: .rows) {
            ForEach(options, id: \.key) { option in
                ChoiceRow(title: option.label, text: option.text, chosen: option.key == key.wrappedValue, first: option.key == options.first?.key) { key.wrappedValue = option.key }
            }
        }
    }
}
