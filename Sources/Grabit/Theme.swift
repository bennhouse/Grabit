// Reeder style ("Linee guida estetica - Reeder.md"): system colours, light or dark with the system,
// light depth on controls only, never the system blue.
import AppKit
import SwiftUI

enum TypeScale {
    static let title: CGFloat = 21
    static let popup: CGFloat = 17
    static let large: CGFloat = 15
    static let body: CGFloat = 13
    static let small: CGFloat = 11
    static let micro: CGFloat = 10
}

// MARK: - Palette (§2): system colours, light or dark with the system

extension Color {
    /// The top bar, the queue sidebar, the frame.
    static let window = Color(nsColor: .windowBackgroundColor)
    /// The content sheet: a step lighter than the bar.
    static let page = Color.adaptive(light: NSColor(white: 0.985, alpha: 1), dark: NSColor(white: 0.205, alpha: 1))
    /// Image placeholders and empty tracks (primary 4 %).
    static let well = Color.primary.opacity(0.04)
    /// Odd rows and empty-area stripes.
    static let stripe = Color.primary.opacity(0.025)
    /// Selected row: flat, square, edge to edge.
    static let selection = Color.adaptive(light: NSColor(white: 0, alpha: 0.10), dark: NSColor(white: 1, alpha: 0.12))
    /// Fields, chosen segments, raised buttons.
    static let raised = Color.adaptive(light: .white, dark: NSColor(white: 0.27, alpha: 1))
    static let raisedHover = Color.raised
    /// The one colour of every 1 pt line and edge.
    static let line = Color.adaptive(light: NSColor(white: 0, alpha: 0.11), dark: NSColor(white: 1, alpha: 0.11))
    static let edge = Color.line
    /// A focused field's edge.
    static let lineStrong = Color.primary.opacity(0.14)
    static let shadow = Color.adaptive(light: NSColor(white: 0, alpha: 0.08), dark: NSColor(white: 0, alpha: 0.40))
    /// Edge and shadow of raised controls (fields, menus, buttons): softer than `edge`/`shadow`,
    /// which stay for sheets, panels and images.
    static let raisedEdge = Color.adaptive(light: NSColor(white: 0, alpha: 0.08), dark: NSColor(white: 1, alpha: 0.07))
    static let raisedShadow = Color.adaptive(light: NSColor(white: 0, alpha: 0.06), dark: NSColor(white: 0, alpha: 0.25))
    static let strong = Color.primary
    static let soft = Color.primary.opacity(0.75)
    static let quiet = Color(nsColor: .secondaryLabelColor)
    static let disabled = Color.primary.opacity(0.28)

    // States: the "cartoncino" inks (§12), the only colours of the app's own.
    static let positive = Color.adaptive(light: NSColor(hex: 0x33655B), dark: NSColor(hex: 0xCCE0DA))
    static let caution = Color.adaptive(light: NSColor(hex: 0x6F5A0C), dark: NSColor(hex: 0xF3E39A))
    static let danger = Color.adaptive(light: NSColor(hex: 0x8E3B2D), dark: NSColor(hex: 0xEAD3CB))

    init(hex: UInt32) { self.init(nsColor: NSColor(hex: hex)) }

    static func adaptive(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// A "cartoncino" label (§12): paper and ink, the same in light and dark.
enum Card {
    case red, yellow, ochre, blue, plum, teal

    var paper: Color {
        switch self {
        case .red: Color(hex: 0xEAD3CB)
        case .yellow: Color(hex: 0xF3E39A)
        case .ochre: Color(hex: 0xEFD3BC)
        case .blue: Color(hex: 0xCFDAE3)
        case .plum: Color(hex: 0xE0D3DE)
        case .teal: Color(hex: 0xCCE0DA)
        }
    }

    var ink: Color {
        switch self {
        case .red: Color(hex: 0x8E3B2D)
        case .yellow: Color(hex: 0x6F5A0C)
        case .ochre: Color(hex: 0x8A4C22)
        case .blue: Color(hex: 0x3A5A73)
        case .plum: Color(hex: 0x6C4A68)
        case .teal: Color(hex: 0x33655B)
        }
    }
}

extension View {
    /// A slightly raised surface (§3): lighter fill, 1 pt edge, soft shadow (radius 3 when active).
    func raised<S: InsettableShape>(_ shape: S, strong: Bool = false) -> some View {
        background(
            shape.fill(Color.raised)
                .shadow(color: Color.raisedShadow, radius: strong ? 3 : 1.5, y: 1)
                .overlay(shape.strokeBorder(Color.raisedEdge, lineWidth: 1))
        )
    }

    /// Panel over the page (§3): `page`, corners 14, edge, 28 % shadow.
    func modalPanel() -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return background(shape.fill(Color.page))
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.edge, lineWidth: 1))
            .shadow(color: .black.opacity(0.28), radius: 24, y: 8)
    }

    /// The light "token" for controls over a picture (§11): the same in light and dark.
    func token<S: InsettableShape>(_ shape: S) -> some View {
        background(shape.fill(Color(white: 0.97).opacity(0.96)).shadow(color: .black.opacity(0.35), radius: 2, y: 1))
            .overlay(shape.strokeBorder(Color.black.opacity(0.10), lineWidth: 1))
    }
}

