import SwiftUI

// The controls we use across our apps: white glass knobs on coloured tracks, capsule tabs, frosted cards.

/// A frosted pane for content. Not Liquid Glass, so the glass controls on it are never glass on glass.
struct FrostedCard: ViewModifier {
    var cornerRadius: CGFloat = 18
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            // As a view, not a style: a material style would dull secondary text on the card to about 2:1.
            .background { RoundedRectangle(cornerRadius: cornerRadius).fill(.ultraThinMaterial) }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(LinearGradient(
                        colors: [.white.opacity(0.32), .white.opacity(0.05), .white.opacity(0.14)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.1), radius: 10, y: 4)
    }
}

extension View {
    func frosted(cornerRadius: CGFloat = 18, padding: CGFloat = 16) -> some View {
        modifier(FrostedCard(cornerRadius: cornerRadius, padding: padding))
    }
}

/// The white glass bead on sliders. It clears and swells while held.
private struct GlassKnob: View {
    let size: CGSize
    let isHeld: Bool

    var body: some View {
        Capsule()
            .fill(.white.opacity(isHeld ? 0.1 : 0.9))
            .frame(width: size.width, height: size.height)
            .glassEffect(isHeld ? .clear : .regular, in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(isHeld ? 0.7 : 0.95)) }
            .shadow(color: .black.opacity(0.22), radius: isHeld ? 8 : 3, y: isHeld ? 3 : 1)
            .scaleEffect(isHeld ? 1.16 : 1)
    }
}

/// A switch: a coloured track, and a white glass head that stretches and clears while held.
struct GlassSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) { configuration.label }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            GlassSwitch(isOn: configuration.$isOn)
        }
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

private struct GlassSwitch: View {
    @Binding var isOn: Bool
    @AppStorage(AccentChoice.key) private var accent = AccentChoice.automatic
    @GestureState private var isHeld = false
    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled

    private static let track = CGSize(width: 54, height: 32)
    private static let inset: CGFloat = 4
    /// Our own blue, unless the listener chose an accent.
    private static let blue = Color(red: 0.04, green: 0.52, blue: 1)

    var body: some View {
        let width: CGFloat = isHeld ? 38 : 32
        Capsule()
            .fill(isOn ? AccentChoice.color(accent) ?? Self.blue : .primary.opacity(0.2))
            .overlay { Capsule().strokeBorder(.white.opacity(0.18)) }
            .overlay(alignment: .leading) {
                head(width: width).offset(x: isOn ? Self.track.width - width - Self.inset : Self.inset)
            }
            .frame(width: Self.track.width, height: Self.track.height)
            .contentShape(.capsule)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(.spring(response: 0.32, dampingFraction: 0.7), value: isOn)
            .animation(.spring(response: 0.22, dampingFraction: 0.75), value: isHeld)
            .animation(.easeOut(duration: 0.15), value: isHovered)
            .onHover { isHovered = $0 }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isHeld) { _, held, _ in held = true }
                    .onEnded { drag in
                        if abs(drag.translation.width) < 4 { isOn.toggle() } else { isOn = drag.location.x > Self.track.width / 2 }
                    }
            )
    }

    private func head(width: CGFloat) -> some View {
        let isLifted = isHovered && isEnabled
        return Color.clear
            .frame(width: width, height: Self.track.height - Self.inset * 2)
            .glassEffect((isHeld ? Glass.clear : .regular).tint(.white.opacity(isHeld ? 0.05 : 0.55)).interactive(), in: .capsule)
            .overlay { Capsule().fill(.white.opacity(isHeld ? 0.04 : 0.62)) }
            .overlay { Capsule().strokeBorder(.white.opacity(isHeld ? 0.6 : 0.9), lineWidth: isHeld ? 1.2 : 0.8) }
            .shadow(color: .black.opacity(isHeld ? 0.22 : 0.3), radius: isHeld ? 12 : isLifted ? 9 : 5, y: isHeld ? 4 : isLifted ? 3 : 2)
            .scaleEffect(isHeld ? 1.18 : isLifted ? 1.08 : 1)
            .allowsHitTesting(false)
    }
}

struct GlassSlider: View {
    let label: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    /// Spoken by VoiceOver.
    let describe: (Double) -> String
    @GestureState private var isHeld = false
    @Environment(\.isEnabled) private var isEnabled

    private static let knob = CGSize(width: 32, height: 22)

