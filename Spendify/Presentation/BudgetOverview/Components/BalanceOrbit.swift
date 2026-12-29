import SwiftUI

/// The animation clock belongs to this drawing only. Scrolling it away stops frame updates.
struct BalanceOrbit: View {
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = true
    @State private var start = Date()
    @State private var elapsed: TimeInterval = 0
    @State private var pulse = -10.0
    let active: Bool
    private let marks: [(bank: TransactionBank, side: Double)]
    let focus: TransactionBank?
    let pulseID: Int
    @State private var boost = 0.0

    init(active: Bool, banks: [BankBalanceViewData], focus: TransactionBank?, hidden: Bool, pulseID: Int) {
        self.active = active
        self.focus = focus
        self.pulseID = pulseID
        // Compute sizes on data changes, outside the frame loop.
        let maximum = banks.map(\.balance).max() ?? 1
        marks = banks.map { item in
            let fraction = hidden || maximum <= 0 ? 0.25 : NSDecimalNumber(decimal: item.balance / maximum).doubleValue
            return (item.bank, 0.27 + 0.14 * sqrt(max(0, fraction)))
        }
    }

    private var running: Bool { active && visible && scene == .active && !reduceMotion }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !running)) { tick in
            let t = elapsed + (running ? max(0, tick.date.timeIntervalSince(start)) : 0)
            Canvas(rendersAsynchronously: true) { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let radius = min(size.height * 0.44, size.width * 0.307)
                context.translateBy(x: center.x, y: center.y)
                context.scaleBy(x: radius, y: radius)
                Self.drawStream(&context, time: t)
                drawOrbit(&context, time: t)
            }
        }
        .onScrollVisibilityChange(threshold: 0.02) { visible = $0 }
        .onChange(of: running) { _, nowRunning in
            if nowRunning { start = Date() }
            else { elapsed += Date().timeIntervalSince(start) }
        }
        .onChange(of: pulseID) { _, _ in
            guard running else { return }
            let now = elapsed + Date().timeIntervalSince(start)
            boost += 0.85 * (1 - exp(-4 * (now - pulse)))
            pulse = now
        }
        .accessibilityHidden(true)
    }

    private struct Sample {
        let x, y, z, distance, fade, ribbonPhase: Double
    }

    // Precompute the projected surface normals once, independent of screen size.
    private static let samples: [Sample] = (-14...14).flatMap { row in
        (-14...14).compactMap { col -> Sample? in
            let x = Double(col) / 14.25, y = Double(row) / 14.25
            let d = x*x + y*y
            guard d < 1 else { return nil }
            // Leave the equator clear for the amount, even during a ripple.
            let vertical = (abs(y + 0.065) - 0.27) * 5.5
            let edge = (abs(x) - 0.77) * 4.5
            let fade = min(1, max(vertical, edge))
            guard fade > 0 else { return nil }
            let z = sqrt(1-d)
            return Sample(x: x, y: y, z: z, distance: sqrt(d), fade: fade, ribbonPhase: y*6 + x*3 + 2.6*z)
        }
    }

    private static func drawSphere(_ context: inout GraphicsContext, time: Double, pulse: Double) {
        var dots = Path()
        let angle = time * 0.74
        let lightX = -0.59 + 0.19 * sin(angle)
        let lightY = -0.55 + 0.13 * cos(angle)
        for p in samples {
            let light = p.x * lightX + p.y * lightY + p.z * 0.48
            let ribbon = sin(p.ribbonPhase - angle*2)
            let rim = p.distance > 0.93 ? 0.32 : 0.0
            let wave = pulse < 1 ? max(0, 1 - abs(p.distance - pulse * 1.5) * 5) : 0
            let intensity = min(1, max(rim, light + ribbon * 0.14) + wave * 0.86)
            guard intensity > 0.04 else { continue }
            let r = (0.0025 + intensity * 0.026) * p.fade
            dots.addEllipse(in: CGRect(x: p.x-r, y: p.y-r, width: r*2, height: r*2))
        }
        context.fill(dots, with: .color(.paper))
    }

    private static let orbit = Path(ellipseIn: CGRect(x: -1.38, y: -0.67, width: 2.76, height: 1.34))
    private static let surface = Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2))

    private func drawOrbit(_ context: inout GraphicsContext, time: Double) {
        context.stroke(Self.orbit, with: .color(.white.opacity(0.25)),
                       style: StrokeStyle(lineWidth: 0.007, dash: [0.021, 0.034], dashPhase: time * 0.03))
        let kick = boost - 0.85 * exp(-4 * max(0, time - pulse))
        let angle = time * 0.42 + kick + 0.54
        // The upper arc is behind the planet. Only the overlapping pixels receive
        // the surface tint, so a satellite crosses the limb continuously.
        drawMarks(&context, angle: angle, behind: true)
        context.fill(Self.surface, with: .color(.ink.opacity(0.46)))
        Self.drawSphere(&context, time: time, pulse: time - pulse)
        drawMarks(&context, angle: angle, behind: false)
    }

    private func drawMarks(_ context: inout GraphicsContext, angle: Double, behind: Bool) {
        for (index, item) in marks.enumerated() {
            let phase = angle + Double(index) * 2 * .pi / Double(marks.count)
            let depth = sin(phase)
            guard (depth < 0) == behind else { continue }
            let center = CGPoint(x: cos(phase) * 1.38, y: depth * 0.67)
            let side = item.side
            let rect = CGRect(x: center.x-side/2, y: center.y-side/2, width: side, height: side)
            if item.bank == focus {
                context.stroke(Path(ellipseIn: rect.insetBy(dx: -0.022, dy: -0.022)),
                               with: .color(.white), lineWidth: 0.012)
            }
            BankMark.draw(item.bank, rect, &context)
        }
    }

    // Cache the ASCII columns as pixel paths. No text layout or offscreen
    // composition is needed while the tape scrolls.
    private static let characters: [Character: [Int]] = [
        "0": [14,17,19,21,25,17,14], "1": [4,12,4,4,4,4,14],
        "#": [10,10,31,10,31,10,10], "@": [14,17,23,21,23,16,14],
        ".": [0,0,0,0,0,6,6], ":": [0,6,6,0,6,6,0],
        "+": [0,4,4,31,4,4,0], "-": [0,0,0,31,0,0,0],
        "/": [1,1,2,4,8,16,16]
    ]
    private static let streams: [Path] = (0..<16).map { column in
        let symbols = Array("  .0 :+ # 1 .@  /- :00  ")
        var tape = Path()
        for row in 0..<48 {
            let i = row % 24
            let index = (i * 17 + column * 31 + i * column / 3) % symbols.count
            guard let pixels = characters[symbols[index]] else { continue }
            for (y, mask) in pixels.enumerated() {
                for x in 0..<5 where mask & (16 >> x) != 0 {
                    tape.addRect(CGRect(x: x, y: row * 12 + y, width: 1, height: 1))
                }
            }
        }
        return tape
    }

    private static func drawStream(_ context: inout GraphicsContext, time: Double) {
        for column in streams.indices {
            let speed = 0.4 + Double((column*7) % 5) * 0.15
            let position = (time * speed + Double(column * 13)).truncatingRemainder(dividingBy: 24)
            let side = column < 8 ? -1.0 : 1.0
            var tape = context
            tape.scaleBy(x: 0.01, y: 0.01)
            tape.translateBy(x: side * (113 + Double(column % 8)*8) - 2.5, y: (position - 36) * 12)
            tape.fill(streams[column], with: .color(.white.opacity(0.085 + Double(column % 3) * 0.035)))
        }
    }
}

