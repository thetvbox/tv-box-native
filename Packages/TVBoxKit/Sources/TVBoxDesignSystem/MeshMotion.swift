import Foundation

/// Grid, drift, and timing of the welcome screens' moving background.
nonisolated enum WelcomeMotion {
    static let columns = 3
    static let rows = 3
    static let drift: Float = 0.08
    static let glowHeight = 0.6
    /// At accessibility text sizes the hero's text grows into the top of the screen, so the glow stays above it.
    static let compactGlowHeight = 0.3
    static let speed = 0.25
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
        static let base = "WelcomeBase"
        static let blue = "WelcomeGlowBlue"
        static let violet = "WelcomeGlowViolet"
        static let teal = "WelcomeGlowTeal"
    }
}
