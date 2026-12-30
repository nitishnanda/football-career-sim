import SwiftUI

/// The season's shots on half a pitch, all of them or one kind, where the game recorded them as each match was played (src/42-maps.js).
struct ShotMap: View {
    @Environment(\.flat) private var flat
    @Environment(\.dynamicTypeSize) private var textSize
    let shots: SeasonData.Shots
    @State var kind = "all"

    var body: some View {
        Card(title: "Shot map", inset: .rows) {
            if shots.shots.isEmpty { Text(shots.missing > 0 ? "Places are recorded from your next match on. Earlier shots are not drawn." : "No shots yet this season").foregroundStyle(Theme.secondary).frame(minHeight: 48) } else {
                Picker("Shots", selection: $kind.animation(.easeInOut(duration: 0.2))) { ForEach(shots.groups, id: \.key) { Text($0.label).tag($0.key) } }
                    .pickerStyle(.segmented)
                    .controlSize(.large)
                    .padding(.top, 16)
                VStack(alignment: .leading, spacing: 10) {
                    drawing
                    Legend(marks: [("circle.fill", "Goal"), ("xmark", "No goal")] + (shown.contains(where: \.last) ? [("circle", "Last match")] : []))
                    Text("Club matches." + (shots.missing > 0 ? " \(shots.missing) earlier shot\(shots.missing == 1 ? " has" : "s have") no recorded place." : "")).font(.footnote).foregroundStyle(Theme.secondary)
                }
                .padding(.top, 14)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Drawing of your shots")
                .accessibilityValue("\(shown.count) shown, \(shown.filter(\.last).count) from the last match")
                .accessibilityAddTraits(.isImage)
                .accessibilityIdentifier("shot-map")
                if let group = shots.groups.first(where: { $0.key == kind }) {
                    Tiles(facts: [Fact(label: "Shots", value: "\(group.shots)"), Fact(label: "Goals", value: "\(group.goals)"), Fact(label: "xG", value: group.xg), Fact(label: "Scored", value: group.rate ?? "–")])
                }
            }
        }
    }

    private var shown: [SeasonData.Shots.Shot] { kind == "all" ? shots.shots : shots.shots.filter { $0.kind == kind } }

    private var drawing: some View {
        Canvas { canvas, size in
            let unit = size.width / 100
            func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect { CGRect(x: x * unit, y: y * unit, width: width * unit, height: height * unit) }
            let scale = shown.count > 60 ? 0.6 : 1   // or a full season is one white patch
            let goal = shown.count > 60 ? 0.75 : 1   // shrinks less, so the goals still stand out
            var lines = Path(roundedRect: rect(0.5, 0.5, 99, 61), cornerRadius: 12)   // runs on below the drawing: no shot is further out than 36
            lines.addRect(rect(22, 0.5, 56, 17.5))
            lines.addRect(rect(38, 0.5, 24, 6.5))
            lines.move(to: CGPoint(x: 40 * unit, y: 18 * unit))
            lines.addQuadCurve(to: CGPoint(x: 60 * unit, y: 18 * unit), control: CGPoint(x: 50 * unit, y: 29 * unit))
            canvas.stroke(lines, with: .color(Theme.divider), lineWidth: 1.5)
            for shot in shown.sorted(by: { !$0.goal && $1.goal }) {   // the goals on top
                let spot = CGRect(x: shot.x * unit, y: shot.y * unit, width: 0, height: 0)
                if shot.goal {
                    canvas.fill(Path(ellipseIn: spot.insetBy(dx: -4.5 * goal - 1, dy: -4.5 * goal - 1)), with: .color(flat ? Theme.background : Theme.card))   // keeps goals next to each other apart
                    canvas.fill(Path(ellipseIn: spot.insetBy(dx: -4.5 * goal, dy: -4.5 * goal)), with: .color(.white))
                } else {
                    let box = spot.insetBy(dx: -3 * scale, dy: -3 * scale)
                    var cross = Path()
                    cross.move(to: box.origin); cross.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
                    cross.move(to: CGPoint(x: box.maxX, y: box.minY)); cross.addLine(to: CGPoint(x: box.minX, y: box.maxY))
                    canvas.stroke(cross, with: .color(Theme.dash), lineWidth: 1.8 * scale)
                }
                if shot.last { canvas.stroke(Path(ellipseIn: spot.insetBy(dx: -8 * goal, dy: -8 * goal)), with: .color(.white), lineWidth: 1.5) }
            }
        }
        .aspectRatio(100 / 42, contentMode: .fit)
    }
}

/// Where he was in a match. Drawn from left to right, the way he attacks. His goals and assists are the only lime that cannot be tapped.
struct TouchMap: View {
    let touches: MatchData.Touches

    var body: some View {
        Card(title: "Touch map", inset: .rows) {
            VStack(alignment: .leading, spacing: 10) {
                drawing
                Legend(marks: marks, own: touches.shots.isEmpty ? 1..<marks.count : 1..<marks.count - 1)
                Text("You attack to the right.").font(.footnote).foregroundStyle(Theme.secondary)
            }
            .padding(.vertical, 16)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Drawing of your touches" + (touches.side.map { $0 == "L" ? ", mostly on the left" : ", mostly on the right" } ?? ""))
            .accessibilityValue(marks.dropFirst().map { $0.text.replacing("'", with: "") }.joined(separator: ". "))
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("touch-map")
            ForEach(touches.facts, id: \.label) { Row(label: $0.label, value: $0.value) }
        }
    }

