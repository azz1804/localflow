import SwiftUI

/// Renders a LocalFlow orb as a glass sphere holding soft, slowly drifting
/// colour fields. Every material shares the same glass (depth, rim light,
/// specular highlight, glow); materials differ by palette, field layout and
/// motion. Event Horizon is drawn as a black hole with an accretion disk.
enum GlassOrbRenderer {
    enum Tone {
        case primary
        case secondary
        case accent
        case highlight
    }

    /// A soft colour field, in coordinates normalised to the sphere's
    /// bounding square (0...1).
    struct Field {
        var x: CGFloat
        var y: CGFloat
        var radiusX: CGFloat
        var radiusY: CGFloat
        var tone: Tone
        var opacity: Double
        var driftX: CGFloat
        var driftY: CGFloat
        var period: Double
        var phase: Double
    }

    struct Profile {
        var fields: [Field]
        /// Blur radius as a fraction of the sphere diameter.
        var blur: CGFloat
        var glow: Double
        var specular: Double
        var isBlackHole = false
    }

    static func profile(for material: OrbMaterial) -> Profile {
        typealias F = Field
        switch material {
        case .water:
            return Profile(
                fields: [
                    F(x: 0.32, y: 0.35, radiusX: 0.29, radiusY: 0.26, tone: .secondary, opacity: 0.95, driftX: 0.07, driftY: 0.07, period: 13, phase: 0),
                    F(x: 0.69, y: 0.66, radiusX: 0.27, radiusY: 0.25, tone: .accent, opacity: 0.85, driftX: 0.08, driftY: 0.07, period: 16, phase: 1.7),
                    F(x: 0.60, y: 0.26, radiusX: 0.16, radiusY: 0.13, tone: .highlight, opacity: 0.75, driftX: 0.07, driftY: 0.06, period: 11, phase: 3.1),
                    F(x: 0.29, y: 0.75, radiusX: 0.20, radiusY: 0.18, tone: .primary, opacity: 0.6, driftX: 0.08, driftY: 0.05, period: 18, phase: 4.4)
                ],
                blur: 0.095,
                glow: 0.6,
                specular: 0.6
            )
        case .wind:
            return Profile(
                fields: [
                    F(x: 0.44, y: 0.30, radiusX: 0.50, radiusY: 0.095, tone: .secondary, opacity: 0.95, driftX: 0.155, driftY: 0.012, period: 6, phase: 0),
                    F(x: 0.56, y: 0.55, radiusX: 0.54, radiusY: 0.107, tone: .accent, opacity: 0.85, driftX: 0.14, driftY: 0.012, period: 7.5, phase: 2.2),
                    F(x: 0.48, y: 0.43, radiusX: 0.30, radiusY: 0.048, tone: .highlight, opacity: 0.8, driftX: 0.18, driftY: 0, period: 5, phase: 1.1),
                    F(x: 0.50, y: 0.77, radiusX: 0.48, radiusY: 0.12, tone: .primary, opacity: 0.7, driftX: 0.12, driftY: 0, period: 9, phase: 3.6)
                ],
                blur: 0.077,
                glow: 0.6,
                specular: 0.6
            )
        case .earth:
            return Profile(
                fields: [
                    F(x: 0.33, y: 0.38, radiusX: 0.30, radiusY: 0.27, tone: .secondary, opacity: 0.95, driftX: 0.05, driftY: 0.05, period: 17, phase: 0),
                    F(x: 0.69, y: 0.63, radiusX: 0.29, radiusY: 0.25, tone: .accent, opacity: 0.8, driftX: 0.05, driftY: 0.06, period: 20, phase: 1.9),
                    F(x: 0.56, y: 0.29, radiusX: 0.18, radiusY: 0.155, tone: .highlight, opacity: 0.85, driftX: 0.05, driftY: 0.05, period: 14, phase: 3.3),
                    F(x: 0.32, y: 0.74, radiusX: 0.21, radiusY: 0.18, tone: .primary, opacity: 0.6, driftX: 0.06, driftY: 0.04, period: 22, phase: 4.8)
                ],
                blur: 0.107,
                glow: 0.55,
                specular: 0.6
            )
        case .aurora:
            return Profile(
                fields: [
                    F(x: 0.30, y: 0.48, radiusX: 0.095, radiusY: 0.45, tone: .secondary, opacity: 0.95, driftX: 0.05, driftY: 0.03, period: 10, phase: 0),
                    F(x: 0.52, y: 0.44, radiusX: 0.12, radiusY: 0.49, tone: .accent, opacity: 0.85, driftX: 0.06, driftY: 0.03, period: 12, phase: 1.6),
                    F(x: 0.73, y: 0.51, radiusX: 0.083, radiusY: 0.42, tone: .highlight, opacity: 0.8, driftX: 0.05, driftY: 0.02, period: 9, phase: 3.2),
                    F(x: 0.50, y: 0.82, radiusX: 0.42, radiusY: 0.155, tone: .primary, opacity: 0.6, driftX: 0.05, driftY: 0.02, period: 14, phase: 4.1)
                ],
                blur: 0.071,
                glow: 0.6,
                specular: 0.6
            )
        case .lava:
            return Profile(
                fields: [
                    F(x: 0.50, y: 0.48, radiusX: 0.26, radiusY: 0.25, tone: .secondary, opacity: 0.95, driftX: 0.02, driftY: 0.02, period: 7, phase: 0),
                    F(x: 0.29, y: 0.69, radiusX: 0.27, radiusY: 0.24, tone: .accent, opacity: 0.8, driftX: 0.07, driftY: 0.05, period: 15, phase: 1.4),
                    F(x: 0.74, y: 0.32, radiusX: 0.21, radiusY: 0.19, tone: .highlight, opacity: 0.75, driftX: 0.07, driftY: 0.07, period: 13, phase: 2.9),
                    F(x: 0.74, y: 0.76, radiusX: 0.24, radiusY: 0.20, tone: .primary, opacity: 0.7, driftX: 0.07, driftY: 0.06, period: 17, phase: 4.2)
                ],
                blur: 0.1,
                glow: 0.8,
                specular: 0.45
            )
        case .galaxy:
            return Profile(
                fields: [
                    F(x: 0.36, y: 0.40, radiusX: 0.32, radiusY: 0.18, tone: .secondary, opacity: 0.85, driftX: 0.05, driftY: 0.04, period: 24, phase: 0),
                    F(x: 0.67, y: 0.61, radiusX: 0.30, radiusY: 0.17, tone: .accent, opacity: 0.7, driftX: 0.05, driftY: 0.04, period: 28, phase: 1.8),
                    F(x: 0.56, y: 0.35, radiusX: 0.13, radiusY: 0.11, tone: .highlight, opacity: 0.6, driftX: 0.04, driftY: 0.04, period: 20, phase: 3.4),
                    F(x: 0.38, y: 0.71, radiusX: 0.21, radiusY: 0.13, tone: .primary, opacity: 0.5, driftX: 0.05, driftY: 0.03, period: 30, phase: 5)
                ],
                blur: 0.12,
                glow: 0.35,
                specular: 0.55
            )
        case .ice:
            return Profile(
                fields: [
                    F(x: 0.36, y: 0.36, radiusX: 0.27, radiusY: 0.24, tone: .secondary, opacity: 0.85, driftX: 0.04, driftY: 0.04, period: 22, phase: 0),
                    F(x: 0.68, y: 0.64, radiusX: 0.26, radiusY: 0.24, tone: .accent, opacity: 0.75, driftX: 0.04, driftY: 0.05, period: 26, phase: 2),
                    F(x: 0.57, y: 0.27, radiusX: 0.20, radiusY: 0.155, tone: .highlight, opacity: 0.9, driftX: 0.04, driftY: 0.03, period: 18, phase: 3.5),
                    F(x: 0.32, y: 0.73, radiusX: 0.18, radiusY: 0.155, tone: .primary, opacity: 0.55, driftX: 0.05, driftY: 0.03, period: 28, phase: 4.6)
                ],
                blur: 0.09,
                glow: 0.45,
                specular: 0.85
            )
        case .plasma:
            return Profile(
                fields: [
                    F(x: 0.32, y: 0.35, radiusX: 0.27, radiusY: 0.24, tone: .secondary, opacity: 0.95, driftX: 0.12, driftY: 0.1, period: 6, phase: 0),
                    F(x: 0.69, y: 0.66, radiusX: 0.26, radiusY: 0.24, tone: .accent, opacity: 0.9, driftX: 0.13, driftY: 0.1, period: 7, phase: 1.5),
                    F(x: 0.61, y: 0.27, radiusX: 0.14, radiusY: 0.12, tone: .highlight, opacity: 0.85, driftX: 0.1, driftY: 0.09, period: 5, phase: 2.7),
                    F(x: 0.29, y: 0.75, radiusX: 0.19, radiusY: 0.17, tone: .primary, opacity: 0.7, driftX: 0.13, driftY: 0.07, period: 8, phase: 4)
                ],
                blur: 0.077,
                glow: 0.75,
                specular: 0.6
            )
        case .prism:
            return Profile(
                fields: [
                    F(x: 0.30, y: 0.40, radiusX: 0.24, radiusY: 0.24, tone: .primary, opacity: 0.85, driftX: 0.05, driftY: 0.05, period: 12, phase: 0),
                    F(x: 0.70, y: 0.44, radiusX: 0.24, radiusY: 0.24, tone: .secondary, opacity: 0.85, driftX: 0.05, driftY: 0.05, period: 14, phase: 2.1),
                    F(x: 0.50, y: 0.74, radiusX: 0.25, radiusY: 0.21, tone: .accent, opacity: 0.85, driftX: 0.04, driftY: 0.06, period: 13, phase: 4.2),
                    F(x: 0.50, y: 0.29, radiusX: 0.18, radiusY: 0.14, tone: .highlight, opacity: 0.9, driftX: 0.04, driftY: 0.05, period: 10, phase: 1)
                ],
                blur: 0.083,
                glow: 0.6,
                specular: 0.8
            )
        case .eclipse:
            return Profile(
                fields: [],
                blur: 0.095,
                glow: 0.55,
                specular: 0.35,
                isBlackHole: true
            )
        }
    }

