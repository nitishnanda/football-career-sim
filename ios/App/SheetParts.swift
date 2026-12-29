import SwiftUI

// What the sheets share. They look like the Season screen: dark cards on black, with the main button always in reach at the bottom.

/// A sheet's title, a way out for people who cannot swipe, what the last choice led to, and the main button.
struct SheetFrame<Content: View>: View {
    @Environment(Engine.self) private var engine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var calm
    @Environment(\.dynamicTypeSize) private var textSize
    let title: String
    var intro: String?
    let leave: String
    var main: String?
    /// Whether to show what the last choice led to.
    var news = true
    var press: @MainActor () async -> Void = {}
    @ViewBuilder var content: Content

    var body: some View {
        NavigationStack {
            ScrollViewReader { page in
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(title).display(40, .largeTitle).accessibilityAddTraits(.isHeader).accessibilityIdentifier("sheet-title")
                            if let intro { Text(intro.stacked(textSize)).foregroundStyle(Theme.secondary).accessibilityLabel(intro) }
                        }
                        .id("top")
                        if news { NoteCard() }
                        content
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, Theme.padding)
                    .padding(.bottom, 24)
                }
                .scrollDismissesKeyboard(.immediately)
                .scrollEdgeEffectStyle(.hard, for: .top)   // or the text runs under the close button
                .onChange(of: engine.revision) {
                    if engine.note != nil { withAnimation(calm ? nil : .default) { page.scrollTo("top", anchor: .top) } }
                }
            }
            .background(Theme.background)
            .modifier(MainButton(title: main, press: press))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(leave, systemImage: "xmark") { dismiss() }.tint(.white) }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationBackground(Theme.background)
        .presentationDragIndicator(.visible)
        .modifier(Messages())
    }
}

/// The button that stays at the bottom. Without one there is no bar either, because VoiceOver stops at an empty bar.
struct MainButton: ViewModifier {
    let title: String?
    let press: @MainActor () async -> Void

    func body(content: Content) -> some View {
        if let title {
            content.safeAreaBar(edge: .bottom) { ActionButton(title, action: press).padding(.horizontal, Theme.padding).padding(.vertical, 8) }
        } else { content }
    }
}

/// What came of the last choice, in the engine's words. VoiceOver goes to it, because the button that was pressed may be gone.
struct NoteCard: View {
    @Environment(\.flat) private var flat
    @Environment(Engine.self) private var engine
    @AccessibilityFocusState private var focused: Bool

    var body: some View {
        if let note = engine.note {
            Text(note).font(.body.weight(.semibold)).padding(flat ? 0 : Theme.padding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(flat ? .clear : Theme.fill, in: .rect(cornerRadius: Theme.radius))
                .accessibilityIdentifier("note")
                .accessibilityFocused($focused)
                .task(id: engine.revision) {
                    try? await Task.sleep(for: .milliseconds(400))   // until the screen has settled
                    focused = true
                }
        }
    }
}

/// The engine's alerts. Only the front screen may show them, so the tabs stay quiet while a sheet is open.
struct Messages: ViewModifier {
    @Environment(Engine.self) private var engine
    var active = true

    func body(content: Content) -> some View {
        content.alert("Football Career", isPresented: Binding { active && engine.message != nil } set: { if !$0 { engine.message = nil } }) {
            Button("OK") {}
        } message: { Text(engine.message ?? "") }
    }
}

/// A label with the chosen value and the arrows of a menu.
struct MenuLabel: View {
    let label: String
    let value: String

    var body: some View {
        Pair {
            Text(label).foregroundStyle(.white)
        } trailing: {
            HStack(spacing: 6) {
                Text(value).multilineTextAlignment(.leading)
                Image(systemName: "chevron.up.chevron.down").font(.footnote.weight(.semibold))
            }
            .foregroundStyle(Theme.accent)
        }
        .contentShape(.rect)
    }
}

/// One of a short list, chosen from a menu.
struct MenuRow: View {
    let label: String
    let options: [ChoicesData.Choice]
    @Binding var key: String
    var first = false

    var body: some View {
        let chosen = options.first { $0.key == key }?.label ?? "Choose"
        if !first { Line() }
        Menu {
            Picker(label, selection: $key) { ForEach(options, id: \.key) { Text($0.label).tag($0.key) } }.pickerStyle(.inline).labelsHidden()
        } label: { MenuLabel(label: label, value: chosen) }
            .menuOrder(.fixed)
            .accessibilityLabel(label)
            .accessibilityValue(chosen)
            .accessibilityIdentifier("menu-" + label)
    }
}

/// One of a few choices that need explaining, with a tick on the chosen one.
struct ChoiceRow: View {
    let title: String
    var text: String?
    var value: String?
    var badge: (name: String, id: Int?)?
    let chosen: Bool
    var first = false
    let pick: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // at the largest sizes the tick goes below, or it squeezes the words into half the card
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        VStack(spacing: 0) {
            if !first { Line() }
            Button(action: pick) {
                layout {
                    if let badge, !textSize.isAccessibilitySize { ClubBadge(name: badge.name, clubId: badge.id, size: 40) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).fontWeight(chosen ? .semibold : .regular).foregroundStyle(.white)
                        if let text, !text.isEmpty { Text(text.stacked(textSize)).font(.subheadline).foregroundStyle(Theme.secondary) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 12) {
                        if let value { Text(value).monospacedDigit().foregroundStyle(Theme.secondary) }
                        Image(systemName: chosen ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(chosen ? Theme.accent : Theme.dash)
                    }
                }
                .multilineTextAlignment(.leading)
                .padding(.vertical, 12)
                .frame(minHeight: 48)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel([title, value, text].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: ", "))
            .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, pick)
            .accessibilityInputLabels([title])
            .accessibilityIdentifier("choice-" + title)
        }
    }
}
