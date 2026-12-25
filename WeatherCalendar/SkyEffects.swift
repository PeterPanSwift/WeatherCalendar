import SwiftUI

/// Only the transparent sky layer redraws. Keep the illustration and typography still.
struct SkyEffects: View {
    let symbol: String
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var visible = false

    var body: some View {
        Color.clear
            .overlay {
                if visible && phase == .active && !reduceMotion {
                    MovingSky(symbol: symbol)
                }
            }
            .onGeometryChange(for: Bool.self) { geometry in
                guard let viewport = geometry.bounds(of: .scrollView) else { return true }
                return viewport.intersects(CGRect(origin: .zero, size: geometry.size))
            } action: { visible = $0 }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

private struct MovingSky: View {
    let symbol: String

    var body: some View {
        let rain = symbol.contains("rain") || symbol.contains("drizzle")
        let snow = symbol.contains("snow")
        TimelineView(.animation(minimumInterval: 1.0 / 24)) { timeline in
            Canvas { context, size in
                let seconds = timeline.date.timeIntervalSinceReferenceDate
                for i in 0..<(rain ? 22 : 14) {
                    let seed = Double(i)
                    let x = (seed * 0.618 + 0.17).truncatingRemainder(dividingBy: 1)
                    let y = (seed * 0.271 + 0.4).truncatingRemainder(dividingBy: 1)
                    let speed = 0.8 + Double(i % 5) * 0.12
                    let progress = (seconds * speed * (rain ? 0.64 : 0.16) + y).truncatingRemainder(dividingBy: 1)
                    let fade = sin(.pi * progress)
                    var point = CGPoint(x: (0.48 + x * 0.54) * size.width, y: progress * size.height)
                    if rain {
                        point.x -= progress * 35
                        var line = Path()
                        line.move(to: point)
                        line.addLine(to: CGPoint(x: point.x - 3, y: point.y + 10 * speed))
                        context.stroke(line, with: .color(.white.opacity(0.65 * fade)),
                                       style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
                    } else {
                        point.x += sin(progress * 5 + seed) * 11
                        if !snow { point.y = size.height - point.y }
                        let r = (snow ? 2.4 : 1.8) * speed
                        let light = GraphicsContext.Shading.color(.white.opacity(0.92 * fade))
                        if !snow && i.isMultiple(of: 3) {
                            let length = r * (2.3 + sin(seconds * 3 + seed))
                            var star = Path()
                            for corner in 0..<8 {
                                let theta = Double(corner) * .pi / 4
                                let radius = corner.isMultiple(of: 2) ? length : length * 0.26
                                let p = CGPoint(x: point.x + cos(theta) * radius, y: point.y + sin(theta) * radius)
                                if corner == 0 { star.move(to: p) } else { star.addLine(to: p) }
                            }
                            context.fill(star, with: light)
                        } else {
                            context.fill(Path(ellipseIn: CGRect(x: point.x - r, y: point.y - r, width: r*2, height: r*2)), with: light)
                        }
                    }
                }
            }
        }
    }
}

/// A short, purely decorative response to tapping the fox.
struct FoxHearts: View {
    @State private var taps = 0

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            Color.clear
                .frame(width: width * 0.44, height: height)
                .contentShape(Rectangle())
                .onTapGesture { taps += 1 }
                .overlay {
                    ForEach(0..<3) { index in
                        Image(systemName: "heart.fill")
                            .font(.system(size: index == 1 ? 21 : 15))
                            .foregroundStyle(.pink.gradient)
                            .shadow(color: .white.opacity(0.7), radius: 2)
                            .keyframeAnimator(initialValue: 0.0, trigger: taps) { heart, t in
                                let side = Double(index - 1)
                                heart
                                    .opacity(min(1, sin(.pi * t) * 2))
                                    .scaleEffect(0.45 + sin(.pi * t) * 0.75)
                                    .rotationEffect(.degrees(18 * side * t))
                                    .offset(x: side * 36 * t - width * 0.015,
                                            y: -height * t * (index == 1 ? 0.5 : 0.34))
                            } keyframes: { _ in
                                MoveKeyframe(0)
                                LinearKeyframe(1, duration: 1.15)
                                MoveKeyframe(0)
                            }
                    }
                    .allowsHitTesting(false)
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .accessibilityHidden(true)
    }
}