    var body: some View {
        GeometryReader { geometry in
            let travel = max(geometry.size.width - Self.knob.width, 1)
            let span = range.upperBound - range.lowerBound
            let x = travel * min(max((value - range.lowerBound) / span, 0), 1)
            let marks = Int((span / step).rounded())
            ZStack(alignment: .leading) {
                Capsule().fill(.primary.opacity(0.1)).frame(height: 18)
                Capsule().fill(.tint).frame(width: x + Self.knob.width / 2, height: 18)
                if marks <= 12 {
                    ForEach(1..<max(marks, 2), id: \.self) { mark in
                        Capsule().fill(.primary.opacity(0.22)).frame(width: 2, height: 8)
                            .offset(x: Self.knob.width / 2 + travel * Double(mark) / Double(marks) - 1)
                    }
                }
                GlassKnob(size: Self.knob, isHeld: isHeld).offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isHeld) { _, held, _ in held = true }
                    .onChanged { set(range.lowerBound + span * ($0.location.x - Self.knob.width / 2) / travel) }
            )
        }
        .frame(width: 240, height: 28)
        .opacity(isEnabled ? 1 : 0.45)
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isHeld)
        .accessibilityRepresentation {
            Slider(value: $value, in: range, step: step) { Text(label) }.accessibilityValue(describe(value))
        }
    }

    private func set(_ raw: Double) {
        let snapped = range.lowerBound + ((raw - range.lowerBound) / step).rounded() * step
        let new = min(max(snapped, range.lowerBound), range.upperBound)
        if abs(new - value) > step / 100 { value = new }
    }
}

/// A capsule of choices with a white pill on the current one.
struct GlassTabs<Value: Hashable>: View {
    let label: String
    @Binding var selection: Value
    let options: [(value: Value, title: String)]
    /// Off where the control sits on glass or a card already.
    var isGlass = false
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let isOn = option.value == selection
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.callout.weight(isOn ? .semibold : .medium))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(isOn ? AnyShapeStyle(.black) : AnyShapeStyle(.primary))
                        .padding(.horizontal, 11)
                        .frame(maxWidth: .infinity, minHeight: 26)
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .background {
                    if isOn {
                        Capsule().fill(.white.opacity(0.95))
                            .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                            .matchedGeometryEffect(id: "pill", in: pill)
                    }
                }
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(3)
        .modifier(Track(isGlass: isGlass))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }

    private struct Track: ViewModifier {
        let isGlass: Bool

        func body(content: Content) -> some View {
            if isGlass {
                content.glassEffect(.regular, in: .capsule)
            } else {
                content.background(.primary.opacity(0.08), in: .capsule)
            }
        }
    }
}

/// A dropdown: one glass capsule with a double chevron, which lifts a little under the pointer.
struct GlassPicker<Value: Hashable>: View {
    let label: String
    @Binding var selection: Value
    let options: [(value: Value, title: String)]
    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var current: String { options.first { $0.value == selection }?.title ?? label }

    var body: some View {
        Menu {
            // Buttons with a checkmark, since an inline picker draws its rows dimmed.
            ForEach(options, id: \.value) { option in
                Button { selection = option.value } label: {
                    if option.value == selection { Label(option.title, systemImage: "checkmark") } else { Text(option.title) }
                }
            }
        } label: {
            // The whole capsule is the label, so a click anywhere on it opens the menu.
            HStack(spacing: 10) {
                Text(current).font(.system(size: 13, weight: .medium)).lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
            }
            .padding(.leading, 14)
            .padding(.trailing, 13)
            .frame(minWidth: 150, minHeight: 32, maxHeight: 32)
            .contentShape(.capsule)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .glassEffect(.regular.interactive(), in: .capsule)
        .overlay { Capsule().fill(.white.opacity(isHovered ? 0.1 : 0)).allowsHitTesting(false) }
        .scaleEffect(isHovered && !reduceMotion ? 1.03 : 1)
        .animation(reduceMotion ? .easeOut(duration: 0.12) : .spring(response: 0.25, dampingFraction: 0.75), value: isHovered)
        .onHover { isHovered = $0 }
        .accessibilityLabel(label)
        .accessibilityValue(current)
    }
}

/// An icon that opens a menu, on the same glass as the buttons beside it. A `Menu` can't draw that itself:
/// it keeps its own grey background and size, so it sits unseen over a real button.
struct GlassMenuButton<Items: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let items: Items

    var body: some View {
        Button {} label: {
            // Glass fits its height to the symbol, and dots are shorter than the icons beside them.
            Image(systemName: "arrow.down.circle").hidden().overlay { Image(systemName: systemImage) }
        }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .focusable(false)
            .overlay {
                Menu { items } label: {
                    Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(.capsule)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                .accessibilityLabel(title)
            }
            .help(title)
    }
}

/// A row of capsules above a page, one of them on.
struct GlassChips<Value: Hashable>: View {
    let label: String
    let options: [(value: Value, title: String)]
    let selection: Value?
    var size: ControlSize = .large
    let choose: (Value) -> Void

    @Environment(\.isSite) private var isSite

    var body: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: 4) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.value) { option in
                        let isOn = option.value == selection
                        if isSite {
                            Button(option.title) { choose(option.value) }.buttonStyle(SiteChipStyle(isOn: isOn)).accessibilityAddTraits(isOn ? .isSelected : [])
                        } else if isOn {
                            Button(option.title) { choose(option.value) }.buttonStyle(.glassProminent).accessibilityAddTraits(.isSelected)
                        } else {
                            Button(option.title) { choose(option.value) }.buttonStyle(.glass).tint(nil)
                        }
                    }
                }
                .buttonBorderShape(.capsule)
                .controlSize(size)
            }
        }
        .scrollIndicators(.never)
        .scrollClipDisabled()
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}
