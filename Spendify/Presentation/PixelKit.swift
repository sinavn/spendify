import SwiftUI

struct KeyPress: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.76 : 1)
            .offset(y: configuration.isPressed && !reduceMotion ? 2 : 0)
            .animation(reduceMotion ? nil : .spring(duration: 0.18, bounce: 0.15), value: configuration.isPressed)
    }
}

extension String {
    func ledgerFont(_ fallback: Font, size: CGFloat = 17, relativeTo style: Font.TextStyle = .body) -> Font {
        guard unicodeScalars.contains(where: { (0x0600...0x06FF).contains($0.value) }) else {
            return fallback.monospaced()
        }
        return .custom("SpendifyGrid", size: size, relativeTo: style)
    }
}

private struct CardZoom<ID: Hashable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let id: ID
    let namespace: Namespace.ID

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        }
    }
}

extension View {
    func cardZoom<ID: Hashable>(_ id: ID, in namespace: Namespace.ID) -> some View {
        modifier(CardZoom(id: id, namespace: namespace))
    }
}
