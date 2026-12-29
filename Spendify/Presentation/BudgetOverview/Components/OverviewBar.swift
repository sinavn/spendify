import SwiftUI

// Only the bar and the orbit observe continuous scroll changes.
@Observable final class OverviewScroll {
    var position: CGFloat = 0

    func progress(from start: CGFloat, to end: CGFloat) -> CGFloat {
        let t = min(1, max(0, (position - start) / (end - start)))
        return t * t * (3 - 2 * t)
    }
}

struct OrbitMotion: ViewModifier {
    let scroll: OverviewScroll
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let fade = scroll.progress(from: 0.26, to: 0.94)
        let stretch = max(0, -scroll.position)
        content
            .scaleEffect(reduceMotion ? 1 : 1 - fade * 0.08 + stretch * 0.16)
            .offset(y: reduceMotion ? 0 : -stretch * 42)
            .opacity(1 - fade)
            .accessibilityHidden(fade > 0.5)
    }
}

struct AmountMotion: ViewModifier {
    let scroll: OverviewScroll

    func body(content: Content) -> some View {
        let transfer = scroll.progress(from: 0.28, to: 0.48)
        content
            .opacity(1 - transfer)
            .accessibilityHidden(transfer > 0.5)
    }
}

struct OverviewBar<Filter: View>: View {
    let scroll: OverviewScroll
    @AppStorage(DemoData.storageKey) private var demo = false
    let period: String
    let bank: String?
    let amount: String
    @Binding var hidden: Bool
    let cycle: () -> Void
    @ViewBuilder var filter: () -> Filter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let progress = scroll.progress(from: 0.06, to: 0.61)
        let edge = scroll.progress(from: 0.88, to: 1.25)
        let movement = reduceMotion ? 0 : progress
        HStack(spacing: 8) {
            filter()
                .frame(width: 46, height: 48)
                .offset(x: -movement * 4)
            title(progress)
            Button { hidden.toggle() } label: {
                Image(systemName: hidden ? "eye.slash" : "eye")
                    .contentTransition(.symbolEffect(.replace))
                    .consoleKey()
                    .frame(width: 46, height: 48)
                    .contentShape(Rectangle())
            }
            .offset(x: movement * 4)
            .accessibilityLabel(hidden ? "Reveal overview amounts" : "Hide overview amounts")
        }
        .buttonStyle(KeyPress())
        .foregroundStyle(Color.paper)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, 16)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity, minHeight: 56)
        .offset(y: -movement * 2)
        .background {
            Color.ink
                .ignoresSafeArea(.container, edges: [.top, .horizontal])
                .shadow(color: .black.opacity(0.16 * edge), radius: 9, y: 4)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .bottom) {
            Rectangle().fill(.white.opacity(0.12 * edge)).frame(height: 0.5)
        }
        .overlay(alignment: .bottom) {
            LinearGradient(colors: [.ink, .ink.opacity(0)], startPoint: .top, endPoint: .bottom)
                .frame(height: 20)
                .offset(y: 20)
                .opacity(scroll.progress(from: 0, to: 0.13) * (1 - edge))
                .allowsHitTesting(false)
        }
    }

    private func title(_ progress: CGFloat) -> some View {
        // Stagger the text inside one continuous capsule. All values follow
        // the scroll offset, including a reversal during deceleration.
        let outgoing = 1 - scroll.progress(from: 0.09, to: 0.32)
        let incoming = scroll.progress(from: 0.32, to: 0.51)
        let motion = reduceMotion ? 0 : progress
        return Button(action: cycle) {
            HStack(spacing: 8) {
                Image(systemName: "sparkle")
                    .font(.body.bold())
                    .foregroundStyle(Color.ink)
                    .rotationEffect(.degrees(90 * motion))
                    .frame(width: 30, height: 30)
                    .background(Color.paper.overlay(Color.lime.opacity(progress)).clipShape(Circle()))
                ZStack {
                    identity
                        .offset(y: reduceMotion ? 0 : -6 * (1 - outgoing))
                        .opacity(outgoing)
                    VStack(spacing: 0) {
                        ConsoleLabel(bank ?? "Balance")
                            .lineLimit(1).minimumScaleFactor(0.7)
                        MoneyText(value: amount, font: .headline, size: 19)
                            .environment(\.hideAmounts, hidden)
                    }
                    .offset(y: reduceMotion ? 0 : 6 * (1 - incoming))
                    .opacity(incoming)
                }
            }
            .padding(.leading, 6).padding(.trailing, 14)
            .frame(maxWidth: reduceMotion ? 224 : 144 + 80 * motion)
            .frame(height: 48)
            .background {
                Capsule().fill(Color.console)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
                    .scaleEffect(x: 1, y: reduceMotion ? 1 : 0.88 + motion * 0.12)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(progress < 0.5 ? (demo ? "Demo, " : "Spendify, ") + period : (bank ?? "Total balance"))
        .accessibilityValue(progress < 0.5 ? "" : (hidden ? "Hidden" : amount))
        .accessibilityHint("Cycle bank balances")
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(demo ? "Demo" : "Spendify").font(.subheadline.weight(.semibold))
            HStack(spacing: 5) {
                Circle().fill(Color.signal).frame(width: 5, height: 5)
                Text(period).font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.72))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}
