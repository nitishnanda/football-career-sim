import Foundation
import CoreGraphics

/// Positions are local to the space SwiftUI leaves between the title and the controls.
struct BallPhysics {
    let size: CGSize
    let radius: CGFloat
    var floor: CGFloat { size.height - radius }
    var clearance: CGFloat { max(0, floor - center.y) }
    var gravity: CGFloat { max(900, radius * 12) }
    static let speedLimit: CGFloat = 4300
    private(set) var center: CGPoint
    private(set) var velocity = CGVector.zero
    private(set) var angle: CGFloat = 0
    private(set) var squash: CGFloat = 0
    private(set) var sideImpact = false
    private(set) var isHeld = false
    private var rolling: Bool
    private var extraSpin: CGFloat = 0
    private var origin = CGPoint.zero
    var asleep: Bool { rolling && velocity == .zero && extraSpin == 0 && squash == 0 }

    init(size: CGSize, dropping: Bool = false) {
        self.size = size
        radius = min(size.width * 0.29, size.height * 0.35)
        center = CGPoint(x: size.width / 2, y: dropping ? radius : size.height - radius)
        rolling = !dropping
    }

    private func contained(_ point: CGPoint) -> CGPoint {
        CGPoint(x: min(size.width - radius, max(radius, point.x)), y: min(floor, max(radius, point.y)))
    }

    mutating func grab() {
        origin = center
        isHeld = true
        rolling = false
        velocity = .zero
        extraSpin = 0
    }

    mutating func drag(_ delta: CGSize) {
        guard isHeld else { return }
        let next = contained(CGPoint(x: origin.x + delta.width, y: origin.y + delta.height))
        angle += (next.x - center.x) / max(1, radius)
        center = next
    }

    mutating func fling(_ input: CGVector) {
        isHeld = false
        velocity = input
        capSpeed()
        rolling = center.y == floor && velocity.dy == 0
    }

    private mutating func capSpeed() {
        let speed = hypot(velocity.dx, velocity.dy)
        if speed > Self.speedLimit {
            velocity.dx *= Self.speedLimit / speed
            velocity.dy *= Self.speedLimit / speed
        }
    }

    mutating func tap(offset: CGFloat, reduced: Bool = false) {
        let side = max(-1, min(1, offset))
        let lift = sqrt(2 * gravity * (size.height - 2 * radius) * (reduced ? 0.24 : 0.76))
        fling(CGVector(dx: -side * (reduced ? 145 : 360), dy: -lift))
        extraSpin = -side * 2.2
    }

    private mutating func impact(_ speed: CGFloat, side: Bool) {
        let amount = min(0.055, (speed - 290) / 9000)
        if amount > squash {
            squash = amount
            sideImpact = side
        }
    }

    mutating func advance(_ seconds: TimeInterval) {
        guard seconds.isFinite, seconds > 0 else { return }
        var left = CGFloat(min(seconds, 0.1))
        // Small bounded steps plus reflected overshoot preserve the remaining
        // travel after collisions. Both normals resolve on the same corner step.
        while left > 0 {
            let dt = min(left, 1 / 240.0)
            step(dt)
            left -= dt
        }
    }

    private mutating func step(_ dt: CGFloat) {
        squash = max(0, squash - dt * 0.56)
        if squash == 0 { sideImpact = false }
        guard !isHeld else { return }
        if asleep { return }
        let oldX = center.x
        let oldY = center.y
        let limitX = size.width - radius
        let ground = floor
        center.x += velocity.dx * dt
        if rolling {
            center.y = ground
        } else {
            let g = gravity
            let vy = velocity.dy
            let nextY = oldY + vy * dt + g * dt * dt * 0.5
            velocity.dy += g * dt
            if nextY >= ground && velocity.dy >= 0 {
                // Solve the swept contact time, then use the remainder for the rebound.
                // The positive root is written without subtracting nearly equal speeds.
                let gap = max(0, ground - oldY)
                let incoming = sqrt(vy * vy + 2 * g * gap)
                let hit = vy > 0 ? 2 * gap / (incoming + vy) : (incoming - vy) / g
                let remaining = max(0, dt - hit)
                let rebound = incoming * 0.56
                impact(incoming, side: false)
                velocity.dx *= 0.87
                extraSpin *= 0.64
                if rebound * rebound < g * 1.7 || ground <= radius {
                    velocity.dy = 0
                    center.y = ground
                    rolling = true
                } else {
                    velocity.dy = -rebound + g * remaining
                    center.y = ground - rebound * remaining + g * remaining * remaining * 0.5
                }
            } else {
                center.y = nextY
            }
        }

        let wall: CGFloat = 0.69
        if center.x < radius || center.x > limitX {
            impact(abs(velocity.dx), side: true)
            let left = center.x < radius
            let line = left ? radius : limitX
            center.x = line - (center.x - line) * wall
            velocity.dx = abs(velocity.dx) * wall * (left ? 1 : -1)
        }
        if center.y < radius {
            impact(abs(velocity.dy), side: false)
            center.y = radius + (radius - center.y) * wall
            velocity.dy = abs(velocity.dy) * wall
        }
        center = contained(center)
        if rolling {
            let friction = gravity * 0.15 * dt
            velocity.dx -= min(abs(velocity.dx), friction) * (velocity.dx < 0 ? -1 : 1)
        } else {
            velocity.dx *= exp(-0.38 * dt)
            velocity.dy *= exp(-0.42 * dt)
        }
        angle += (center.x - oldX) / max(1, radius) + extraSpin * dt
        capSpeed()
        extraSpin *= exp((rolling ? -7 : -1.3) * dt)
        if abs(extraSpin) < 0.012 { extraSpin = 0 }
    }
}
