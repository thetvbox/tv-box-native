import Foundation

/// Grid, drift, and timing of the drifting mesh backgrounds.
nonisolated enum MeshMotion {
    static let columns = 3
    static let rows = 3
    static let drift: Float = 0.08
    static let speed = 0.25
    /// How far a flowing mesh's points move, how much of a drift each step skips ahead, and how long it takes to settle.
    static let flow: Float = 0.2
    static let flowStep = 7.0
    static let flowSeconds = 2.4
    static let phaseStep = 1.3
    static let framesPerSecond = 30.0
    static let frameInterval: TimeInterval = 1 / framesPerSecond

    /// Every grid point spread evenly from the top-left corner to the bottom-right, row by row.
    static let restingPoints: [SIMD2<Float>] = (0..<rows).flatMap { row in
        (0..<columns).map { column in
            SIMD2(Float(column) / Float(columns - 1), Float(row) / Float(rows - 1))
        }
    }

    /// The points that drift: every one but the four corners.
    static let movingPoints: [Int] = restingPoints.indices.filter { index in
        let point = restingPoints[index]
        return !((point.x == 0 || point.x == 1) && (point.y == 0 || point.y == 1))
    }

    /// Color set names in the design system's asset catalog.
    enum Asset {
        static let base = "MeshBase"
        static let blue = "GlowBlue"
        static let violet = "GlowViolet"
        static let teal = "GlowTeal"
        static let nightIndigo = "NightIndigo"
        static let nightViolet = "NightViolet"
        static let nightMagenta = "NightMagenta"
        static let nightBlue = "NightBlue"
        static let nightTeal = "NightTeal"
    }
}

/// How far down the welcome screens' glow reaches.
nonisolated enum WelcomeGlow {
    static let height = 0.6
    /// At accessibility text sizes the hero's text grows into the top of the screen, so the glow stays above it.
    static let compactHeight = 0.3
}
