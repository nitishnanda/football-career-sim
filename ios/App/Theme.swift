import SwiftUI

/// The one look of the app. Glass is only ever drawn by the system (tab bar, the bar above it, toolbar buttons), never on cards.
enum Theme {
    static let background = Color.black
    static let card = Color(hex: 0x1C1C1E)
    static let fill = Color(hex: 0x3A3A3C)
    static let divider = Color(hex: 0x48484A)
    static let secondary = Color(hex: 0xA1A1A8)
    static let win = Color(hex: 0xE5E5EA)
    static let dash = Color(hex: 0x8E8E93)
    /// Only on things you can tap, or that are active.
    static let accent = Color(hex: 0xC6F135)
    /// Text and icons on top of the accent.
    static let onAccent = Color(hex: 0x182000)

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

extension View {
    func card() -> some View { frame(maxWidth: .infinity, alignment: .leading).background(Theme.card, in: .rect(cornerRadius: Theme.radius)) }
}

extension EdgeInsets {
    static let text = EdgeInsets(top: Theme.padding, leading: Theme.padding, bottom: Theme.padding, trailing: Theme.padding)
    /// Rows bring their own height.
    static let rows = EdgeInsets(top: 0, leading: Theme.padding, bottom: 0, trailing: Theme.padding)
}

struct Heading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.title2.bold()).accessibilityAddTraits(.isHeader) }
}

/// The thin line between two rows.
struct Line: View {
    var body: some View { Rectangle().fill(Theme.divider).frame(height: Theme.hairline) }
}

/// A titled dark card.
struct Card<Content: View>: View {
    var title: String?
    var inset = EdgeInsets.text
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title { Heading(title) }
            VStack(alignment: .leading, spacing: 0) { content }.padding(inset).card()
        }
    }
}

extension String {
    /// Puts each part of "one · two" on its own line when the text is very large, so that no dot is left hanging and no score is split.
    func stacked(_ textSize: DynamicTypeSize) -> String { textSize.isAccessibilitySize ? replacing(" · ", with: "\n").replacing("–", with: "\u{2060}–\u{2060}") : self }
}

/// Two things at either end of a line, or under each other when the text is very large.
struct Pair<Leading: View, Trailing: View>: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    var body: some View {
        let tall = textSize.isAccessibilitySize
        let layout = tall ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            leading.frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .multilineTextAlignment(tall ? .leading : .trailing)
        .padding(.vertical, tall ? 12 : 10)
        .frame(minHeight: 48)
    }
}

/// One line of a card: a label, a value, and a line above every row but the first.
struct Row: View {
    var label: String
    var value: String
    var strong = false
    var first = false

    var body: some View {
        VStack(spacing: 0) {
            if !first { Line() }
            Pair {
                Text(label).fontWeight(strong ? .bold : .regular).multilineTextAlignment(.leading)
            } trailing: {
                Text(value).foregroundStyle(strong ? .white : Theme.secondary).monospacedDigit()
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A player's overall in a ring that fills up to 100.
struct OverallRing: View {
    @ScaledMetric(relativeTo: .title) private var size = 76.0
    let overall: Int

    var body: some View {
        ZStack {
            Circle().stroke(Theme.fill, lineWidth: 6)
            Circle().trim(from: 0, to: Double(overall) / 100).stroke(Theme.win, style: .init(lineWidth: 6, lineCap: .round)).rotationEffect(.degrees(-90))
            Text("\(overall)").font(.title.bold()).monospacedDigit()
        }
        .padding(3)
        .frame(width: size, height: size)
    }
}

/// A match rating in a grey box, or a dash for a match he did not play in.
struct RatingPill: View {
    let rating: Double?

    var body: some View {
        Text(rating?.rating ?? "–").font(.subheadline.bold()).monospacedDigit().lineLimit(1).fixedSize()
            .padding(.horizontal, 8).padding(.vertical, 3)
            .frame(minWidth: 40)
            .background(Theme.fill, in: .rect(cornerRadius: 9))
    }
}

/// His goals and assists in a match, each with its icon, or nothing when he has neither.
struct Tally: View {
    let goals: Int
    let assists: Int

    var body: some View {
        if goals + assists > 0 {
            HStack(spacing: 10) {
                if goals > 0 { count(goals, "soccerball") }
                if assists > 0 { count(assists, "shoe.fill") }
            }
            .font(.subheadline.bold()).monospacedDigit().fixedSize()
        }
    }

    private func count(_ number: Int, _ icon: String) -> some View { HStack(spacing: 4) { Image(systemName: icon); Text("\(number)") } }

    /// ". 2 goals, 1 assist", to go after a sentence, or nothing.
    var spoken: String {
        let parts = [(goals, "goal"), (assists, "assist")].filter { $0.0 > 0 }.map { "\($0) \($1)" + ($0 == 1 ? "" : "s") }
        return parts.isEmpty ? "" : ". " + parts.joined(separator: ", ")
    }
}

/// Numbers that roll to their new values when a match has been played.
private struct Rolling<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var calm
    let value: Value

    func body(content: Content) -> some View { content.contentTransition(calm ? .identity : .numericText()).animation(calm ? nil : .snappy, value: value).geometryGroup() }   // the group keeps the animation off the place on the page
}

extension View {
    /// Nil keeps them still.
    func rolls(with value: (some Equatable)?) -> some View { modifier(Rolling(value: value)) }
}

extension Double {
    var rating: String { formatted(.number.precision(.fractionLength(1))) }
}
