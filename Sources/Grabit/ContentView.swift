import SwiftUI

struct ContentView: View {
    @Environment(AppModel.self) private var model
    @FocusState private var searchFocused: Bool
    @AppStorage("queueWidth") private var queueWidth: Double = 280
    @State private var fullScreen = false

    var body: some View {
        // The page and the queue sidebar are laid out together, so opening and closing the queue is
        // one movement: the page narrows as the sidebar slides in. Each draws its own part of the
        // 40 pt top bar (Reeder §4), so the bar's items move with them. The page is a sheet over
        // the bar and the queue (§3): its corner next to the queue rounds when the queue is open.
        let sheet = UnevenRoundedRectangle(topTrailingRadius: model.showQueue ? 10 : 0, style: .continuous)
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                PageBar(fullScreen: fullScreen, focused: $searchFocused)
                pageContainer
                    .background(Color.page)
                    .clipShape(sheet)
                    .overlay(
                        sheet.strokeBorder(Color.edge, lineWidth: 1)
                            .padding(.leading, -1)
                            .padding(.bottom, -1)
                            .padding(.trailing, model.showQueue ? 0 : -1)
                            .allowsHitTesting(false)
                    )
                    .background(SheetShadow(roundedRight: model.showQueue))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Lower by what the window still lacks while it grows for the queue (see MainWindow).
            .frame(minWidth: MainWindow.minPageWidth - model.queueRoomShortfall, minHeight: MainWindow.minHeight)
            .zIndex(1)
            QueueColumn(width: queueWidth, open: model.showQueue, shown: model.queueReveal.map { $0 * queueWidth })
        }
        // The queue button stays at the top right, over the page or over the queue.
        .overlay(alignment: .topTrailing) {
            QueueToggle()
                .frame(height: WindowChrome.barHeight)
                .padding(.trailing, 10)
        }
        .ignoresSafeArea(.container, edges: .top)
        .background(Color.window)
        .background(WindowHook(onWindow: { w in
            WindowChrome.configure(w)
            MainWindow.window = w
            MainWindow.updateMinSize(queueWidth: model.showQueue ? queueWidth : nil)
        }, onFullScreen: { fs in
            withAnimation(Motion.anim(Motion.standard)) { fullScreen = fs }
        }))
        .tint(.primary)
        .focusEffectDisabled()
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first(where: { $0.scheme?.hasPrefix("http") == true }) else { return false }
            model.query = url.absoluteString
            model.openLink(url)
            return true
        }
        .onAppear {
            searchFocused = true
            Snapshots.attach(model)
        }
        .onChange(of: model.focusSearch) { searchFocused = true }
        .onChange(of: model.showQueue) { MainWindow.updateMinSize(queueWidth: model.showQueue ? queueWidth : nil) }
        .onChange(of: queueWidth) { MainWindow.updateMinSize(queueWidth: model.showQueue ? queueWidth : nil) }
    }

    /// Bounds `page` strictly to the slot proposed by the outer VStack so its contents can never
    /// push the sheet past the left edge of the window or over the queue sidebar.
    private var pageContainer: some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay { page }
    }

    @ViewBuilder private var page: some View {
        ZStack {
            switch model.screen {
            case .home:
                HomeView()
            case .loading(let text):
                VStack(spacing: 12) {
                    Spinner(size: 12)
                    Text(text)
                        .font(.system(size: TypeScale.body))
                        .foregroundStyle(Color.soft)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .results:
                ResultsView()
            case .video:
                if let info = model.video { VideoView(info: info).id(info.id) }
            case .error(let message):
                VStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(Color.quiet)
                    Text("Something went wrong")
                        .font(.system(size: TypeScale.large, weight: .semibold))
                        .foregroundStyle(Color.strong)
                    Text(message)
                        .font(.system(size: TypeScale.body))
                        .foregroundStyle(Color.soft)
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 460)
                    RaisedButton(title: "Back") { model.back() }
                        .padding(.top, 6)
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

// MARK: - Top bar

/// The page's part of the 40 pt top bar (§5): Back after the traffic lights, the site menu and the
/// search field centred over the page. The empty parts drag the window.
struct PageBar: View {
    @Environment(AppModel.self) private var model
    let fullScreen: Bool
    var focused: FocusState<Bool>.Binding

    /// Room for the traffic lights and Back, kept on both sides so the middle stays centred.
    static func sideWidth(fullScreen: Bool) -> CGFloat {
        (fullScreen ? WindowChrome.fullScreenInset : WindowChrome.lightsWidth) + 32 + 4
    }

    var body: some View {
        let side = Self.sideWidth(fullScreen: fullScreen)
        HStack(spacing: 0) {
            HStack(spacing: 4) {
                IconButton(symbol: "chevron.left", size: 32, symbolSize: 15, label: "Back (⌘[)") { model.back() }
                    .disabled(!model.canGoBack)
                Spacer(minLength: 0)
            }
            .padding(.leading, fullScreen ? WindowChrome.fullScreenInset : WindowChrome.lightsWidth)
            .frame(width: side, alignment: .leading)
            Spacer(minLength: 8)
            HStack(spacing: 8) {
                PlatformMenu()
                SearchField(focused: focused)
            }
            .layoutPriority(1)
            Spacer(minLength: 8)
            Color.clear.frame(width: side)
        }
        .frame(height: WindowChrome.barHeight)
        .frame(maxWidth: .infinity)
        .background(DragArea())
        .background(Color.window)
    }
}

/// The main window, for the queue to widen it when there's no room.
@MainActor enum MainWindow {
    weak static var window: NSWindow?
    /// The page's minimum width (enough for the video preview, transport controls and options).
    static let minPageWidth: CGFloat = 660
    /// The page's minimum height, top bar included.
    static let minHeight: CGFloat = 500

    /// The window's minimum size: the page's 660 × 500 pt, plus the queue while it is open. Set
    /// here rather than measured by SwiftUI (see the window's resizability in main.swift).
    static func updateMinSize(queueWidth: Double?) {
        window?.contentMinSize = NSSize(width: minPageWidth + (queueWidth ?? 0), height: minHeight)
    }

    /// How much wider the window must get for the page (660 pt) and a queue this wide.
    static func shortfall(for queueWidth: Double) -> Double {
        guard let w = window else { return 0 }
        return max(0, (Double(minPageWidth) + queueWidth - w.contentLayoutRect.width).rounded(.up))
    }

    /// Widens the window frame by frame along the queue's own curve (ease in-out), so the page keeps
    /// its width while the queue slides in. An AppKit window animation would block SwiftUI's
    /// animation until it ends, and the jump to the new minimum size was a hitch.
    /// `step` gets the eased progress (0…1) on every frame, in the same pass as the window size.
    static func grow(by amount: Double, duration: Double, step: @escaping (Double) -> Void, done: @escaping () -> Void) {
        guard let w = window, amount > 0 else { step(1); done(); return }
        WindowGrower(window: w, amount: amount, duration: duration, step: step, done: done).start()
    }
}

@MainActor
private final class WindowGrower: NSObject {
    private static var running: WindowGrower?
    private let window: NSWindow
    private let start0: NSRect
    private let amount: Double
    private let duration: Double
    private let step: (Double) -> Void
    private let done: () -> Void
    private var link: CADisplayLink?
    private var t0: CFTimeInterval = 0

    init(window: NSWindow, amount: Double, duration: Double, step: @escaping (Double) -> Void, done: @escaping () -> Void) {
        self.window = window
        self.step = step
        self.start0 = window.frame
        self.amount = amount
        self.duration = duration
        self.done = done
    }

    func start() {
        Self.running?.finish()
        Self.running = self
        t0 = CACurrentMediaTime()
        link = window.displayLink(target: self, selector: #selector(tick))
        link?.add(to: .main, forMode: .common)
    }

    /// The curve of SwiftUI's easeInOut: cubic Bézier (0.42, 0, 0.58, 1).
    private static func ease(_ x: Double) -> Double {
        var t = x
        for _ in 0..<8 {   // solve bezier x(t) = x
            let bx = 3 * (1 - t) * (1 - t) * t * 0.42 + 3 * (1 - t) * t * t * 0.58 + t * t * t
            let dx = 3 * (1 - t) * (1 - t) * 0.42 + 6 * (1 - t) * t * (0.58 - 0.42) + 3 * t * t * (1 - 0.58)
            if abs(dx) < 1e-6 { break }
            t -= (bx - x) / dx
            t = min(max(t, 0), 1)
        }
        return 3 * (1 - t) * t * t + t * t * t
    }

    @objc private func tick() {
        let p = min(1, (CACurrentMediaTime() - t0) / duration)
        let e = Self.ease(p)
        var t = Transaction(); t.disablesAnimations = true
        withTransaction(t) { step(e) }
        var f = start0
        f.size.width = start0.width + (amount * e).rounded()
        if let screen = window.screen?.visibleFrame, f.maxX > screen.maxX { f.origin.x = max(screen.minX, screen.maxX - f.width) }
        window.setFrame(f, display: true)
        if p >= 1 { finish() }
    }

    private func finish() {
        link?.invalidate()
        link = nil
        if Self.running === self { Self.running = nil }
        done()
    }
}

/// The queue sidebar at the right of the window, on the `window` plane (§3); the page sheet's
/// edge separates them. It stays in the view tree when closed (zero wide), so opening it
/// creates nothing and starts at once; its contents keep their width and slide in with the
/// column's edge.
struct QueueColumn: View {
    let width: Double
    let open: Bool
    /// Set while the window grows for the queue: the visible width, frame by frame.
    var shown: Double? = nil
    @AppStorage("queueWidth") private var storedWidth: Double = 280
    @State private var dragStart: Double?

    var body: some View {
        VStack(spacing: 0) {
            // Its part of the top bar: Stop, Pause and Play, left of the queue button (which is
            // drawn over the whole window, see ContentView).
            HStack(spacing: 4) {
                DragArea().frame(maxWidth: .infinity, maxHeight: .infinity)
                QueueControls()
            }
            .padding(.trailing, 10 + 32 + 4)
            .frame(height: WindowChrome.barHeight)
            QueueSidebar()
        }
        .frame(width: width)
        .background(Color.window)
        .frame(width: shown ?? (open ? width : 0), alignment: .leading)
        .clipped()
        // The line is also the handle to make the queue wider.
        .overlay(alignment: .leading) {
            Color.clear.frame(width: 7).contentShape(Rectangle())
                .offset(x: -3)
                .onHover { inside in if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() } }
                .gesture(DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged { g in
                        let start = dragStart ?? storedWidth
                        dragStart = start
                        let maxAllowed: Double = if let w = MainWindow.window {
                            max(250, min(380, Double(w.contentLayoutRect.width) - Double(MainWindow.minPageWidth)))
                        } else {
                            380
                        }
                        storedWidth = min(maxAllowed, max(250, start - g.translation.width))
                    }
                    .onEnded { _ in dragStart = nil })
                .padding(.top, WindowChrome.barHeight)
        }
        .allowsHitTesting(open)
        .accessibilityHidden(!open)
    }
}

struct PlatformMenu: View {
    @Environment(AppModel.self) private var model
    @State private var hover = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        Menu {
            Section("Search") {
                ForEach(Platform.allCases.filter(\.canSearch)) { item($0) }
            }
            Section("Links only") {
                ForEach(Platform.allCases.filter { !$0.canSearch }) { item($0) }
            }
        } label: {
            HStack(spacing: 6) {
                PlatformIcon(platform: model.platform, size: 14, color: .strong)
                Text(model.platform.name)
                    .font(.system(size: TypeScale.body, weight: .medium))
                    .foregroundStyle(Color.strong)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Color.soft)
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .raised(shape, strong: hover)
            .contentShape(shape)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
        .help("Where to search. Links from any site work whatever is selected.")
    }

    private func item(_ p: Platform) -> some View {
        Button {
            withAnimation(Motion.anim(Motion.standard)) { model.platform = p }
            model.focusSearch += 1
        } label: {
            Label {
                Text(p.name)
            } icon: {
                Image(nsImage: BrandIcon.image(p, size: 16))
            }
        }
    }
}

/// The search field (§8): raised, a stronger shadow and a primary 14 % edge with the focus,
/// `quiet` placeholder of its own. Esc empties it, a click outside ends the editing.
struct SearchField: View {
    @Environment(AppModel.self) private var model
    var focused: FocusState<Bool>.Binding

    var body: some View {
        @Bindable var model = model
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.quiet)
            ZStack(alignment: .leading) {
                if model.query.isEmpty {
                    Text(model.platform.searchPrompt)
                        .font(.system(size: TypeScale.body))
                        .foregroundStyle(Color.quiet)
                        .lineLimit(1)
                        .allowsHitTesting(false)
                }
                TextField("", text: $model.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: TypeScale.body))
                    .foregroundStyle(Color.strong)
                    .focused(focused)
                    .onSubmit { model.submit() }
                    .onKeyPress(.escape) {
                        guard !model.query.isEmpty else { return .ignored }
                        model.query = ""
                        return .handled
                    }
                    .accessibilityLabel(model.platform.searchPrompt)
            }
        }
        .padding(.horizontal, 9)
        .frame(height: 28)
        .fieldSurface(focused: focused.wrappedValue)
        // Shrinks naturally inside PageBar's HStack in a single layout pass (no geometry-change loop).
        .frame(minWidth: 120, idealWidth: 320, maxWidth: 320)
    }
}

