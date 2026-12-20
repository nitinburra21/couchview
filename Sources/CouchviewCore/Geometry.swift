// Fractions of the picture → points on the Mac's display.
// Why fractions cross the wire and not pixels: notes/212-why-cgevent-from-swift.md

public struct Rect: Sendable, Equatable {
    public var x, y, width, height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }
    public func contains(_ p: Point) -> Bool {
        p.x >= x && p.x < x + width && p.y >= y && p.y < y + height
    }
}

public struct Point: Sendable, Equatable {
    public var x, y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
}

public enum Geometry {
    /// A fraction (0–1, clamped again here — never trust one layer) to a point inside
    /// `display`. 1.0 maps to the last point, not one past the edge.
    public static func point(fx: Double, fy: Double, in display: Rect) -> Point {
        let x = display.x + clamp(fx, 0, 1) * display.width
        let y = display.y + clamp(fy, 0, 1) * display.height
        return Point(
            x: min(x, display.x + display.width - 1),
            y: min(y, display.y + display.height - 1)
        )
    }

    /// Keep a relative move on a real display. A bounding box around all displays is
    /// not enough — displays of different heights leave dead corners (couchpad's
    /// clamp_to_screens, ported).
    public static func clampToScreens(target: Point, current: Point, screens: [Rect]) -> Point {
        if screens.isEmpty || screens.contains(where: { $0.contains(target) }) { return target }
        let home = screens.first(where: { $0.contains(current) }) ?? screens[0]
        return Point(
            x: min(max(target.x, home.x), home.x + home.width - 1),
            y: min(max(target.y, home.y), home.y + home.height - 1)
        )
    }

    /// Capture size: the display's pixels, scaled down to at most `maxWidth`, rounded
    /// to even numbers (H.264's 4:2:0 chroma needs even dimensions).
    public static func captureSize(pixelWidth: Int, pixelHeight: Int, maxWidth: Int = 2560) -> (width: Int, height: Int) {
        guard pixelWidth > 0, pixelHeight > 0 else { return (2, 2) }
        let scale = min(1.0, Double(maxWidth) / Double(pixelWidth))
        func even(_ v: Double) -> Int { max(2, Int((v / 2).rounded()) * 2) }
        return (even(Double(pixelWidth) * scale), even(Double(pixelHeight) * scale))
    }
}