    /// Builds a `Canvas` renderer outside any actor.
    ///
    /// SwiftUI is allowed to call a canvas renderer from its
    /// `com.apple.SwiftUI.AsyncRenderer` thread: always with
    /// `rendersAsynchronously`, and whenever an animation has to keep running
    /// while the main thread is busy (starting a recording is such a moment).
    /// A closure written inline in a view's `body` is inferred `@MainActor`,
    /// and a Swift 6 build traps as soon as such a closure runs off the main
    /// thread, which quits the app. Forming the closure here keeps it
    /// nonisolated; it only captures `Sendable` values and `draw` touches no
    /// actor state.
    static func makeRenderer(
        theme: OrbTheme,
        time: TimeInterval,
        cursor: CGPoint = CGPoint(x: 0.5, y: 0.5),
        interaction: CGFloat = 0,
        energy: CGFloat = 0,
        showsGlow: Bool = true
    ) -> @Sendable (inout GraphicsContext, CGSize) -> Void {
        { context, size in
            draw(
                in: &context,
                size: size,
                theme: theme,
                time: time,
                cursor: cursor,
                interaction: interaction,
                energy: energy,
                showsGlow: showsGlow
            )
        }
    }

    /// Radius, as a fraction of the sphere diameter, where the glow starts.
    /// It sits under the sphere so the two blend at the rim.
    static let glowInnerRadiusFraction: CGFloat = 0.46

