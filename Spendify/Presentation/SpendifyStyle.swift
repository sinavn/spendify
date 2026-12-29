import SwiftUI

extension Color {
    static let ink = Color(white: 0.043)
    static let console = Color(white: 0.096)
    static let paper = Color(white: 0.968)
    static let ocean = Color(red: 0, green: 0.727, blue: 0.639)
    static let signal = Color(red: 0, green: 0.87, blue: 0.43)
    static let lime = Color(red: 0.67, green: 0.966, blue: 0.32)
    static let brand = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.67, green: 0.966, blue: 0.32, alpha: 1)
            : UIColor(red: 0, green: 0.365, blue: 0.316, alpha: 1)
    })
    static let page = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.085, alpha: 1) : UIColor(red: 0.927, green: 0.927, blue: 0.907, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(white: 0.125, alpha: 1) : .white
    })
}

extension TransactionType {
    var color: Color {
        switch self {
        case .income: .lime
        case .expense: .ocean
        case .transfer: .signal
        }
    }
    var arrow: String {
        switch self {
        case .income: "arrow.down.left"
        case .expense: "arrow.up.right"
        case .transfer: "arrow.left.arrow.right"
        }
    }
}

extension TransactionBank {
    var color: Color {
        switch self {
        case .saman, .manual: .lime
        case .blu, .unknown: .ocean
        case .resalat, .mellat: .signal
        }
    }
}

struct BadgeIcon: View {
    let symbol: String
    var color: Color = .lime
    var size: CGFloat = 40

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.46, weight: .medium))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(Color.ink, in: RoundedRectangle(cornerRadius: size * 0.32))
            .accessibilityHidden(true)
    }
}

struct ConsoleLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text("> \(text.uppercased())_")
            .font(.system(.caption, design: .monospaced, weight: .medium))
            .tracking(1)
            .foregroundStyle(.white.opacity(0.75))
    }
}

extension EnvironmentValues {
    @Entry var hideAmounts = false
}

extension View {
    func consoleChrome() -> some View {
        toolbar(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }

    func consoleHeader() -> some View {
        frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .foregroundStyle(.white)
            .background(Color.ink, in: UnevenRoundedRectangle(bottomLeadingRadius: 34, bottomTrailingRadius: 34))
            .background(alignment: .top) {
                Color.ink.frame(height: 600).offset(y: -599)
            }
    }

    func consolePill() -> some View {
        background(Color.console, in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
    }

    func consoleKey() -> some View {
        font(.system(size: 17, weight: .medium))
            .imageScale(.medium)
            .foregroundStyle(Color.paper)
            .frame(width: 44, height: 44)
            .consolePill()
    }

    func panel() -> some View {
        background(Color.surface, in: RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.primary.opacity(0.08)))
    }

    func pageBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Color.page.ignoresSafeArea())
            .font(.system(.body, design: .monospaced))
            .tint(.brand)
    }

    func selectionPulse<T: Equatable>(_ value: T) -> some View {
        modifier(SelectionPulse(value: value))
    }

    func entryTitle<Trailing: View>(_ title: String, leading: BarLeading = .none,
                                    @ViewBuilder trailing: () -> Trailing = { EmptyView() }) -> some View {
        consoleChrome()
            .safeAreaInset(edge: .top, spacing: 0) {
                EntryBar(title: title, leading: leading, trailing: trailing())
            }
    }
}

enum BarLeading { case none, back, cancel }

// Keep the bar inside each zooming page so interactive dismissal moves it
// together with its own content. No system toolbar material behind the keys.
private struct EntryBar<Trailing: View>: View {
    let title: String
    let leading: BarLeading
    let trailing: Trailing
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                if leading != .none {
                    Button { dismiss() } label: {
                        Image(systemName: leading == .back ? "chevron.backward" : "xmark")
                            .consoleKey()
                            .frame(width: 46, height: 48)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(leading == .back ? "Back" : "Cancel")
                }
            }
            .frame(width: 54, alignment: .leading)
            Text(title)
                .font(.headline.monospaced()).lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            ZStack { trailing }.frame(width: 54, alignment: .trailing)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .buttonStyle(KeyPress())
        .foregroundStyle(Color.paper)
        .padding(.horizontal, 16)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(Color.ink.ignoresSafeArea(.container, edges: [.top, .horizontal]))
    }
}

private struct SelectionPulse<T: Equatable>: ViewModifier {
    let value: T
    @AppStorage("hapticsEnabled") private var enabled = true
    func body(content: Content) -> some View {
        content.sensoryFeedback(.selection, trigger: value) { _, _ in enabled }
    }
}

struct MoneyText: View {
    @Environment(\.hideAmounts) private var hidden
    let value: String
    var font: Font = .headline
    var size: CGFloat = 18
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Text(hidden ? "••••••" : value)
            .accessibilityLabel(hidden ? "Amount hidden" : value)
            .font(value.ledgerFont(font.monospacedDigit(), size: size))
            .lineLimit(1)
            .minimumScaleFactor(0.52)
            .contentTransition(reduceMotion ? .identity : .numericText())
            .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: value)
    }
}

@MainActor
enum Tactile {
    static func impact() {
        guard UserDefaults.standard.object(forKey: "hapticsEnabled") as? Bool ?? true else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard UserDefaults.standard.object(forKey: "hapticsEnabled") as? Bool ?? true else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

struct InputSwitch: View {
    @Binding var mode: AddTransactionSheetView.EntryMode
    @Namespace private var selection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AddTransactionSheetView.EntryMode.allCases) { item in
                Button {
                    withAnimation(reduceMotion ? nil : .spring(duration: 0.28, bounce: 0.1)) { mode = item }
                } label: {
                    Text(item.rawValue).font(.subheadline.monospaced())
                        .foregroundStyle(mode == item ? Color.ink : Color.paper)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background {
                            if mode == item {
                                Capsule().fill(Color.paper).matchedGeometryEffect(id: "mode", in: selection)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(KeyPress())
                .accessibilityAddTraits(mode == item ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.console, in: Capsule())
    }
}