/// Behind panels: the whole window darkened with 32 % black (§3).
let modalBackdrop = Color.black.opacity(0.32)

/// Symbol colour on a light token (§11).
let tokenInk = Color(white: 0.13)

enum Motion {
    static let standard = Animation.timingCurve(0.3, 0, 0.2, 1, duration: 0.25)
    static let hover = Animation.easeOut(duration: 0.12)
    static let tab = Animation.timingCurve(0.3, 0, 0.2, 1, duration: 0.28)
    static let enter = Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.36)

    static var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    static func anim(_ normal: Animation) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.18) : normal
    }
}

struct Hairline: View {
    var vertical = false
    var body: some View {
        Rectangle().fill(Color.line)
            .frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
    }
}

// MARK: - Buttons (§7)

/// Text button (§7): 13 medium, `soft`, `strong` on 8 % when hovered.
struct QuietButton: View {
    let title: String
    var symbol: String? = nil
    var size: CGFloat = TypeScale.body
    let action: () -> Void
    @State private var hover = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: max(10, size - 1), weight: .medium))
                }
                Text(title)
                    .font(.system(size: size, weight: .medium))
            }
            .foregroundStyle(!isEnabled ? Color.disabled : (hover ? Color.strong : Color.soft))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.primary.opacity(isEnabled && hover ? 0.08 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
    }
}

/// Raised text button (§3, §7): a control on the raised plane, never blue. The default one
/// (`primary`) is semibold with a stronger shadow.
struct RaisedButton: View {
    let title: String
    var size: CGFloat = TypeScale.body
    var primary: Bool = false
    let action: () -> Void
    @State private var hover = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        Button(action: action) {
            Text(title)
                .font(.system(size: size, weight: primary ? .semibold : .medium))
                .foregroundStyle(isEnabled ? Color.strong : Color.disabled)
                .padding(.horizontal, primary ? 14 : 12)
                .frame(height: 28)
                .raised(shape, strong: isEnabled && (hover || primary))
                .overlay(shape.fill(Color.primary.opacity(isEnabled && hover ? 0.04 : 0)))
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
    }
}

/// Round symbol button (§7): top bar 32 pt / 15 pt symbol, inline 26 pt. `soft`, `strong` on a 12 % circle.
struct IconButton: View {
    let symbol: String
    var size: CGFloat = 26
    var symbolSize: CGFloat = 12
    var weight: Font.Weight = .medium
    var rotation: Double = 0
    let label: String
    /// An AppKit tooltip instead of `.help`: for buttons that can disappear under the mouse
    /// (SwiftUI's tooltip tracking crashed reading the removed view, see `tip`).
    var safeTip = false
    let action: () -> Void
    @State private var hover = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let button = Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: symbolSize, weight: weight))
                .rotationEffect(.degrees(rotation))
                .foregroundStyle(!isEnabled ? Color.disabled : (hover ? Color.strong : Color.soft))
                .frame(width: size, height: size)
                .background(Circle().fill(Color.primary.opacity(isEnabled && hover ? 0.12 : 0)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
        if safeTip { button.tip(label) } else { button.help(label) }
    }
}

