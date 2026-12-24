import SwiftUI

/// A stand-in with live data until Task 7 in docs/plan/PLAN.md builds the real screen.
struct CareerView: View {
    var body: some View {
        Screen(title: "Career") {
            Loaded(name: "career") { (career: CareerData) in
                Card(title: "Overall \(career.ovr)") {
                    Row(label: "Playing style", value: career.style ?? "Not known yet", first: true)
                    Row(label: "Market value", value: career.value)
                    Row(label: "Wage", value: career.contract.wage.map { "€\($0.formatted())k a week" } ?? "None")
                    Row(label: "Runs until", value: career.contract.until.map(String.init) ?? "No contract")
                }
                Card(title: "Attributes") {
                    ForEach(career.attributes, id: \.key) { Row(label: $0.label, value: "\($0.value)", first: $0.key == career.attributes.first?.key) }
                }
                Card(title: "When you peak") {
                    ForEach(career.peaks, id: \.key) { Row(label: $0.label, value: "\($0.from)–\($0.to)", first: $0.key == career.peaks.first?.key) }
                }
            }
        }
    }
}
