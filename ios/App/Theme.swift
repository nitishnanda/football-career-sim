import SwiftUI

/// How the app is drawn, chosen in the menu and kept on the phone. Both have the same layout, stats and buttons: only the type and the blocks differ, and only in this file.
enum Look: String, CaseIterable { case bold = "Bold", clean = "Clean" }

extension EnvironmentValues {
    @Entry var look = Look.bold
    /// Set where the parts stand straight on black: a Card is then only its title and what is in it.
    @Entry var flat = false
}

/// The colours, and what both looks share. Glass is only ever drawn by the system (tab bar, the bar above it, toolbar buttons), never on cards.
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

    /// A match rating by its colour, for the number that is shown: 7.96 is an 8.0. Never without the number.
    static func rating(_ rating: Double) -> Color {
        switch (rating * 10).rounded() {
        case 80...: Color(hex: 0x5BB0FF)
        case 70...: Color(hex: 0x4CC38A)
        case 65...: Color(hex: 0xD8C14A)
        case 60...: Color(hex: 0xF0A04B)
        default: Color(hex: 0xF2777A)
        }
    }
}

/// The big type: names, the overall, opponents, results, ratings, headings and the numbers of a grid. The size is the one in Bold; the normal font is wider, so in Clean it is smaller.
private struct Display: ViewModifier {
    @Environment(\.look) private var look
    @ScaledMetric private var size: CGFloat
    let strong: Bool

    init(size: CGFloat, style: Font.TextStyle, strong: Bool) { _size = ScaledMetric(wrappedValue: size, relativeTo: style); self.strong = strong }

    func body(content: Content) -> some View {
        content.font(look == .bold ? .system(size: size, weight: strong ? .black : .medium).width(.compressed) : .system(size: size * 0.8, weight: strong ? .bold : .regular))
    }
}

/// A block that stands out: the next match, or a result. Solid in Bold, a thin line around it in Clean. What is inside uses the primary and secondary styles.
enum Block {
    case play, win, draw, loss

    init(result: String) { self = ["W": .win, "L": .loss][result] ?? .draw }

    fileprivate var fill: Color { switch self { case .play: Theme.accent; case .win: .white; case .draw: Theme.dash; case .loss: Theme.card } }
    fileprivate var line: Color { self == .loss ? Theme.divider : fill }
    fileprivate func ink(_ look: Look) -> (Color, Color) {
        switch (look, self) {
        case (.bold, .play): (Theme.onAccent, Theme.onAccent)
        case (.bold, .win), (.bold, .draw): (.black, .black.opacity(self == .win ? 0.65 : 0.8))
        case (.clean, .play): (Theme.accent, .white)
        default: (.white, Theme.secondary)
        }
    }
}

private struct Blocked: ViewModifier {
    @Environment(\.look) private var look
    let block: Block

    func body(content: Content) -> some View {
        let ink = block.ink(look), shape = RoundedRectangle(cornerRadius: 16)
        content.foregroundStyle(ink.0, ink.1).padding(Theme.padding).frame(maxWidth: .infinity, alignment: .leading)
            .background { if look == .bold { shape.fill(block.fill) } else { shape.strokeBorder(block.line, lineWidth: 1) } }
            .contentShape(shape)
    }
}

/// The background of a card, or nothing where the parts stand on black.
private struct Carded: ViewModifier {
    @Environment(\.flat) private var flat

    func body(content: Content) -> some View {
        content.frame(maxWidth: .infinity, alignment: .leading).background(flat ? .clear : Theme.card, in: .rect(cornerRadius: Theme.radius))
    }
}

/// The row of a table that is his. Solid in Bold; in Clean its bold text is enough.
private struct Mine: ViewModifier {
    @Environment(\.look) private var look
    let mine: Bool

    func body(content: Content) -> some View { content.background(mine && look == .bold ? Theme.fill : .clear, in: Rectangle()) }   // without a shape iOS rounds it like the card
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension View {
    func card() -> some View { modifier(Carded()) }
    func display(_ size: CGFloat, _ style: Font.TextStyle = .title, strong: Bool = true) -> some View { modifier(Display(size: size, style: style, strong: strong)) }
    /// The display type for a name: a word that is too long gets smaller, and never goes on in the middle on the next line.
    func display(name: String, _ size: CGFloat) -> some View { display(size, .largeTitle).lineLimit(name.split(separator: " ").count).minimumScaleFactor(0.5) }
    func block(_ block: Block) -> some View { modifier(Blocked(block: block)) }
    func mine(_ mine: Bool) -> some View { modifier(Mine(mine: mine)) }
}

extension EdgeInsets {
    static let text = EdgeInsets(top: Theme.padding, leading: Theme.padding, bottom: Theme.padding, trailing: Theme.padding)
    /// Rows bring their own height.
    static let rows = EdgeInsets(top: 0, leading: Theme.padding, bottom: 0, trailing: Theme.padding)
}

struct Heading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).display(28, .title2).accessibilityAddTraits(.isHeader) }
}

/// The thin line between two rows.
struct Line: View {
    var body: some View { Rectangle().fill(Theme.divider).frame(height: Theme.hairline) }
}

/// A titled dark card, or the same without the card where the parts stand on black.
struct Card<Content: View>: View {
    @Environment(\.flat) private var flat
    var title: String?
    var inset = EdgeInsets.text
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: flat ? 4 : 10) {
            if let title { Heading(title) }
            VStack(alignment: .leading, spacing: 0) { content }.padding(flat ? EdgeInsets() : inset).card()
        }
    }
}

extension String {
    /// Puts each part of "one · two" on its own line when the text is very large, so that no dot is left hanging and no score is split.
    func stacked(_ textSize: DynamicTypeSize) -> String { textSize.isAccessibilitySize ? replacing(" · ", with: "\n").replacing("–", with: "\u{2060}–\u{2060}") : self }
    /// Lets "one two · three four" go on to the next line only after a dot. At the very large sizes the parts are too long for that.
    func whole(_ textSize: DynamicTypeSize) -> String { textSize.isAccessibilitySize ? stacked(textSize) : components(separatedBy: " · ").map { $0.replacing(" ", with: "\u{A0}") }.joined(separator: "\u{A0}· ") }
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

/// A match rating in the colour it has, or a dash for a match he did not play in. Solid in Bold, a thin line around it in Clean.
struct RatingPill: View {
    @Environment(\.look) private var look
    let rating: Double?
    /// In a result, where it is one of the big numbers.
    var large = false

    var body: some View {
        let color = rating.map(Theme.rating), shape = RoundedRectangle(cornerRadius: large ? 12 : 8)
        Text(rating?.rating ?? "–").display(large ? 40 : 20, large ? .title : .subheadline).monospacedDigit().lineLimit(1).fixedSize()
            .foregroundStyle(look == .bold && color != nil ? .black : .white)
            .padding(.horizontal, large ? 12 : 8).padding(.vertical, large ? 4 : 2)
            .frame(minWidth: large ? 68 : 42)
            .background { if look == .bold { shape.fill(color ?? Theme.fill) } else { shape.strokeBorder(color ?? Theme.divider, lineWidth: 1.5) } }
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