/// Round symbol menu matching `IconButton`.
struct IconMenu<Content: View>: View {
    let symbol: String
    var size: CGFloat = 26
    var symbolSize: CGFloat = 12
    var weight: Font.Weight = .medium
    let label: String
    @ViewBuilder let content: () -> Content
    @State private var hover = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Menu {
            content()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: symbolSize, weight: weight))
                .foregroundStyle(!isEnabled ? Color.disabled : (hover ? Color.strong : Color.soft))
                .frame(width: size, height: size)
                .background(Circle().fill(Color.primary.opacity(isEnabled && hover ? 0.12 : 0)))
                .contentShape(Circle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .frame(width: size, height: size)
        .help(label)
        .accessibilityLabel(label)
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
    }
}

/// Raised neutral pop-up menu (template, format and parameter pickers).
struct RaisedMenu<Content: View>: View {
    let title: String
    var minWidth: CGFloat? = nil
    var maxWidth: CGFloat? = nil
    var compact: Bool = false
    @ViewBuilder let content: () -> Content
    @State private var hover = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        Menu {
            content()
        } label: {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: TypeScale.body, weight: .medium))
                    .foregroundStyle(isEnabled ? Color.strong : Color.quiet)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: maxWidth, alignment: .leading)
                    .fixedSize(horizontal: maxWidth == nil, vertical: true)
                if minWidth != nil { Spacer(minLength: 4) }
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(isEnabled ? Color.soft : Color.disabled)
            }
            .padding(.horizontal, compact ? 9 : 10)
            .padding(.vertical, compact ? 4 : 5)
            .frame(minWidth: minWidth)
            .raised(shape, strong: isEnabled && hover)
            .contentShape(shape)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize(horizontal: minWidth == nil, vertical: true)
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
    }
}

// MARK: - Indicators & neutral controls (§7, §9, §10)

/// One spinner per zone: 12 pt, stroke 1.6, `soft`, one turn in 0.9 s (never the system one).
struct Spinner: View {
    var size: CGFloat = 12
    var color: Color = .soft
    @State private var turning = false

    var body: some View {
        Circle()
            .trim(from: 0.15, to: 0.85)
            .stroke(color, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            .frame(width: size, height: size)
            .rotationEffect(.degrees(turning ? 360 : 0))
            .onAppear {
                guard !Motion.reduceMotion else { return }
                withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) { turning = true }
            }
    }
}

/// Progress: 3 pt, primary 10 % track, `soft` fill.
struct NeutralProgressBar: View {
    let value: Double
    var height: CGFloat = 3

    var body: some View {
        GeometryReader { geo in
            let clamped = min(max(value, 0), 1)
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.10))
                Capsule()
                    .fill(Color.soft)
                    .frame(width: max(clamped > 0 ? height : 0, geo.size.width * clamped))
            }
        }
        .frame(height: height)
        .animation(Motion.anim(Motion.hover), value: value)
    }
}

/// Neutral switch: white and greys, never the accent colour.
struct NeutralSwitchStyle: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let on = configuration.isOn
        Button {
            withAnimation(Motion.anim(Motion.hover)) { configuration.isOn.toggle() }
        } label: {
            ZStack(alignment: on ? .trailing : .leading) {
                Capsule()
                    .fill(Color.primary.opacity(on ? 0.55 : 0.10))
                Circle()
                    .fill(Color.raised)
                    .shadow(color: .black.opacity(0.25), radius: 1, y: 0.5)
                    .frame(width: 14, height: 14)
                    .padding(2)
            }
            .frame(width: 30, height: 18)
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(on ? "On" : "Off")
    }
}

/// Segmented control (§9): a light hollow, the chosen segment raised.
struct NeutralSegmentedControl<T: Hashable & Identifiable>: View {
    let items: [T]
    @Binding var selection: T
    let title: (T) -> String
    var fontSize: CGFloat = TypeScale.body
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 2) {
            ForEach(items) { item in
                SegmentItem(title: title(item), selected: selection == item, fontSize: fontSize, ns: ns) {
                    withAnimation(Motion.anim(Motion.standard)) { selection = item }
                }
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
        .fixedSize()
    }

    private struct SegmentItem: View {
        let title: String
        let selected: Bool
        let fontSize: CGFloat
        let ns: Namespace.ID
        let action: () -> Void
        @State private var hover = false

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: 5, style: .continuous)
            Button(action: action) {
                Text(title)
                    .font(.system(size: fontSize, weight: selected ? .medium : .regular))
                    .foregroundStyle(selected || hover ? Color.strong : Color.soft)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background {
                        if selected {
                            Color.clear.raised(shape)
                                .matchedGeometryEffect(id: "segment", in: ns)
                        } else if hover {
                            shape.fill(Color.primary.opacity(0.05))
                        }
                    }
                    .contentShape(shape)
            }
            .buttonStyle(.plain)
            .onHover { h in withAnimation(Motion.hover) { hover = h } }
        }
    }
}