// ASCII density maps adapted from snapp-store/iranian-banks-react-icons (BankIcons-MIT.txt).
// Build the three tones once so an orbit frame only transforms cached paths.
struct BankMark: View {
    let bank: TransactionBank
    private static let glyphs: [TransactionBank: [String]] = [
        .saman: [
            ".......................",
            "..........--...........",
            ".........----...---....",
            ".....--.-----.----.....",
            ".....-------+-----.....",
            "....---++--++-----.....",
            "....---++++++-----.....",
            "..--+++++#+++-+++---...",
            "..--++#+##+++++++------",
            "..--++######++++------.",
            ".-++###+#+##+++------..",
            ".-++##...++###++----...",
            "--+##-....###+++++-....",
            ".+++#.....-#++++++-....",
            ".-+##-....####+-----...",
            ".--+##-..##++++-----...",
            ".-++###+###++++-----...",
            "..--++#+#+++++++-......",
            "..--++++#+++----.......",
            "....--++-+++----.......",
            ".....--+-------........",
            ".....-..---............",
            ".......................",
        ],
        .mellat: [
            "..........+#+..........",
            "........-#####-........",
            "......-#########.......",
            ".....+###########+.....",
            "....-######.-#####-....",
            "....-######.+.+###-....",
            "....-######.##-.+#-....",
            "....-######.####---....",
            "....+######.+####+.....",
            "...-+####.....#####+...",
            ".-#++###.......######-.",
            "+##+-##+.......+######+",
            "###+-##-.......-#######",
            "###+-##-.......-#######",
            "###+-##-.......-#######",
            "###+-#.--......-.######",
            "###+..###+...+###.-####",
            "####+############-.####",
            "###############+.+#####",
            "-############+.+######-",
            "..+#########.-######+..",
            "....######-..######....",
            ".....-##+.....+##-.....",
        ],
        .resalat: [
            ".............+.........",
            "............##.........",
            "............###........",
            "............####.......",
            "............-####......",
            ".............+####.....",
            "..............-####....",
            ".....-+........-###+...",
            "....-###........-###...",
            "....+###....####-+##...",
            "..-####+...########-...",
            "..###+....####-........",
            "..###+...####-.-##+....",
            "...++...####-.+#####...",
            "-......####-.+####.....",
            "-.....####-.+####..+##.",
            "+...-####-.+####..#####",
            "+++#####-.+####..####-.",
            ".######-.+####..####-..",
            "..+##+..+####..####-...",
            "...#+.-#####--####-....",
            "....######+.#####-.....",
            ".....+##+-...+#+.......",
        ],
        .blu: [
            ".......................",
            ".......................",
            ".......................",
            ".......................",
            ".....+.................",
            ".-..-#-.....-..........",
            "##-........##..........",
            "##-........##..........",
            "##-........##..........",
            "##+####....##..##....##",
            "########...##..##-..-##",
            "###-.-##+..##..##-..-##",
            "##-...-##..##..##-..-##",
            "##.....##..##..##-..-##",
            "##-...-##..##..##-..+##",
            "+##...###..##..##+..###",
            ".#######...##..-######-",
            "..#####-...##...+####-.",
            "....-......-......--...",
            ".......................",
            ".......................",
            ".......................",
            ".......................",
        ],
    ]
    private static let paths = glyphs.mapValues { rows in
        ["-", "+", "#"].map { symbol in
            var path = Path()
            for (y, row) in rows.enumerated() {
                for (x, cell) in row.enumerated() where String(cell) == symbol {
                    path.addRect(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
            return path
        }
    }

    static func draw(_ bank: TransactionBank, _ rect: CGRect, _ context: inout GraphicsContext) {
        let unit = rect.width / 29
        let disc = Path(ellipseIn: rect)
        context.stroke(disc, with: .color(.ink), lineWidth: unit * 2)
        context.fill(disc, with: .color(bank == .mellat ? .paper : bank.color))
        guard let glyph = paths[bank] else { return }
        var logo = context
        logo.translateBy(x: rect.minX + unit*3, y: rect.minY + unit*3)
        logo.scaleBy(x: unit, y: unit)
        for (layer, opacity) in zip(glyph, [0.36, 0.68, 1.0]) {
            logo.fill(layer, with: .color(.ink.opacity(opacity)))
        }
    }

    var body: some View {
        Canvas { context, size in
            Self.draw(bank, CGRect(origin: .zero, size: size).insetBy(dx: 1.5, dy: 1.5), &context)
        }.accessibilityHidden(true)
    }
}
