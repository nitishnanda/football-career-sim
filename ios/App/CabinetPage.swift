import SwiftUI

/// The `cabinet` view: every prize, with when and where it was won.
struct CabinetData: Decodable, Sendable {
    struct Win: Decodable, Sendable { var season: String; var club: String; var note: String? }
    struct Prize: Decodable, Sendable { var key: String; var name: String; var wins: [Win] }
    var team: [Prize]; var personal: [Prize]
}

/// A shelf for the team's trophies and one for his own. What he has not won yet is an empty outline.
struct CabinetPage: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let cabinet: CabinetData

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            PageTitle(title: "Trophy cabinet", note: "Every prize, with when and where you won it")
            shelf("Team", cabinet.team)
            shelf("Personal", cabinet.personal)
        }
    }

    private func shelf(_ title: String, _ prizes: [CabinetData.Prize]) -> some View {
        let won = prizes.filter { !$0.wins.isEmpty }.count, columns = textSize.stacksColumns ? 1 : 2
        return VStack(alignment: .leading, spacing: 10) {
            Heading(title)
            Text("\(won) of \(prizes.count) won").foregroundStyle(Theme.secondary)
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(Array(stride(from: 0, to: prizes.count, by: columns)), id: \.self) { start in
                    GridRow(alignment: .top) {
                        ForEach(prizes[start..<min(start + columns, prizes.count)], id: \.name) { tile($0) }
                    }
                }
            }
        }
    }

    private func tile(_ prize: CabinetData.Prize) -> some View {
        let won = !prize.wins.isEmpty
        return VStack(spacing: 8) {
            Group {
                if won {
                    TrophyArt(key: prize.key).fill(Theme.accent, style: FillStyle(eoFill: TrophyArt.cutOut.contains(prize.key)))
                } else {
                    TrophyArt(key: prize.key).stroke(Theme.secondary.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
            }
            .frame(width: 64, height: 64)
            Text(prize.name).fontWeight(.semibold).foregroundStyle(won ? .primary : Theme.secondary)
            if won {
                ForEach(prize.wins.indices, id: \.self) { i in
                    let win = prize.wins[i]
                    Text([win.season, win.club, win.note].compactMap(\.self).joined(separator: " · ")).font(.footnote).monospacedDigit().foregroundStyle(Theme.secondary)
                }
            } else {
                Text("Still to win").font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .padding(.vertical, 16).padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.card.opacity(won ? 1 : 0.5), in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(won
            ? "\(prize.name), won " + prize.wins.map { [$0.season, $0.club, $0.note].compactMap(\.self).joined(separator: ", ") }.joined(separator: "; ")
            : "\(prize.name), still to win")
        .accessibilityIdentifier("prize")
    }
}

/// The app's own drawings, one for each kind of prize, on a 100 by 100 field. None copies a real trophy or logo.
struct TrophyArt: Shape {
    /// The drawings whose inner shapes are holes.
    static let cutOut: Set = ["league", "bdo", "gboot", "potsn", "medal", "afcon", "gold"]
    let key: String

    func path(in rect: CGRect) -> Path {
        var p = Path()
        func shape(_ points: [(CGFloat, CGFloat)]) { p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }); p.closeSubpath() }
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { p.addRoundedRect(in: CGRect(x: x, y: y, width: w, height: h), cornerSize: CGSize(width: 2, height: 2)) }
        func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { p.addEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
        func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            shape((0..<10).map { i in
                let a = CGFloat(i) * .pi / 5 - .pi / 2, d = i.isMultiple(of: 2) ? r : r * 0.45
                return (x + cos(a) * d, y + sin(a) * d)
            })
        }
        func base(_ top: CGFloat = 82) { box(34, top, 32, 6); box(26, top + 8, 48, 9) }
        switch key {
        case "ucl": star(50, 22, 18); shape([(38, 44), (62, 44), (55, 80), (45, 80)]); base()
        case "uel": shape([(42, 8), (58, 8), (66, 80), (34, 80)]); base()
        case "uecl": shape([(50, 6), (76, 34), (50, 78), (24, 34)]); shape([(50, 22), (38, 35), (50, 58), (62, 35)]); base()
        case "wc": circle(50, 30, 16); shape([(22, 20), (30, 52), (48, 62), (46, 80), (54, 80), (52, 62), (70, 52), (78, 20), (68, 46), (50, 54), (32, 46)]); base()
        case "euro": shape([(30, 14), (70, 14), (60, 30), (70, 46), (30, 46), (40, 30)]); box(47, 46, 6, 34); base()
        case "copa": circle(50, 30, 15); for i in 0..<8 { let a = CGFloat(i) * .pi / 4; circle(50 + cos(a) * 24, 30 + sin(a) * 24, 4) }; box(46, 56, 8, 24); base()
        case "afcon": shape([(50, 6), (78, 62), (22, 62)]); shape([(50, 30), (64, 56), (36, 56)]); box(46, 62, 8, 18); base()
        case "asian": for i in 0..<3 { shape([(50, 8 + CGFloat(i) * 20), (74 - CGFloat(i) * 8, 24 + CGFloat(i) * 20), (50, 32 + CGFloat(i) * 20), (26 + CGFloat(i) * 8, 24 + CGFloat(i) * 20)]) }; box(46, 72, 8, 10); base()
        case "gold": shape([(36, 10), (64, 10), (78, 34), (64, 58), (36, 58), (22, 34)]); circle(50, 34, 12); box(46, 58, 8, 22); base()
        case "league": circle(50, 46, 40); circle(50, 46, 30); star(50, 46, 20); box(30, 90, 40, 8)
        case "cup": shape([(24, 14), (76, 14), (68, 46), (56, 56), (44, 56), (32, 46)]); box(46, 56, 8, 24); base()
        case "lcup": shape([(32, 20), (68, 20), (62, 56), (38, 56)]); box(16, 24, 12, 6); box(16, 24, 6, 22); box(72, 24, 12, 6); box(78, 24, 6, 22); box(46, 56, 8, 24); base()
        case "scup": shape([(20, 12), (80, 12), (76, 56), (50, 78), (24, 56)]); star(50, 39, 17); base(80)
        case "bdo": star(50, 40, 38); circle(50, 41, 9); base()
        case "gboy", "kopa": shape([(50, 6), (74, 36), (60, 36), (60, 58), (40, 58), (40, 36), (26, 36)]); if key == "kopa" { star(50, 70, 10) } else { box(40, 64, 20, 10) }; base()
        case "yashin": for i in 0..<4 { box(28 + CGFloat(i) * 12, i == 0 || i == 3 ? 18 : 10, 9, 36) }; box(28, 42, 45, 28); shape([(73, 58), (88, 40), (94, 47), (73, 70)]); base()
        case "gboot": circle(50, 40, 34); circle(50, 40, 23); circle(50, 40, 12); box(46, 74, 8, 8); base()
        default: shape([(33, 67), (22, 94), (38, 86), (46, 94), (48, 72)]); shape([(67, 67), (78, 94), (62, 86), (54, 94), (52, 72)]); circle(50, 38, 32); star(50, 38, 20)
        }
        return p.applying(CGAffineTransform(a: rect.width / 100, b: 0, c: 0, d: rect.height / 100, tx: rect.minX, ty: rect.minY))
    }
}
