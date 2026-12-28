import SwiftUI

/// Where the data comes from, in the same words as on the website.
struct AboutSheet: View {
    private struct About: Decodable, Sendable { var text: String }

    var body: some View {
        SheetFrame(title: "About the data", leave: "Close", news: false) {
            Loaded(name: "about") { (about: About) in
                Text(about.text).accessibilityIdentifier("credits")
                VStack(spacing: 0) {
                    link("Wikipedia", "https://en.wikipedia.org")
                    link("Creative Commons BY-SA 4.0 licence", "https://creativecommons.org/licenses/by-sa/4.0/")
                }
            }
        }
    }

    private func link(_ title: String, _ address: String) -> some View {
        VStack(spacing: 0) {
            Line()
            Link(destination: URL(string: address)!) {
                HStack(spacing: 12) { Text(title).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading); Image(systemName: "arrow.up.right").font(.footnote.weight(.semibold)).accessibilityHidden(true) }
                    .foregroundStyle(Theme.accent).padding(.vertical, 8).frame(minHeight: 60).contentShape(.rect)
            }
        }
    }
}