/// Neutral slider: 3 pt primary 14 % track, `soft` fill, raised 14 pt handle.
struct NeutralSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double? = nil
    @State private var dragging = false
    @Environment(\.isEnabled) private var isEnabled

    private let thumbSize: CGFloat = 14

    var body: some View {
        GeometryReader { geo in
            let span = max(range.upperBound - range.lowerBound, 1e-9)
            let fraction = min(max((value - range.lowerBound) / span, 0), 1)
            let travel = max(geo.size.width - thumbSize, 1)
            let x = fraction * travel

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.14))
                    .frame(height: 3)
                Capsule()
                    .fill(!isEnabled ? Color.primary.opacity(0.25) : (dragging ? Color.strong : Color.soft))
                    .frame(width: x + thumbSize / 2, height: 3)
                Color.clear
                    .frame(width: thumbSize, height: thumbSize)
                    .raised(Circle(), strong: dragging)
                    .offset(x: x)
            }
            .frame(height: max(thumbSize, geo.size.height))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        guard isEnabled else { return }
                        dragging = true
                        let p = min(max((g.location.x - thumbSize / 2) / travel, 0), 1)
                        var v = range.lowerBound + p * span
                        if let step, step > 0 {
                            v = (v / step).rounded() * step
                            v = min(max(v, range.lowerBound), range.upperBound)
                        }
                        value = v
                    }
                    .onEnded { _ in dragging = false }
            )
        }
        .frame(height: 18)
        .accessibilityRepresentation {
            Slider(value: $value, in: range)
        }
    }
}

/// Compact neutral stepper (- / value / +) for integer parameters.
struct NeutralStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    var labelText: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let labelText {
                Text(labelText)
                    .font(.system(size: TypeScale.body))
                    .monospacedDigit()
                    .foregroundStyle(Color.soft)
            }
            HStack(spacing: 0) {
                stepBtn("minus", disabled: value <= range.lowerBound) { value = max(range.lowerBound, value - 1) }
                Hairline(vertical: true).frame(height: 14)
                stepBtn("plus", disabled: value >= range.upperBound) { value = min(range.upperBound, value + 1) }
            }
            .raised(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
    }

    private func stepBtn(_ sym: String, disabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: sym)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(disabled ? Color.disabled : Color.soft)
                .frame(width: 24, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }
}

extension View {
    /// Text field surface (§8): raised; with the focus the shadow grows and a primary 14 % edge
    /// appears, never a blue ring.
    func fieldSurface(focused: Bool, cornerRadius: CGFloat = 7) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return raised(shape, strong: focused)
            .overlay(shape.strokeBorder(Color.lineStrong.opacity(focused ? 1 : 0), lineWidth: 1))
    }
}

/// Text field with a `quiet` placeholder and no blue focus ring (§7).
struct RaisedTextField: View {
    let placeholder: String
    @Binding var text: String
    var alignment: TextAlignment = .leading
    var autoFocus: Bool = false
    var onSubmit: (() -> Void)? = nil
    var onBlur: (() -> Void)? = nil
    var onCancel: (() -> Void)? = nil
    @FocusState private var focused: Bool

    var body: some View {
        ZStack(alignment: alignment == .trailing ? .trailing : .leading) {
            if text.isEmpty {
                Text(placeholder)
                    .font(.system(size: TypeScale.body))
                    .foregroundStyle(Color.quiet)
                    .allowsHitTesting(false)
            }
            TextField("", text: $text)
                .textFieldStyle(.plain)
                .font(.system(size: TypeScale.body))
                .foregroundStyle(Color.strong)
                .multilineTextAlignment(alignment)
                .focused($focused)
                .onSubmit { onSubmit?() }
                .onKeyPress(.escape) {
                    if let onCancel {
                        onCancel()
                        focused = false
                        return .handled
                    }
                    return .ignored
                }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .fieldSurface(focused: focused)
        .onAppear {
            if autoFocus {
                DispatchQueue.main.async { focused = true }
            }
        }
        .onChange(of: focused) {
            if !focused { onBlur?() }
        }
    }
}

// MARK: - Status labels (§12)

/// State of a label: a "cartoncino" tone, or neutral.
enum StatusTone {
    case neutral, positive, caution, danger

