import AppKit
import SwiftUI

struct OrbRGBA: Equatable, Sendable {
    var red: CGFloat
    var green: CGFloat
    var blue: CGFloat

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    func nsColor(alpha: CGFloat = 1) -> NSColor {
        NSColor(
            calibratedRed: red,
            green: green,
            blue: blue,
            alpha: alpha
        )
    }
}

enum OrbMaterial: String, CaseIterable, Equatable, Hashable, Sendable {
    case water
    case wind
    case earth
    case aurora
    case lava
    case galaxy
    case ice
    case plasma
    case prism
    case eclipse

    var name: String {
        rawValue.capitalized
    }

    var symbol: String {
        switch self {
        case .water:
            return "drop.fill"
        case .wind:
            return "wind"
        case .earth:
            return "mountain.2.fill"
        case .aurora:
            return "wave.3.right"
        case .lava:
            return "flame.fill"
        case .galaxy:
            return "sparkles"
        case .ice:
            return "snowflake"
        case .plasma:
            return "bolt.fill"
        case .prism:
            return "triangle.fill"
        case .eclipse:
            return "circle.lefthalf.filled"
        }
    }

    var tagline: String {
        switch self {
        case .water:
            return "Violet light drifting slowly in clear glass"
        case .wind:
            return "Blue streams sliding sideways"
        case .earth:
            return "Warm pink and peach light"
        case .aurora:
            return "Tall, swaying veils of light"
        case .lava:
            return "A warm sun with a pulsing core"
        case .galaxy:
            return "Deep indigo nebula light"
        case .ice:
            return "Pale, cold light under bright glass"
        case .plasma:
            return "Magenta and electric blue in motion"
        case .prism:
            return "Cyan, pink and gold blending"
        case .eclipse:
            return "A black hole and its accretion disk"
        }
    }
}

struct OrbTheme: Identifiable, Equatable, Sendable {
    var id: String
    var name: String
    var unlockWords: Int
    var material: OrbMaterial
    var baseDark: OrbRGBA
    var primary: OrbRGBA
    var secondary: OrbRGBA
    var accent: OrbRGBA
    var highlight: OrbRGBA
    var rim: OrbRGBA
    var motionSpeed: Double
    var breathingAmplitude: CGFloat
    var fieldScale: CGFloat
    var sparkleCount: Int
}

struct OrbProgression: Equatable, Sendable {
    var theme: OrbTheme
    var nextTheme: OrbTheme?
    var totalWords: Int
    var progressToNext: CGFloat
    var isAdministratorOverride: Bool

    var remainingWords: Int {
        max(0, (nextTheme?.unlockWords ?? totalWords) - totalWords)
    }

    var progressLabel: String {
        if isAdministratorOverride {
            return "Administrator override · \(theme.material.name)"
        }
        guard let nextTheme else {
            return "Master orb unlocked"
        }
        return "\(OrbEvolution.compact(remainingWords)) words to \(nextTheme.name)"
    }
}

enum OrbEvolution {
    static let brandTheme = OrbTheme(
        id: "violet-tide",
        name: "Violet Tide",
        unlockWords: 0,
        material: .water,
        baseDark: OrbRGBA(red: 0.043, green: 0.012, blue: 0.133),
        primary: OrbRGBA(red: 0.357, green: 0.122, blue: 0.878),
        secondary: OrbRGBA(red: 0.651, green: 0.294, blue: 1.000),
        accent: OrbRGBA(red: 0.941, green: 0.302, blue: 0.769),
        highlight: OrbRGBA(red: 0.851, green: 0.776, blue: 1.000),
        rim: OrbRGBA(red: 0.651, green: 0.294, blue: 1.000),
        motionSpeed: 1,
        breathingAmplitude: 0.013,
        fieldScale: 1,
        sparkleCount: 4
    )