/// Lightweight GPU-only shadow along the sheet's exposed top and (when the queue is open) right
/// edges, avoiding a full-window offscreen Gaussian blur on every live-resize frame.
private struct SheetShadow: View {
    let roundedRight: Bool

    var body: some View {
        let r: CGFloat = roundedRight ? 10 : 0
        let spread: CGFloat = 7
        let stops: [Gradient.Stop] = [
            .init(color: Color.shadow.opacity(0.45), location: 0),
            .init(color: Color.shadow.opacity(0.15), location: 0.48),
            .init(color: .clear, location: 1),
        ]
        Color.clear
            .overlay(alignment: .top) {
                LinearGradient(stops: stops, startPoint: .bottom, endPoint: .top)
                    .frame(height: spread)
                    .padding(.trailing, r)
                    .offset(y: -spread)
            }
            .overlay(alignment: .trailing) {
                if roundedRight {
                    LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
                        .frame(width: spread)
                        .padding(.top, r)
                        .offset(x: spread)
                }
            }
            .overlay(alignment: .topTrailing) {
                if roundedRight {
                    RadialGradient(
                        stops: stops,
                        center: .bottomLeading,
                        startRadius: r,
                        endRadius: r + spread
                    )
                    .frame(width: r + spread, height: r + spread)
                    .offset(x: spread, y: -spread)
                }
            }
            .allowsHitTesting(false)
    }
}