    static func draw(
        in context: inout GraphicsContext,
        size: CGSize,
        theme: OrbTheme,
        time: TimeInterval,
        cursor: CGPoint = CGPoint(x: 0.5, y: 0.5),
        interaction: CGFloat = 0,
        energy: CGFloat = 0,
        showsGlow: Bool = true
    ) {
        let energy = max(0, min(1, energy))
        let profile = Self.profile(for: theme.material)
        let diameter = min(size.width, size.height) * 0.84
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let sphere = CGRect(
            x: center.x - diameter / 2,
            y: center.y - diameter / 2,
            width: diameter,
            height: diameter
        )
        let spherePath = Path(ellipseIn: sphere)

        // Outer glow, breathing slowly. It is a radial gradient that reaches
        // zero on the circle inscribed in the canvas: a blurred fill spread
        // past the canvas edges, which cut it into a visible square.
        if showsGlow {
            let glowPulse = 0.85 + 0.15 * sin(time * 2 * .pi / 6)
            let glowAlpha = min(
                1,
                profile.glow * 0.42 * glowPulse * (1 + Double(energy) * 1.2)
            )
            let innerRadius = diameter * glowInnerRadiusFraction
            // A little inside the edge so antialiasing leaves no trace on it.
            let outerRadius = min(size.width, size.height) / 2 * 0.97
            if outerRadius > innerRadius {
                let glowColor = theme.secondary.color
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: center.x - outerRadius,
                        y: center.y - outerRadius,
                        width: outerRadius * 2,
                        height: outerRadius * 2
                    )),
                    with: .radialGradient(
                        Gradient(stops: [
                            .init(color: glowColor.opacity(glowAlpha), location: 0),
                            .init(color: glowColor.opacity(glowAlpha * 0.55), location: 0.3),
                            .init(color: glowColor.opacity(glowAlpha * 0.16), location: 0.68),
                            .init(color: glowColor.opacity(0), location: 1)
                        ]),
                        center: center,
                        startRadius: innerRadius,
                        endRadius: outerRadius
                    )
                )
            }
        }

        context.drawLayer { orb in
            orb.clip(to: spherePath)

            orb.fill(
                spherePath,
                with: .radialGradient(
                    Gradient(colors: [theme.primary.color, theme.baseDark.color]),
                    center: point(0.5, 0.42, in: sphere),
                    startRadius: 0,
                    endRadius: diameter * 0.62
                )
            )

            if profile.isBlackHole {
                drawBlackHole(in: &orb, sphere: sphere, theme: theme, time: time)
            } else {
                let pull = CGPoint(
                    x: (cursor.x - 0.5) * interaction * 0.06,
                    y: (cursor.y - 0.5) * interaction * 0.06
                )
                orb.drawLayer { fields in
                    fields.addFilter(.blur(radius: diameter * profile.blur))
                    for field in profile.fields {
                        let angle = time * 2 * .pi / field.period + field.phase
                        let swell = 1 + energy * 0.6
                        let x = field.x + field.driftX * swell * CGFloat(sin(angle)) + pull.x
                        let y = field.y + field.driftY * swell * CGFloat(cos(angle * 0.83)) + pull.y
                        let rect = CGRect(
                            x: sphere.minX + (x - field.radiusX) * diameter,
                            y: sphere.minY + (y - field.radiusY) * diameter,
                            width: field.radiusX * 2 * diameter,
                            height: field.radiusY * 2 * diameter
                        )
                        fields.fill(
                            Path(ellipseIn: rect),
                            with: .color(color(field.tone, theme).opacity(field.opacity))
                        )
                    }
                }
            }

            // Depth: the sphere darkens toward its lower edge.
            orb.fill(
                spherePath,
                with: .radialGradient(
                    Gradient(stops: [
                        .init(color: .black.opacity(0), location: 0.55),
                        .init(color: .black.opacity(0.55), location: 1)
                    ]),
                    center: point(0.42, 0.36, in: sphere),
                    startRadius: 0,
                    endRadius: diameter * 0.7
                )
            )

            // Rim light, brighter on the lower right where light passes through.
            orb.drawLayer { rim in
                rim.addFilter(.blur(radius: max(0.5, diameter * 0.008)))
                rim.stroke(
                    Path(ellipseIn: sphere.insetBy(dx: diameter * 0.012, dy: diameter * 0.012)),
                    with: .linearGradient(
                        Gradient(colors: [
                            theme.highlight.color.opacity(0.12),
                            theme.highlight.color.opacity(0),
                            theme.highlight.color.opacity(0.55)
                        ]),
                        startPoint: point(0.2, 0, in: sphere),
                        endPoint: point(0.8, 1, in: sphere)
                    ),
                    lineWidth: max(0.8, diameter * 0.018)
                )
            }

            // Soft specular highlight, top left.
            let specRect = CGRect(
                x: -diameter * 0.165,
                y: -diameter * 0.09,
                width: diameter * 0.33,
                height: diameter * 0.18
            )
            let anchor = point(0.345, 0.26, in: sphere)
            let specPath = Path(ellipseIn: specRect).applying(
                CGAffineTransform(rotationAngle: -28 * .pi / 180)
                    .concatenating(CGAffineTransform(translationX: anchor.x, y: anchor.y))
            )
            orb.drawLayer { spec in
                spec.addFilter(.blur(radius: max(0.4, diameter * 0.012)))
                spec.fill(
                    specPath,
                    with: .radialGradient(
                        Gradient(colors: [.white.opacity(0.7 * profile.specular), .white.opacity(0)]),
                        center: anchor,
                        startRadius: 0,
                        endRadius: diameter * 0.17
                    )
                )
            }
        }

        context.stroke(
            Path(ellipseIn: sphere.insetBy(dx: 0.4, dy: 0.4)),
            with: .color(.white.opacity(0.07)),
            lineWidth: 0.8
        )
    }

    private static func drawBlackHole(
        in context: inout GraphicsContext,
        sphere: CGRect,
        theme: OrbTheme,
        time: TimeInterval
    ) {
        let diameter = sphere.width
        let center = CGPoint(x: sphere.midX, y: sphere.midY)
        let diskGradient = Gradient(stops: [
            .init(color: theme.accent.color.opacity(0), location: 0),
            .init(color: theme.accent.color, location: 0.3),
            .init(color: theme.highlight.color, location: 0.5),
            .init(color: theme.accent.color, location: 0.7),
            .init(color: theme.accent.color.opacity(0), location: 1)
        ])
        let diskShading = GraphicsContext.Shading.linearGradient(
            diskGradient,
            startPoint: CGPoint(x: sphere.minX, y: center.y),
            endPoint: CGPoint(x: sphere.maxX, y: center.y)
        )
        let outerDisk = Path(ellipseIn: CGRect(
            x: center.x - diameter * 0.512,
            y: center.y - diameter * 0.065,
            width: diameter * 1.024,
            height: diameter * 0.13
        ))
        let innerDisk = Path(ellipseIn: CGRect(
            x: center.x - diameter * 0.5,
            y: center.y - diameter * 0.054,
            width: diameter,
            height: diameter * 0.108
        ))

        func drawDisk(_ layer: inout GraphicsContext) {
            layer.drawLayer { haze in
                haze.addFilter(.blur(radius: diameter * 0.04))
                haze.opacity = 0.55
                haze.stroke(outerDisk, with: diskShading, lineWidth: diameter * 0.042)
            }
            layer.drawLayer { line in
                line.addFilter(.blur(radius: max(0.4, diameter * 0.007)))
                line.stroke(innerDisk, with: diskShading, lineWidth: max(0.8, diameter * 0.015))
            }
        }

        // Faint violet light around the hole.
        context.drawLayer { haze in
            haze.addFilter(.blur(radius: diameter * 0.04))
            haze.fill(
                Path(ellipseIn: CGRect(x: center.x - diameter * 0.42, y: center.y - diameter * 0.42, width: diameter * 0.84, height: diameter * 0.84)),
                with: .color(theme.secondary.color.opacity(0.22))
            )
        }

        // Far side of the accretion disk, behind the shadow.
        drawDisk(&context)

        // Glow of the photon sphere, pulsing slowly.
        let pulse = 0.52 + 0.13 * sin(time * 2 * .pi / 5)
        let ringRadius = diameter * 0.31
        context.drawLayer { ring in
            ring.addFilter(.blur(radius: diameter * 0.04))
            ring.opacity = pulse
            ring.stroke(
                Path(ellipseIn: CGRect(x: center.x - ringRadius, y: center.y - ringRadius, width: ringRadius * 2, height: ringRadius * 2)),
                with: .color(theme.accent.color),
                lineWidth: diameter * 0.054
            )
        }

        // Lensed image of the disk arcing over the top.
        var arc = Path()
        arc.addArc(center: center, radius: ringRadius, startAngle: .degrees(180), endAngle: .degrees(360), clockwise: false)
        context.drawLayer { lensed in
            lensed.addFilter(.blur(radius: max(0.4, diameter * 0.007)))
            lensed.stroke(arc, with: .color(theme.highlight.color.opacity(0.9)), lineWidth: max(0.8, diameter * 0.011))
        }

        // The shadow and its thin photon ring.
        let shadowRadius = diameter * 0.274
        let shadowRect = CGRect(x: center.x - shadowRadius, y: center.y - shadowRadius, width: shadowRadius * 2, height: shadowRadius * 2)
        context.fill(Path(ellipseIn: shadowRect), with: .color(.black))
        context.stroke(
            Path(ellipseIn: shadowRect.insetBy(dx: -0.4, dy: -0.4)),
            with: .color(theme.highlight.color.opacity(0.75)),
            lineWidth: max(0.5, diameter * 0.004)
        )

        // Near side of the disk, in front of the shadow.
        context.drawLayer { front in
            front.clip(to: Path(CGRect(x: sphere.minX, y: center.y, width: diameter, height: diameter / 2)))
            drawDisk(&front)
        }

        // A hot spot orbiting the disk every nine seconds.
        let angle = time * 2 * .pi / 9
        let depth = sin(angle)
        if depth > -0.15 {
            let spot = CGPoint(
                x: center.x + CGFloat(cos(angle)) * diameter * 0.42,
                y: center.y + CGFloat(depth) * diameter * 0.054
            )
            context.drawLayer { hot in
                hot.addFilter(.blur(radius: max(0.4, diameter * 0.008)))
                hot.opacity = min(1, 0.25 + max(0, depth) * 0.8)
                hot.fill(
                    Path(ellipseIn: CGRect(x: spot.x - diameter * 0.03, y: spot.y - diameter * 0.01, width: diameter * 0.06, height: diameter * 0.02)),
                    with: .color(.white)
                )
            }
        }
    }

    private static func color(_ tone: Tone, _ theme: OrbTheme) -> Color {
        switch tone {
        case .primary:
            return theme.primary.color
        case .secondary:
            return theme.secondary.color
        case .accent:
            return theme.accent.color
        case .highlight:
            return theme.highlight.color
        }
    }

    private static func point(_ x: CGFloat, _ y: CGFloat, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
    }
}

/// A self-animating glass orb for places that only need to show a theme
/// (cards, pickers, the sidebar). It respects Reduce Motion.
struct GlassOrbView: View {
    var theme: OrbTheme
    var diameter: CGFloat
    var isAnimating = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1 / 30,
                paused: !isAnimating || reduceMotion
            )
        ) { timeline in
            Canvas(
                opaque: false,
                rendersAsynchronously: true,
                renderer: GlassOrbRenderer.makeRenderer(
                    theme: theme,
                    time: isAnimating && !reduceMotion
                        ? timeline.date.timeIntervalSinceReferenceDate
                        : 4.2
                )
            )
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}
