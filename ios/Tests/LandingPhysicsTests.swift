import Foundation
import Testing
@testable import FootballCareer

struct LandingPhysicsTests {
    @Test func flingAndDropStayInside() {
        for height: CGFloat in [184, 344, 438, 596] {
            for fps: Double in [10, 60, 120] {
                var ball = BallPhysics(size: CGSize(width: 375, height: height), dropping: true)
                for direction in [CGVector.zero, CGVector(dx: -9000, dy: -7000), CGVector(dx: 8800, dy: -5000), CGVector(dx: 0, dy: 9800)] {
                    ball.fling(direction)
                    var hit = false
                    for _ in 0..<Int(fps * 10) {
                        ball.advance(1 / fps)
                        hit = hit || ball.squash > 0
                        guard ball.center.x >= ball.radius, ball.center.x <= ball.size.width - ball.radius,
                              ball.center.y >= ball.radius, ball.center.y <= ball.floor,
                              hypot(ball.velocity.dx, ball.velocity.dy) <= BallPhysics.speedLimit + 0.001 else {
                            Issue.record("Escaped field or speed limit")
                            return
                        }
                        if ball.asleep { break }
                    }
                    #expect(ball.asleep)
                    #expect(ball.center.y == ball.floor)
                    // A 10 Hz sample can fall between the start and end of the short deformation.
                    if direction != .zero && fps >= 60 { #expect(hit) }
                    let rest = ball.center
                    ball.advance(0.1)
                    #expect(ball.center == rest)
                }
            }
        }
    }

    @Test func kicksRollAndWalls() {
        var ball = BallPhysics(size: CGSize(width: 375, height: 412))
        for side: CGFloat in [-1, 1] {
            ball.grab()
            ball.tap(offset: side)
            #expect(ball.velocity.dx * side < 0 && ball.velocity.dy < 0)
            ball.grab()
            ball.drag(CGSize(width: side * 999, height: -999))
            #expect(ball.center.y == ball.radius)
            ball.fling(CGVector(dx: side * 1500, dy: -1000))
            ball.advance(1 / 120)
            #expect(ball.velocity.dx * side < 0 && ball.velocity.dy > 0)
        }
        ball.grab()
        ball.drag(CGSize(width: -9999, height: 9999))
        ball.fling(CGVector(dx: 180, dy: 0))
        let start = ball.angle
        ball.advance(0.1)
        #expect(ball.angle > start && ball.velocity.dx < 180)
        for _ in 0..<180 { ball.advance(1 / 60) }
        #expect(ball.asleep)
    }
}
