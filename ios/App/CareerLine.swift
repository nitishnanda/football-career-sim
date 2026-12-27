import Charts
import SwiftUI

/// His overall in every season from the U18s to today, a point each. Tapping or dragging picks one, and VoiceOver goes through them one by one.
struct CareerLine: View {
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .footnote) private var labels = 20.0
    /// The oldest first, all with an overall.
    let seasons: [CareerData.Season]
    let shown: Int
    let pick: (Int) -> Void

    var body: some View {
        Chart {
            RuleMark(x: .value("Season", Double(shown))).foregroundStyle(Theme.divider).lineStyle(.init(lineWidth: 1))
            ForEach(points, id: \.at) { LineMark(x: .value("Season", Double($0.at)), y: .value("Overall", $0.ovr)) }
                .foregroundStyle(Theme.dash).lineStyle(.init(lineWidth: 2, lineCap: .round, lineJoin: .round))
            ForEach(points, id: \.at) { PointMark(x: .value("Season", Double($0.at)), y: .value("Overall", $0.ovr)).foregroundStyle(Theme.win).symbolSize(seasons.count > 12 ? 24 : 44) }
            ForEach([(300.0, Theme.background), (150, Theme.accent)], id: \.0) { size, color in   // a black ring keeps the line off it
                PointMark(x: .value("Season", Double(shown)), y: .value("Overall", seasons[shown].ovr ?? 0)).foregroundStyle(color).symbolSize(size)
            }
        }
        .chartXScale(domain: seasons.count == 1 ? -1...1 : 0...Double(last), range: .plotDimension(padding: 12))
        .chartYScale(domain: overalls)
        .chartXAxis {
            let ends = [0, last]   // these stay inside the chart, and only the others can be centred
            AxisMarks(values: last == 0 ? [] : ends.map(Double.init)) { mark in AxisValueLabel(anchor: mark.index == 0 ? .topLeading : .topTrailing, collisionResolution: .disabled, horizontalSpacing: 0) { label(mark) } }
            AxisMarks(preset: .aligned, values: ticks.filter { last == 0 || !ends.contains($0) }.map(Double.init)) { mark in AxisValueLabel(collisionResolution: .disabled) { label(mark) } }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 3)) {
                AxisGridLine(stroke: .init(lineWidth: Theme.hairline)).foregroundStyle(Theme.divider)
                AxisValueLabel().font(.footnote).foregroundStyle(Theme.secondary)
            }
        }
        .chartOverlay { chart in
            GeometryReader { space in
                let touch = { (spot: CGPoint) in
                    if let plot = chart.plotFrame, let x = chart.value(atX: spot.x - space[plot].minX, as: Double.self) { pick(min(max(Int(x.rounded()), 0), last)) }
                }
                Color.clear.contentShape(.rect).onTapGesture(perform: touch).gesture(SidewaysDrag(moved: touch))
            }
        }
        .frame(height: 190 + labels)
        .accessibilityElement(children: .ignore)
        .accessibilityChildren {
            HStack(spacing: 0) {
                ForEach(points, id: \.at) { point in
                    Rectangle()
                        .accessibilityLabel(seasons[point.at].spokenOverall)
                        .accessibilityAddTraits(point.at == shown ? [.isButton, .isSelected] : .isButton)
                        .accessibilityAction { pick(point.at) }
                        .accessibilityIdentifier("season-point")
                }
            }
        }
        .accessibilityLabel("Your overall, season by season")
    }

    /// "2044/45", or "2044" when the text is so large that two of them do not fit.
    private func label(_ mark: AxisValue) -> some View {
        let season = seasons[Int(mark.as(Double.self) ?? 0)].season
        return Text(textSize.isAccessibilitySize ? String(season.prefix(4)) : season).font(.footnote).foregroundStyle(Theme.secondary).fixedSize()
    }

    private var last: Int { seasons.count - 1 }
    private var points: [(at: Int, ovr: Int)] { seasons.enumerated().map { ($0, $1.ovr ?? 0) } }

    /// Only as high as he has been, so that the empty space says nothing about how good he can get.
    private var overalls: ClosedRange<Int> {
        let all = points.map(\.ovr), low = all.min() ?? 0, high = all.max() ?? 0, room = max(2, (10 - (high - low)) / 2)
        return (low - room)...(high + room)
    }

    /// The first season, the last, and a few in between when they fit.
    private var ticks: [Int] {
        let count = min(seasons.count, textSize.isAccessibilitySize ? 2 : textSize.stacksColumns || [4, 5].contains(last) ? 3 : 4)   // four of five or six would come in pairs
        return count < 2 ? [0] : (0..<count).map { Int((Double($0 * last) / Double(count - 1)).rounded()) }
    }
}

/// A drag that only starts sideways, so the page still scrolls when a finger moves up or down over the line. The chart's own selection ignores taps, and gets no drags either once a view on top of it takes the taps.
private struct SidewaysDrag: UIGestureRecognizerRepresentable {
    let moved: (CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Sideways { Sideways() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        if [.began, .changed].contains(pan.state) { moved(context.converter.localLocation) }
    }

    final class Sideways: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let speed = (gesture as? UIPanGestureRecognizer)?.velocity(in: gesture.view) else { return true }
            return abs(speed.x) > abs(speed.y)
        }
    }
}

extension CareerData.Season {
    var spokenOverall: String { "\(season), age \(age), overall \(ovr ?? 0)" }
    var team: String { club + (loan ? " (loan)" : "") }
    var line: StatLine { StatLine(name: team, apps: apps, goals: goals, assists: assists, cleanSheets: cleanSheets, avg: avg) }
}