    static let themes: [OrbTheme] = [
        brandTheme,
        OrbTheme(
            id: "cobalt-current",
            name: "Cobalt Current",
            unlockWords: 1_000,
            material: .wind,
            baseDark: OrbRGBA(red: 0.008, green: 0.039, blue: 0.149),
            primary: OrbRGBA(red: 0.078, green: 0.275, blue: 0.878),
            secondary: OrbRGBA(red: 0.184, green: 0.608, blue: 1.000),
            accent: OrbRGBA(red: 0.325, green: 0.878, blue: 1.000),
            highlight: OrbRGBA(red: 0.788, green: 0.925, blue: 1.000),
            rim: OrbRGBA(red: 0.184, green: 0.608, blue: 1.000),
            motionSpeed: 1.14,
            breathingAmplitude: 0.01,
            fieldScale: 0.92,
            sparkleCount: 3
        ),
        OrbTheme(
            id: "rose-bloom",
            name: "Rose Bloom",
            unlockWords: 5_000,
            material: .earth,
            baseDark: OrbRGBA(red: 0.165, green: 0.027, blue: 0.086),
            primary: OrbRGBA(red: 0.784, green: 0.188, blue: 0.431),
            secondary: OrbRGBA(red: 1.000, green: 0.435, blue: 0.682),
            accent: OrbRGBA(red: 1.000, green: 0.671, blue: 0.541),
            highlight: OrbRGBA(red: 1.000, green: 0.878, blue: 0.925),
            rim: OrbRGBA(red: 1.000, green: 0.435, blue: 0.682),
            motionSpeed: 0.88,
            breathingAmplitude: 0.018,
            fieldScale: 1.14,
            sparkleCount: 6
        ),
        OrbTheme(
            id: "aurora-veil",
            name: "Aurora Veil",
            unlockWords: 20_000,
            material: .aurora,
            baseDark: OrbRGBA(red: 0.008, green: 0.078, blue: 0.090),
            primary: OrbRGBA(red: 0.039, green: 0.435, blue: 0.471),
            secondary: OrbRGBA(red: 0.133, green: 0.847, blue: 0.659),
            accent: OrbRGBA(red: 0.478, green: 0.361, blue: 1.000),
            highlight: OrbRGBA(red: 0.722, green: 1.000, blue: 0.902),
            rim: OrbRGBA(red: 0.133, green: 0.847, blue: 0.659),
            motionSpeed: 1.06,
            breathingAmplitude: 0.014,
            fieldScale: 1.08,
            sparkleCount: 8
        ),
        OrbTheme(
            id: "solar-nova",
            name: "Solar Nova",
            unlockWords: 50_000,
            material: .lava,
            baseDark: OrbRGBA(red: 0.169, green: 0.035, blue: 0.012),
            primary: OrbRGBA(red: 0.878, green: 0.318, blue: 0.110),
            secondary: OrbRGBA(red: 1.000, green: 0.604, blue: 0.235),
            accent: OrbRGBA(red: 1.000, green: 0.788, blue: 0.302),
            highlight: OrbRGBA(red: 1.000, green: 0.941, blue: 0.769),
            rim: OrbRGBA(red: 1.000, green: 0.604, blue: 0.235),
            motionSpeed: 1.18,
            breathingAmplitude: 0.011,
            fieldScale: 0.86,
            sparkleCount: 10
        ),
        OrbTheme(
            id: "cosmic-ink",
            name: "Cosmic Ink",
            unlockWords: 100_000,
            material: .galaxy,
            baseDark: OrbRGBA(red: 0.012, green: 0.016, blue: 0.059),
            primary: OrbRGBA(red: 0.110, green: 0.137, blue: 0.400),
            secondary: OrbRGBA(red: 0.306, green: 0.345, blue: 0.784),
            accent: OrbRGBA(red: 0.631, green: 0.439, blue: 0.949),
            highlight: OrbRGBA(red: 0.867, green: 0.890, blue: 1.000),
            rim: OrbRGBA(red: 0.306, green: 0.345, blue: 0.784),
            motionSpeed: 0.82,
            breathingAmplitude: 0.008,
            fieldScale: 1.2,
            sparkleCount: 12
        ),
        OrbTheme(
            id: "glacier-heart",
            name: "Glacier Heart",
            unlockWords: 180_000,
            material: .ice,
            baseDark: OrbRGBA(red: 0.016, green: 0.078, blue: 0.165),
            primary: OrbRGBA(red: 0.173, green: 0.525, blue: 0.769),
            secondary: OrbRGBA(red: 0.498, green: 0.878, blue: 0.969),
            accent: OrbRGBA(red: 0.663, green: 0.722, blue: 1.000),
            highlight: OrbRGBA(red: 0.949, green: 0.992, blue: 1.000),
            rim: OrbRGBA(red: 0.498, green: 0.878, blue: 0.969),
            motionSpeed: 0.76,
            breathingAmplitude: 0.007,
            fieldScale: 1.26,
            sparkleCount: 5
        ),
        OrbTheme(
            id: "plasma-orchid",
            name: "Plasma Orchid",
            unlockWords: 300_000,
            material: .plasma,
            baseDark: OrbRGBA(red: 0.075, green: 0.008, blue: 0.122),
            primary: OrbRGBA(red: 0.541, green: 0.078, blue: 0.941),
            secondary: OrbRGBA(red: 0.149, green: 0.698, blue: 1.000),
            accent: OrbRGBA(red: 1.000, green: 0.184, blue: 0.651),
            highlight: OrbRGBA(red: 0.953, green: 0.859, blue: 1.000),
            rim: OrbRGBA(red: 0.149, green: 0.698, blue: 1.000),
            motionSpeed: 1.31,
            breathingAmplitude: 0.016,
            fieldScale: 0.88,
            sparkleCount: 7
        ),
        OrbTheme(
            id: "prismatic-dream",
            name: "Prismatic Dream",
            unlockWords: 500_000,
            material: .prism,
            baseDark: OrbRGBA(red: 0.071, green: 0.071, blue: 0.157),
            primary: OrbRGBA(red: 0.298, green: 0.608, blue: 0.910),
            secondary: OrbRGBA(red: 0.941, green: 0.482, blue: 0.851),
            accent: OrbRGBA(red: 1.000, green: 0.788, blue: 0.420),
            highlight: OrbRGBA(red: 1.000, green: 1.000, blue: 1.000),
            rim: OrbRGBA(red: 0.941, green: 0.482, blue: 0.851),
            motionSpeed: 0.97,
            breathingAmplitude: 0.012,
            fieldScale: 1.04,
            sparkleCount: 9
        ),
        OrbTheme(
            id: "event-horizon",
            name: "Event Horizon",
            unlockWords: 1_000_000,
            material: .eclipse,
            baseDark: OrbRGBA(red: 0.012, green: 0.004, blue: 0.024),
            primary: OrbRGBA(red: 0.102, green: 0.043, blue: 0.200),
            secondary: OrbRGBA(red: 0.494, green: 0.184, blue: 0.839),
            accent: OrbRGBA(red: 1.000, green: 0.478, blue: 0.180),
            highlight: OrbRGBA(red: 1.000, green: 0.890, blue: 0.780),
            rim: OrbRGBA(red: 0.494, green: 0.184, blue: 0.839),
            motionSpeed: 0.69,
            breathingAmplitude: 0.006,
            fieldScale: 1.34,
            sparkleCount: 14
        )
    ]