    var card: Card? {
        switch self {
        case .neutral: nil
        case .positive: .teal
        case .caution: .yellow
        case .danger: .red
        }
    }
}

/// Capsule label: paper and ink for a state (§12), raised for a neutral one.
struct StatusPill: View {
    let text: String
    var tone: StatusTone = .neutral
    var cornerRadius: CGFloat = 5

    var body: some View {
        let shape = Capsule()
        Text(text)
            .font(.system(size: TypeScale.small, weight: .medium))
            .foregroundStyle(tone.card?.ink ?? Color.soft)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background {
                if let card = tone.card {
                    shape.fill(card.paper)
                        .shadow(color: .black.opacity(0.18), radius: 1.5, y: 0.5)
                        .overlay(shape.strokeBorder(card.ink.opacity(0.18), lineWidth: 0.75))
                } else {
                    Color.clear.raised(shape)
                }
            }
            .lineLimit(1)
    }
}

/// Round "cartoncino" sticker: SF symbol at 48 % in ink, on paper (§12).
struct StatusDot: View {
    let symbol: String
    let tone: StatusTone
    var size: CGFloat = 17

    var body: some View {
        let card = tone.card ?? .blue
        Image(systemName: symbol)
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(card.ink)
            .frame(width: size, height: size)
            .background(Circle().fill(card.paper).shadow(color: .black.opacity(0.18), radius: 1.5, y: 0.5))
            .overlay(Circle().strokeBorder(card.ink.opacity(0.18), lineWidth: 0.75))
    }
}

/// Continues the faint alternating stripes below the last row (§9).
struct EmptyStripes: View {
    let startIndex: Int
    let rowHeight: CGFloat

    var body: some View {
        Canvas { ctx, size in
            guard rowHeight > 4 else { return }
            var i = startIndex
            var y: CGFloat = 0
            while y < size.height {
                if i % 2 == 1 {
                    ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: rowHeight)),
                             with: .color(Color.stripe))
                }
                y += rowHeight
                i += 1
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Overlay Scroller (§16)

/// The scroll bar floats over the content as a bare knob (no track), whatever the system's
/// "show scroll bars" setting: a bar that takes room would narrow the list and reflow it.
struct OverlayScroller: NSViewRepresentable {
    func makeNSView(context: Context) -> Probe { Probe() }
    func updateNSView(_ v: Probe, context: Context) { v.apply() }

    final class Probe: NSView {
        private var observers: [Any] = []
        private var styleWatch: NSKeyValueObservation?
        private weak var watched: NSScrollView?

        override func viewDidMoveToSuperview() {
            super.viewDidMoveToSuperview()
            apply()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            apply()
        }

        func apply() {
            guard let sv = enclosingScrollView else { return }
            if sv.scrollerStyle != .overlay { sv.scrollerStyle = .overlay }
            sv.autohidesScrollers = true
            if sv.hasHorizontalScroller { sv.hasHorizontalScroller = false }
            if sv.borderType != .noBorder { sv.borderType = .noBorder }
            guard watched !== sv else { return }
            watched = sv
            styleWatch = sv.observe(\.scrollerStyle, options: [.new]) { [weak self] sv, _ in
                guard sv.scrollerStyle != .overlay else { return }
                DispatchQueue.main.async { self?.apply() }
            }
            let nc = NotificationCenter.default
            observers.append(nc.addObserver(forName: NSScroller.preferredScrollerStyleDidChangeNotification,
                                            object: nil, queue: .main) { [weak self] _ in
                DispatchQueue.main.async { self?.apply() }
            })
            if let doc = sv.documentView {
                doc.postsFrameChangedNotifications = true
                observers.append(nc.addObserver(forName: NSView.frameDidChangeNotification, object: doc, queue: nil) { [weak sv] _ in
                    MainActor.assumeIsolated {
                        if let sv, sv.scrollerStyle != .overlay { sv.scrollerStyle = .overlay }
                    }
                })
            }
        }

        deinit { observers.forEach(NotificationCenter.default.removeObserver) }
    }
}

extension View {
    /// Put inside a ScrollView's content: see OverlayScroller.
    func overlayScroller() -> some View { background(OverlayScroller().frame(width: 0, height: 0)) }
}
