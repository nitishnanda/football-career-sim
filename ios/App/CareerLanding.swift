import SwiftUI

struct CareerLanding: View {
    @Environment(Engine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 54
    @State private var courtVisible = true
    @State private var asking = false
    @State private var exporting = false
    @State private var skipping = false
    @State private var elapsed: Double = 0
    @State private var ball = BallHandle()
    /// New Career has been chosen and the create sheet is not up yet. Nothing else can start in between.
    @State private var leaving = false
    @State private var faded = false
    let resume: (BallPose?) -> Void

    private static let lime = Color(red: 198/255, green: 241/255, blue: 53/255)
    private var active: Bool {
        courtVisible && phase == .active && !asking && !exporting && engine.sheet != .create && engine.message == nil
    }

    var body: some View {
        let time = reduced ? 2 : elapsed
        GeometryReader { bounds in
            ZStack {
                if time < 1.25 {
                    StadiumReveal(time: time)
                        .ignoresSafeArea()
                }
                ScrollView {
                    LandingLayout(height: bounds.size.height) {
                        title(width: bounds.size.width)
                            .opacity(ramp(time, 1.36, 1.72))
                        LandingArena(handle: ball, active: active, reduced: reduced, skipping: skipping) { elapsed = $0 }
                            .clipped()
                            .onScrollVisibilityChange(threshold: 0.01) { courtVisible = $0 }
                        controls
                            .opacity(ramp(time, 1.55, 2))
                    }
                    .frame(width: bounds.size.width)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
                .allowsHitTesting(time >= 2)
                .accessibilityHidden(time < 2)
                .opacity(faded ? 0 : 1)
                if leaving {
                    Color.clear.contentShape(Rectangle()).ignoresSafeArea()
                        .onTapGesture { present(animated: false) }
                        .accessibilityHidden(true)
                }
                if time < 2 {
                    Button {
                        skipping = true
                    } label: {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Skip intro")
                    .accessibilityIdentifier("skip-intro")
                    .ignoresSafeArea()
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .foregroundStyle(.white)
        .onChange(of: reduced, initial: true) { if reduced { elapsed = 2 } }
        .modifier(KeepingTheCareer(asking: $asking, exporting: $exporting, create: create))
        .onChange(of: engine.sheet) { old, new in
            guard old == .create, new != .create else { return }
            ball.court?.comeBack(rolling: !reduced)
            withAnimation(.easeOut(duration: 0.25)) { faded = false }
        }
    }

    private func create() {
        guard !leaving, engine.sheet != .create else { return }
        leaving = true
        if reduced { withAnimation(.easeIn(duration: 0.25)) { faded = true } }
        else { ball.court?.rollOff() }
        Task {
            try? await Task.sleep(for: .milliseconds(180))
            present(animated: !reduced)
        }
    }

    /// The end of the way out to Create your player. A tap comes here early.
    private func present(animated: Bool) {
        guard leaving else { return }
        leaving = false
        var transaction = Transaction()
        transaction.disablesAnimations = !animated
        withTransaction(transaction) { engine.sheet = .create }
    }

    private func leave() {
        guard !leaving else { return }
        resume(reduced ? nil : ball.court?.kickAway())
    }

    private func title(width: CGFloat) -> some View {
        let size = min(titleSize, width * 0.158)
        return VStack(alignment: .leading, spacing: -size * 0.20) {
            Text("Football")
            Text("Career Sim").foregroundStyle(Self.lime)
        }
        .font(.system(size: size, weight: .bold))
        .tracking(-size * 0.031)
        .lineLimit(1)
        .minimumScaleFactor(0.75)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 22)
        .padding(.top, 18)
        .padding(.bottom, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Football Career Sim")
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("career-title")
    }

    private var controls: some View {
        VStack(spacing: 10) {
            if let season = engine.season {
                Button(action: leave) {
                    card(season)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("active-save")
                .padding(.bottom, 2)
                action("Continue Career", symbol: "play.fill", primary: true, perform: leave)
                    .accessibilityIdentifier("resume")
            }
            action("New Career", symbol: "plus", primary: false) {
                if engine.season == nil { create() }
                else { asking = true }
            }
            .accessibilityIdentifier("new")
            action("Career Slots", symbol: "square.stack", primary: false) { engine.sheet = .slots }
                .accessibilityIdentifier("slots")
        }
        .disabled(engine.busy)
        .padding(.horizontal, 18)
        .padding(.bottom, 6)
    }

    private func card(_ season: SeasonData) -> some View {
        let player = season.player
        let detail = "\(player.club) · \(season.seasonLabel) · Age \(player.age) · \(player.ovr) OVR"
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            ClubBadge(name: player.club, clubId: player.clubId, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(player.name).font(.subheadline.weight(.semibold))
                Text(detail).font(.footnote).foregroundStyle(Color(white: 0.68)).monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            if !textSize.isAccessibilitySize {
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(Color(white: 0.065), in: shape)
        .overlay { shape.strokeBorder(.white.opacity(0.28), lineWidth: 0.8) }
        .contentShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(player.name), \(detail)")
    }

    private func action(_ title: String, symbol: String, primary: Bool, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HStack(spacing: 9) {
                Image(systemName: symbol).font(.subheadline.bold()).accessibilityHidden(true)
                Text(title).font(.body.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(primary ? Color.black : .white)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(primary ? Self.lime : Color(white: 0.065), in: Capsule())
            .overlay { if !primary { Capsule().strokeBorder(.white.opacity(0.28), lineWidth: 0.8) } }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// Preserve room for a playable ball even when the large-text controls require scrolling.
private struct LandingLayout: Layout {
    let height: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        let fit = ProposedViewSize(width: width, height: nil)
        let fixed = subviews[0].sizeThatFits(fit).height + subviews[2].sizeThatFits(fit).height
        return CGSize(width: width, height: max(height, fixed + 184))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let fit = ProposedViewSize(width: bounds.width, height: nil)
        let top = subviews[0].sizeThatFits(fit).height
        let bottom = subviews[2].sizeThatFits(fit).height
        subviews[0].place(at: bounds.origin, anchor: .topLeading, proposal: fit)
        subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY + top), anchor: .topLeading,
                          proposal: ProposedViewSize(width: bounds.width, height: bounds.height - top - bottom))
        subviews[2].place(at: CGPoint(x: bounds.minX, y: bounds.maxY), anchor: .bottomLeading, proposal: fit)
    }
}

private func ramp(_ time: Double, _ start: Double, _ end: Double) -> Double {
    let t = min(1, max(0, (time - start) / (end - start)))
    return t * t * (3 - 2 * t)
}

private struct StadiumReveal: View {
    let time: Double
    private static let image = UIImage(named: "StadiumBackdrop")

    var body: some View {
        GeometryReader { bounds in
            if let image = Self.image {
                let push = ramp(time, 0.14, 1.13)
                let width = bounds.size.width
                let height = width * image.size.height / image.size.width
                Image(uiImage: image).resizable()
                    .frame(width: width, height: height)
                    .overlay(alignment: .top) {
                        HStack(spacing: 0) {
                            ForEach(0..<3) { bank in
                                let start = 0.07 + Double(bank) * 0.09
                                let flash = ramp(time, start, start + 0.08) * (1 - ramp(time, start + 0.08, start + 0.39))
                                Ellipse().fill(.white).blur(radius: 12).opacity(flash * 0.8)
                            }
                        }
                        .frame(height: width * 0.055)
                        .offset(y: width * 0.156)
                    }
                    .scaleEffect(1 + 0.27 * push, anchor: UnitPoint(x: 0.5, y: 0.22))
                    .offset(y: max(0, bounds.size.height * 0.44 - width * 0.92))
                    .opacity(ramp(time, 0, 0.36) * (1 - ramp(time, 0.81, 1.25)))
            }
        }
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