    static func progression(
        forWords words: Int,
        overrideID: String = "automatic"
    ) -> OrbProgression {
        let safeWords = max(0, words)
        if overrideID != "automatic",
           let overrideTheme = themes.first(where: { $0.id == overrideID }) {
            return OrbProgression(
                theme: overrideTheme,
                nextTheme: nil,
                totalWords: safeWords,
                progressToNext: 1,
                isAdministratorOverride: true
            )
        }
        let currentIndex = themes.lastIndex {
            safeWords >= $0.unlockWords
        } ?? 0
        let theme = themes[currentIndex]
        let nextTheme = themes.indices.contains(currentIndex + 1)
            ? themes[currentIndex + 1]
            : nil
        let progress: CGFloat

        if let nextTheme {
            let span = max(1, nextTheme.unlockWords - theme.unlockWords)
            progress = min(
                1,
                max(
                    0,
                    CGFloat(safeWords - theme.unlockWords) / CGFloat(span)
                )
            )
        } else {
            progress = 1
        }

        return OrbProgression(
            theme: theme,
            nextTheme: nextTheme,
            totalWords: safeWords,
            progressToNext: progress,
            isAdministratorOverride: false
        )
    }

    static func compact(_ value: Int) -> String {
        switch value {
        case 1_000_000...:
            return String(format: "%.1fM", Double(value) / 1_000_000)
        case 1_000...:
            let formatted = Double(value) / 1_000
            return formatted.rounded() == formatted
                ? "\(Int(formatted))K"
                : String(format: "%.1fK", formatted)
        default:
            return "\(value)"
        }
    }
}