/// The button that shows and hides the queue, with the number of downloads waiting or running.
struct QueueToggle: View {
    @Environment(AppModel.self) private var model
    private var manager = DownloadManager.shared

    var body: some View {
        IconButton(symbol: "sidebar.right", size: 32, symbolSize: 15,
                   label: model.showQueue ? "Hide the download queue (⌥⌘J)" : "Show the download queue (⌥⌘J)") {
            model.toggleQueue()
        }
        .overlay(alignment: .topTrailing) {
            if manager.pendingCount > 0 {
                Text("\(manager.pendingCount)")
                    .font(.system(size: TypeScale.micro, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Color.page)
                    .padding(.horizontal, 4)
                    .frame(minWidth: 15, minHeight: 15)
                    .background(Capsule().fill(Color.strong))
                    .offset(x: 2, y: 1)
                    .allowsHitTesting(false)
            }
        }
    }
}

// MARK: - Home

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        // The whole block cross-fades when the site changes (a plain fade, no movement).
        ZStack {
            content
                .id(model.platform)
                .transition(.opacity)
        }
        .animation(Motion.anim(Motion.standard), value: model.platform)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var content: some View {
        VStack(alignment: .center, spacing: 12) {
            PlatformIcon(platform: model.platform, size: 44, color: .quiet)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)
            Text(model.platform.canSearch ? "Search \(model.platform.name) or paste a link" : model.platform.searchPrompt)
                .font(.system(size: TypeScale.title, weight: .semibold))
                .foregroundStyle(Color.strong)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
            Text(model.platform.canSearch
                 ? "Type a title in the field above, or paste the address of a video. You can also drop a link on this window."
                 : "\(model.platform.name) can’t be searched from here: paste the address of a video, or drop a link on this window.")
                .font(.system(size: TypeScale.body))
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.soft)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 420)
            if !Tools.missing.isEmpty {
                HStack(spacing: 6) {
                    Circle().fill(Color.caution).frame(width: 6, height: 6)
                    Text("Missing tools: \(Tools.missing.joined(separator: ", ")). Rebuild the app with scripts/build-app.sh.")
                        .font(.system(size: TypeScale.small))
                        .foregroundStyle(Color.soft)
                }
                .padding(.top, 8)
            }
        }
    }
}
