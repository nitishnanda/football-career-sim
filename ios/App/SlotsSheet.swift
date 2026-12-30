import SwiftUI

/// The careers kept side by side. Going to another loses nothing; only Delete does, and it asks first.
struct SlotsSheet: View {
    @Environment(Engine.self) private var engine
    @State private var deleting: SaveStore.Slot?

    var body: some View {
        SheetFrame(title: "Career slots", intro: "Each slot is a career of its own.", leave: "Close", news: false) {
            VStack(spacing: 0) {
                ForEach(engine.slots) { slot in
                    let playing = slot.id == engine.slot
                    Line()
                    HStack(spacing: 12) {
                        Button { Task { await engine.useSlot(slot.id) } } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Slot \(slot.id)\(playing ? " · playing" : "")").font(.headline).foregroundStyle(playing ? Theme.accent : .white)
                                Text(slot.label ?? (playing ? "No career yet" : "Empty")).font(.footnote).foregroundStyle(Theme.secondary)
                            }
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .disabled(engine.busy)
                        .accessibilityIdentifier("slot-\(slot.id)")
                        if !playing && slot.label != nil {
                            Button("Delete slot \(slot.id)", systemImage: "trash", role: .destructive) { deleting = slot }
                                .labelStyle(.iconOnly).frame(minWidth: Theme.tap, minHeight: Theme.tap)
                        }
                    }
                }
            }
        }
        .task { await engine.loadSlots() }
        .alert("Delete slot \(deleting?.id ?? 0)?", isPresented: Binding { deleting != nil } set: { if !$0 { deleting = nil } }, presenting: deleting) { slot in
            Button("Delete", role: .destructive) { Task { await engine.deleteSlot(slot.id) } }
            Button("Cancel", role: .cancel) {}
        } message: { slot in Text("\(slot.label ?? "This career") is deleted for good. To keep a copy, open the slot and export it first.") }
    }
}