    /// Only what is on the map, the goals and assists with their minutes.
    private var marks: [(icon: String, text: String)] {
        func when(_ spots: [MatchData.Touches.Spot]) -> String { spots.compactMap(\.minute).joined(separator: ", ") }
        return [("circlebadge.fill", "Touch")] + (touches.goals.isEmpty ? [] : [("circle.fill", "Goal " + when(touches.goals))])
            + (touches.assists.isEmpty ? [] : [("arrow.turn.up.right", "Assist " + when(touches.assists))]) + (touches.shots.isEmpty ? [] : [("circle", touches.shots.count == 1 ? "1 other shot" : "\(touches.shots.count) other shots")])
    }

    private var drawing: some View {
        Canvas { canvas, size in
            let unit = size.width / 100
            func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect { CGRect(x: x * unit, y: y * unit, width: width * unit, height: height * unit) }
            func dot(_ spot: MatchData.Touches.Spot, _ radius: Double) -> Path { Path(ellipseIn: CGRect(x: spot.x * unit - radius, y: spot.y * unit - radius, width: radius * 2, height: radius * 2)) }
            canvas.stroke(pitchLines(unit), with: .color(Theme.divider), lineWidth: 1)
            canvas.drawLayer { glow in
                glow.addFilter(.blur(radius: 2 * unit))
                for spot in touches.touches { glow.fill(dot(spot, 3.2 * unit), with: .color(.white.opacity(0.14))) }
            }
            for spot in touches.touches { canvas.fill(dot(spot, 2), with: .color(Theme.secondary)) }
            for spot in touches.shots { canvas.stroke(dot(spot, 4), with: .color(.white), lineWidth: 1.5) }
            for spot in touches.assists {
                var pass = Path()
                pass.move(to: CGPoint(x: spot.x * unit, y: spot.y * unit))
                pass.addQuadCurve(to: CGPoint(x: 92 * unit, y: 32 * unit), control: CGPoint(x: 82 * unit, y: (spot.y - 8) * unit))
                canvas.stroke(pass, with: .color(Theme.accent), style: .init(lineWidth: 1.8, dash: [5, 4]))
            }
            for spot in touches.assists { canvas.fill(dot(spot, 4), with: .color(Theme.accent)) }
            for spot in touches.goals { canvas.fill(dot(spot, 7), with: .color(Theme.accent)) }
        }
        .aspectRatio(100 / 64, contentMode: .fit)
    }
}

/// A whole pitch, 100 by 64.
private func pitchLines(_ unit: Double) -> Path {
    func rect(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> CGRect { CGRect(x: x * unit, y: y * unit, width: width * unit, height: height * unit) }
    var lines = Path(roundedRect: rect(0.5, 0.5, 99, 63), cornerRadius: 12)
    lines.move(to: CGPoint(x: 50 * unit, y: 0.5 * unit)); lines.addLine(to: CGPoint(x: 50 * unit, y: 63.5 * unit))
    lines.addEllipse(in: rect(42, 24, 16, 16))
    for box in [rect(0.5, 14, 14.5, 36), rect(85, 14, 14.5, 36), rect(0.5, 24, 5.5, 16), rect(94, 24, 5.5, 16)] { lines.addRect(box) }
    return lines
}

/// Where he touched the ball this season: the more often, the brighter. Drawn from left to right, the way he attacks.
struct HeatMap: View {
    let shots: SeasonData.Shots

    var body: some View {
        Card(title: "Heat map", inset: .rows) {
            VStack(alignment: .leading, spacing: 10) {
                Canvas { canvas, size in
                    let unit = size.width / 100, across = shots.across, wide = 100 / Double(across), tall = 64 / Double(max(1, shots.heat.count / across)), most = Double(shots.heat.max() ?? 1)
                    canvas.drawLayer { inside in
                        inside.clip(to: Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 12))
                        inside.drawLayer { glow in   // blurred inside the clip, so none of it spills over the edge
                            glow.addFilter(.blur(radius: 4 * unit))
                            for (index, count) in shots.heat.enumerated() where count > 0 {
                                let square = CGRect(x: Double(index % across) * wide * unit, y: Double(index / across) * tall * unit, width: wide * unit, height: tall * unit)
                                glow.fill(Path(square), with: .color(Theme.accent.opacity(0.75 * Double(count) / most)))
                            }
                        }
                    }
                    canvas.stroke(pitchLines(unit), with: .color(Theme.divider), lineWidth: 1)
                }
                .aspectRatio(100 / 64, contentMode: .fit)
                Text("Your touches in club matches. You attack to the right.").font(.footnote).foregroundStyle(Theme.secondary)
            }
            .padding(.vertical, 16)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Heat map of your touches this season")
            .accessibilityAddTraits(.isImage)
            .accessibilityIdentifier("heat-map")
        }
    }
}

/// What the marks on a map mean, next to each other, or under each other when the text is very large.
private struct Legend: View {
    @Environment(\.dynamicTypeSize) private var textSize
    let marks: [(icon: String, text: String)]
    /// The marks that are lime on the map.
    var own = 0..<0

    var body: some View {
        marks.enumerated().reduce(Text("")) { text, mark in
            Text("\(text)\(mark.offset == 0 ? "" : textSize.isAccessibilitySize ? "\n" : "    ")\(Text(Image(systemName: mark.element.icon)).foregroundStyle(own.contains(mark.offset) ? Theme.accent : .white)) \(mark.element.text)")
        }
        .font(.footnote.weight(.semibold))
    }
}
