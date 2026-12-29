import SwiftUI

struct Leaving { var ball: BallPose? }

/// Continue Career, in under 0.8 seconds: the ball is kicked at the screen, fills it, and clears to show what is behind.
/// Without a ball (Reduce Motion) it is a fade through black. A tap ends either at once.
struct LeaveLanding: View {
    let ball: BallPose?
    /// Called while the screen is covered, to swap what is underneath.
    let reveal: () -> Void
    let done: () -> Void
    @State private var full = false
    @State private var clear = false

    private static let image = UIImage(named: "MatchBall")

    var body: some View {
        GeometryReader { screen in
            ZStack {
                if let ball {
                    // the ball is 804 of the picture's 1024 pixels
                    let across = full ? hypot(screen.size.width, screen.size.height) * (clear ? 1.7 : 1.15) : ball.diameter
                    if let image = Self.image {
                        Image(uiImage: image).resizable()
                            .frame(width: across * 1024 / 804, height: across * 1024 / 804)
                            .rotationEffect(.radians(ball.angle + (full ? 1.4 : 0)))
                            .overlay {
                                Circle().fill(LinearGradient(stops: [.init(color: .clear, location: 0.58), .init(color: .black.opacity(0.54), location: 1)], startPoint: .top, endPoint: .bottom))
                                    .frame(width: across, height: across)
                            }
                            .position(full ? CGPoint(x: screen.size.width / 2, y: screen.size.height / 2) : ball.center)
                            .opacity(clear ? 0 : 1)
                    }
                } else {
                    Color.black.opacity(full && !clear ? 1 : 0)
                }
                Color.clear.contentShape(Rectangle()).onTapGesture(perform: done)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeIn(duration: ball == nil ? 0.2 : 0.24)) { full = true } completion: {
                reveal()
                withAnimation(.easeOut(duration: 0.2)) { clear = true } completion: { done() }
            }
        }
    }
}

/// With Reduce Motion, Create your player arrives from the landing page without sliding, and fades in.
struct FadeIn: ViewModifier {
    let on: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || !(on && reduced) ? 1 : 0)
            .onAppear { withAnimation(.easeOut(duration: 0.25)) { shown = true } }
    }
}
