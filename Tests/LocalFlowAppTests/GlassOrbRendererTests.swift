import AppKit
import SwiftUI
import XCTest
@testable import LocalFlowApp

/// The orbs used to look square: their glow spread past the canvas, so the
/// canvas edges (and, in the bubble, the window around it) cut it straight.
@MainActor
final class GlassOrbRendererTests: XCTestCase {
    private let canvasSize: CGFloat = 120

    func testGlowFadesOutBeforeTheCanvasEdgesForEveryTheme() throws {
        for theme in OrbEvolution.themes {
            let pixels = try render(theme: theme, energy: 1, showsGlow: true)
            let edgeAlpha = pixels.maximumAlphaOnBorder()
            XCTAssertLessThanOrEqual(
                edgeAlpha,
                2,
                "\(theme.id) glow reaches the canvas edge (alpha \(edgeAlpha))"
            )
        }
    }

    func testGlowStillShowsAroundTheSphere() throws {
        let theme = try XCTUnwrap(OrbEvolution.themes.first)
        let pixels = try render(theme: theme, energy: 0, showsGlow: true)
        // Just outside the sphere, which fills 84% of the canvas.
        let justOutside = Int(canvasSize / 2 + canvasSize * 0.84 / 2 + 2)
        XCTAssertGreaterThan(
            pixels.alpha(x: justOutside, y: Int(canvasSize / 2)),
            10
        )
    }

    func testOrbWithoutGlowDrawsNothingOutsideTheSphere() throws {
        for theme in OrbEvolution.themes {
            let pixels = try render(theme: theme, energy: 1, showsGlow: false)
            let sphereRadius = canvasSize * 0.84 / 2
            let outside = pixels.maximumAlpha { x, y in
                hypot(x - canvasSize / 2, y - canvasSize / 2) > sphereRadius + 1.5
            }
            XCTAssertLessThanOrEqual(
                outside,
                2,
                "\(theme.id) draws outside its sphere (alpha \(outside))"
            )
        }
    }

    func testBubbleOrbNeverOutgrowsItsWindow() {
        let scale = FloatingBarView.orbScale(
            voiceEnergy: 1,
            interaction: 1,
            voicePulse: 0.026,
            presentation: .compact
        )
        let orbDiameter: CGFloat = 46
        XCTAssertLessThan(
            orbDiameter * scale,
            FloatingBarPresentationMode.compact.panelSize.width - 1
        )
        XCTAssertGreaterThan(
            FloatingBarView.orbScale(
                voiceEnergy: 1,
                interaction: 1,
                voicePulse: 0.026,
                presentation: .horizontal
            ),
            scale
        )
    }

    private func render(
        theme: OrbTheme,
        energy: CGFloat,
        showsGlow: Bool
    ) throws -> RenderedPixels {
        let renderer = ImageRenderer(
            content: Canvas(
                renderer: GlassOrbRenderer.makeRenderer(
                    theme: theme,
                    time: 3.1,
                    energy: energy,
                    showsGlow: showsGlow
                )
            )
            .frame(width: canvasSize, height: canvasSize)
        )
        renderer.scale = 1
        let image = try XCTUnwrap(renderer.cgImage)
        return try XCTUnwrap(RenderedPixels(image))
    }
}

private struct RenderedPixels {
    let width: Int
    let height: Int
    let bytes: [UInt8]

    init?(_ image: CGImage) {
        let width = image.width
        let height = image.height
        self.width = width
        self.height = height
        var buffer = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = buffer.withUnsafeMutableBytes { pointer -> Bool in
            guard let context = CGContext(
                data: pointer.baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: width * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                return false
            }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else {
            return nil
        }
        bytes = buffer
    }

    func alpha(x: Int, y: Int) -> UInt8 {
        bytes[(y * width + x) * 4 + 3]
    }

    func maximumAlphaOnBorder() -> UInt8 {
        maximumAlpha { x, y in
            x < 1 || y < 1 || x >= CGFloat(width - 1) || y >= CGFloat(height - 1)
        }
    }

    func maximumAlpha(where include: (CGFloat, CGFloat) -> Bool) -> UInt8 {
        var result: UInt8 = 0
        for y in 0..<height {
            for x in 0..<width where include(CGFloat(x) + 0.5, CGFloat(y) + 0.5) {
                result = max(result, alpha(x: x, y: y))
            }
        }
        return result
    }
}
