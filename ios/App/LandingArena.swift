import SwiftUI
import UIKit

/// Where the ball is on the screen, for the kick that carries on after the landing page has gone.
struct BallPose: Equatable {
    var center: CGPoint
    var diameter: CGFloat
    var angle: CGFloat
}

/// Lets the landing page reach the ball it is showing.
@MainActor final class BallHandle { weak var court: BallCourt? }

struct LandingArena: UIViewRepresentable {
    let handle: BallHandle
    let active: Bool
    let reduced: Bool
    let skipping: Bool
    let progress: (Double) -> Void

    func makeUIView(context: Context) -> BallCourt {
        let court = BallCourt()
        handle.court = court
        return court
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: BallCourt, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }

    func updateUIView(_ view: BallCourt, context: Context) {
        view.update(active: active, reduced: reduced, skipping: skipping, progress: progress)
    }

    static func dismantleUIView(_ view: BallCourt, coordinator: ()) { view.stop() }
}

/// Claim the touch on contact, before the large-text scroll view can start scrolling.
private final class CatchGesture: UIPanGestureRecognizer {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        if state == .possible { state = .began }
    }
}

private final class BallTarget: UIView {
    var activate: (() -> Void)?

    override func accessibilityActivate() -> Bool {
        activate?()
        return true
    }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        hypot(point.x - bounds.midX, point.y - bounds.midY) <= bounds.midX
    }
}

final class BallCourt: UIView {
    private let target = BallTarget()
    private let leather = UIImageView(image: UIImage(named: "MatchBall"))
    private let shade = CAGradientLayer()
    private let shadow = CAGradientLayer()
    private var ball = BallPhysics(size: .zero)
    private var active = false
    private var reduced = false
    private var skipping = false
    private var time: Double = 0
    private var progress: ((Double) -> Void)?
    private var clock: CADisplayLink?
    private var previous: CFTimeInterval?
    private var startX: CGFloat = 0
    private var dragged = false
    /// The ball has left, by a kick or a roll, until comeBack().
    private var away = false
    private var side: CGFloat = 1

