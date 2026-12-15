import SwiftUI

// MARK: - Bungie Marathon Tactical Design System

public enum RadarTheme {
    public static let volt = Color(hex: "#CCFF00")
    public static let obsidian = Color(hex: "#060709")
    public static let carbon = Color(hex: "#0D1016")
    public static let panel = Color(hex: "#121620")
    public static let crimson = Color(hex: "#FF2A4B")
    public static let signal = Color(hex: "#00E5FF")
    public static let synth = Color(hex: "#C026FF")
    public static let ceramic = Color(hex: "#F2F3EE")
    public static let imdbYellow = Color(hex: "#F5C518")
    public static let borderDark = Color.white.opacity(0.10)
    public static let borderVolt = Color(hex: "#CCFF00").opacity(0.35)
}

public extension Color {
    init(hex: String) {
        let sanitized = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: sanitized).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch sanitized.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Chamfered Marathon Geometry

public struct ChamferedShape: Shape, Sendable {
    public var cut: CGFloat

    public init(cut: CGFloat = 10) {
        self.cut = cut
    }

    public func path(in rect: CGRect) -> Path {
        let c = min(cut, min(rect.width, rect.height) * 0.35)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - c, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + c))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + c, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - c))
        path.closeSubpath()
        return path
    }
}

// MARK: - Hazard Accent Stripe

public struct HazardStripeView: View {
    public var height: CGFloat

    public init(height: CGFloat = 4) {
        self.height = height
    }

    public var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(RadarTheme.obsidian))
            let stripeWidth: CGFloat = 8
            let step = stripeWidth * 2
            var x: CGFloat = -size.height - step
            while x < size.width + size.height {
                var stripe = Path()
                stripe.move(to: CGPoint(x: x, y: size.height))
                stripe.addLine(to: CGPoint(x: x + stripeWidth, y: size.height))
                stripe.addLine(to: CGPoint(x: x + stripeWidth + size.height, y: 0))
                stripe.addLine(to: CGPoint(x: x + size.height, y: 0))
                stripe.closeSubpath()
                context.fill(stripe, with: .color(RadarTheme.volt))
                x += step
            }
        }
        .frame(height: height)
    }
}

// MARK: - Tactical Micro-Grid Background

public struct TacticalGridBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    public init() {}

    public var body: some View {
        ZStack {
            (colorScheme == .dark ? RadarTheme.obsidian : RadarTheme.ceramic)
                .ignoresSafeArea()

            Canvas { context, size in
                let spacing: CGFloat = 38
                var grid = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    grid.move(to: CGPoint(x: x, y: 0))
                    grid.addLine(to: CGPoint(x: x, y: size.height))
                    x += spacing
                }
                var y: CGFloat = 0
                while y <= size.height {
                    grid.move(to: CGPoint(x: 0, y: y))
                    grid.addLine(to: CGPoint(x: size.width, y: y))
                    y += spacing
                }
                let lineColor = colorScheme == .dark
                    ? RadarTheme.volt.opacity(0.035)
                    : Color.black.opacity(0.045)
                context.stroke(grid, with: .color(lineColor), lineWidth: 1)
            }
            .ignoresSafeArea()

            if colorScheme == .dark {
                RadialGradient(
                    colors: [RadarTheme.volt.opacity(0.08), .clear],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 340
                )
                .ignoresSafeArea()
            }
        }
    }
}
