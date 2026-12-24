import SwiftUI

/// The one look of the app. Glass is only ever drawn by the system (tab bar, the bar above it, toolbar buttons), never on cards.
enum Theme {
    static let background = Color.black
    static let card = Color(hex: 0x1C1C1E)
    static let fill = Color(hex: 0x3A3A3C)
    static let divider = Color(hex: 0x48484A)
    static let secondary = Color(hex: 0xA1A1A8)
    /// Only on things you can tap, or that are active.
    static let accent = Color(hex: 0xFF9F2E)
    /// Text and icons on top of the accent.
    static let onAccent = Color(hex: 0x1A1002)

    static let radius: CGFloat = 26
    static let padding: CGFloat = 16
    static let tap: CGFloat = 44
    static let hairline: CGFloat = 0.5
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// A titled dark card holding rows.
struct Card<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Text(title).font(.title2.bold()).padding(.horizontal, 4).accessibilityAddTraits(.isHeader)
            }
            VStack(alignment: .leading, spacing: 0) { content }
                .padding(Theme.padding)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card, in: .rect(cornerRadius: Theme.radius))
        }
    }
}

/// One line of a card: a label, a value, and a divider above every line but the first.
struct Row: View {
    var label: String
    var value: String
    var strong = false
    var first = false

    var body: some View {
        VStack(spacing: 0) {
            if !first { Rectangle().fill(Theme.divider).frame(height: Theme.hairline) }
            HStack(spacing: 12) {
                Text(label).fontWeight(strong ? .bold : .regular)
                Spacer(minLength: 8)
                Text(value).foregroundStyle(strong ? .white : Theme.secondary).monospacedDigit().multilineTextAlignment(.trailing)
            }
            .frame(minHeight: Theme.tap)
        }
        .accessibilityElement(children: .combine)
    }
}