    init() {
        super.init(frame: .zero)
        clipsToBounds = true
        shadow.type = .radial
        shadow.startPoint = CGPoint(x: 0.5, y: 0.5)
        shadow.endPoint = CGPoint(x: 1, y: 1)
        // On pure black the shadow reads through the faint spill around the contact patch.
        shadow.colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor(white: 0.11, alpha: 1).cgColor, UIColor.clear.cgColor]
        shadow.locations = [0, 0.17, 0.5, 1]
        layer.addSublayer(shadow)
        addSubview(target)
        target.isAccessibilityElement = true
        target.accessibilityIdentifier = "match-ball"
        target.accessibilityLabel = "Football"
        target.accessibilityHint = "Double tap to kick"
        target.accessibilityTraits = .button
        target.activate = { [weak self] in self?.kick(offset: 0) }
        target.addSubview(leather)
        target.layer.addSublayer(shade)
        shade.colors = [UIColor.clear.cgColor, UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.54).cgColor]
        shade.locations = [0, 0.58, 1]
        shade.masksToBounds = true
        let gesture = CatchGesture(target: self, action: #selector(handle(_:)))
        gesture.maximumNumberOfTouches = 1
        target.addGestureRecognizer(gesture)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if let screen = window?.windowScene?.screen { contentScaleFactor = screen.nativeScale }
        syncClock()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != ball.size else { return }
        ball = BallPhysics(size: bounds.size, dropping: time < 1.16)
        drawPose()
        syncClock()
    }

    func update(active: Bool, reduced: Bool, skipping: Bool, progress: @escaping (Double) -> Void) {
        self.progress = progress
        self.active = active
        self.reduced = reduced
        self.skipping = skipping
        if reduced && time < 2 {
            time = 2
            ball = BallPhysics(size: bounds.size)
            drawPose()
        }
        if !active && ball.isHeld { ball.fling(.zero) }
        syncClock()
    }

    func stop() {
        clock?.invalidate()
        clock = nil
        previous = nil
    }

    private func syncClock() {
        guard active, !away, let screen = window?.windowScene?.screen, ball.radius > 0,
              time < 2 || !ball.asleep else { stop(); return }
        guard clock == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        let rate = Float(screen.maximumFramesPerSecond)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: rate, maximum: rate, preferred: rate)
        link.add(to: .main, forMode: .common)
        clock = link
    }

    @objc private func tick(_ link: CADisplayLink) {
        let dt = min(0.1, max(0, link.targetTimestamp - (previous ?? link.timestamp)))
        previous = link.targetTimestamp
        // Skip runs the same transition in at most 0.2 s, including the swept drop.
        let before = time
        if time < 2 {
            time = min(2, time + dt * (skipping ? 10 : 1))
            progress?(time)
        }
        var motion = before >= 2 ? dt : time - max(before, 1.16)
        while motion > 0 {
            let step = min(0.1, motion)
            ball.advance(step)
            motion -= step
        }
        drawPose()
        if time >= 2 && ball.asleep { stop() }
    }

    private func drawPose() {
        let t = min(1, max(0, (time - 0.14) / 0.99))
        let push = t * t * (3 - 2 * t)
        let diameter = ball.radius * 2 * (0.47 + 0.53 * push)
        let lift = min(1, ball.clearance / max(1, bounds.height - 2 * ball.radius))
        let squash = reduced ? 0 : ball.squash
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        target.alpha = min(1, max(0, (time - 0.18) / 0.28))
        target.bounds.size = CGSize(width: diameter, height: diameter)
        // Ease from the stadium perspective into the court before releasing the ball.
        let cameraOffset = (ball.radius - diameter / 2) * 0.42
        target.center = CGPoint(x: ball.center.x, y: ball.center.y + cameraOffset)
        let sx = ball.sideImpact ? 1 - squash : 1
        let sy = ball.sideImpact ? 1 : 1 - squash
        target.transform = CGAffineTransform(scaleX: sx, y: sy)
        if squash > 0 {
            let inset = ball.radius * squash
            if ball.sideImpact { target.center.x += ball.velocity.dx < 0 ? inset : -inset }
            else { target.center.y += ball.velocity.dy <= 0 ? inset : -inset }
        }
        // The 1024 px transparent canvas contains an 804 px ball.
        let side = diameter * 1024 / 804
        leather.bounds.size = CGSize(width: side, height: side)
        leather.center = CGPoint(x: diameter / 2, y: diameter / 2)
        leather.transform = CGAffineTransform(rotationAngle: ball.angle)
        shade.frame = target.bounds
        shade.cornerRadius = diameter / 2
        let depth = diameter * (0.12 + lift * 0.07)
        shadow.bounds.size = CGSize(width: diameter * (1.14 + lift * 0.42), height: depth)
        let fade = min(1, max(0, (time - 0.82) / 0.34))
        let ground = target.center.y + diameter / 2
        shadow.position = CGPoint(x: ball.center.x, y: ground + (bounds.height - ground) * fade - depth * 0.22)
        shadow.opacity = Float((1 - lift * fade * 0.74) * target.alpha)
    }

    @objc private func handle(_ gesture: CatchGesture) {
        guard time >= 2, active, !away else { return }
        let delta = gesture.translation(in: self)
        switch gesture.state {
        case .began:
            startX = gesture.location(in: self).x
            dragged = false
            ball.grab()
        case .changed, .ended:
            if hypot(delta.x, delta.y) >= 6 { dragged = true }
            if dragged {
                ball.drag(CGSize(width: delta.x, height: delta.y))
                drawPose()
            }
            if gesture.state == .ended {
                if dragged {
                    let v = gesture.velocity(in: self)
                    ball.fling(CGVector(dx: v.x, dy: v.y))
                    syncClock()
                } else {
                    kick(offset: (startX - ball.center.x) / max(1, ball.radius))
                }
            }
        case .cancelled, .failed:
            ball.fling(.zero)
            syncClock()
        default: break
        }
    }

    // MARK: - Leaving

    /// Freezes the ball wherever it is, mid-bounce too, and takes it away. The caller draws the kick.
    func kickAway() -> BallPose? {
        guard ball.radius > 0, window != nil else { return nil }
        away = true
        ball.fling(.zero)
        stop()
        target.isHidden = true
        shadow.isHidden = true
        return BallPose(center: target.convert(CGPoint(x: target.bounds.midX, y: target.bounds.midY), to: nil),
                        diameter: target.bounds.width, angle: ball.angle)
    }

    /// Rolls off the nearer side, dropping to the ground on the way if it is in the air.
    func rollOff() {
        guard !away, ball.radius > 0 else { return }
        away = true
        side = ball.center.x < bounds.midX ? -1 : 1
        ball.fling(.zero)
        stop()
        shadow.isHidden = true
        let end = CGPoint(x: side < 0 ? -ball.radius * 1.3 : bounds.width + ball.radius * 1.3, y: ball.floor)
        spin(from: 0, to: (end.x - target.center.x) / ball.radius, seconds: 0.22)
        UIView.animate(withDuration: 0.22, delay: 0, options: .curveEaseIn) {
            self.target.center = end
        } completion: { _ in
            if self.away { self.target.isHidden = true }
        }
    }

    /// Back to its resting place, from the side it left by.
    func comeBack(rolling: Bool) {
        guard away else { return }
        away = false
        ball = BallPhysics(size: bounds.size)
        target.layer.removeAllAnimations()
        target.isHidden = false
        shadow.isHidden = false
        drawPose()
        guard rolling else { return }
        let rest = target.center
        target.center.x = side < 0 ? -ball.radius * 1.3 : bounds.width + ball.radius * 1.3
        spin(from: (target.center.x - rest.x) / ball.radius, to: 0, seconds: 0.35)
        UIView.animate(withDuration: 0.35, delay: 0, options: .curveEaseOut) { self.target.center = rest }
    }

    private func spin(from: CGFloat, to: CGFloat, seconds: Double) {
        let turn = CABasicAnimation(keyPath: "transform.rotation.z")
        turn.fromValue = from
        turn.toValue = to
        turn.duration = seconds
        target.layer.add(turn, forKey: "roll")
    }

    private func kick(offset: CGFloat) {
        ball.tap(offset: offset, reduced: reduced)
        syncClock()
    }
}
