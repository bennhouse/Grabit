import SwiftUI

/// Right sidebar: what is downloading, what waits in the queue, what is finished.
struct QueueSidebar: View {
    private var manager = DownloadManager.shared
    /// Inner margin of the sidebar (Reeder §6): titles, rows and Clear sit this far from the edges.
    private let inset: CGFloat = 14
    private let sectionGap: CGFloat = 14
    @AppStorage("downloadFolder") private var folderPath: String = Defaults.downloadFolder.path

    var body: some View {
        VStack(spacing: 0) {
            if manager.items.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle")
                        .font(.system(size: 26, weight: .light))
                        .foregroundStyle(Color.quiet)
                    Text("No downloads")
                        .font(.system(size: TypeScale.body, weight: .medium))
                        .foregroundStyle(Color.soft)
                    Text("Downloads and the queue show up here.")
                        .font(.system(size: TypeScale.small))
                        .foregroundStyle(Color.quiet)
                        .multilineTextAlignment(.center)
                }
                .padding(inset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // A plain stack rather than a List: the List's table re-measured every row the
                // first time the queue opened, which cost a few frames of the animation.
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if !manager.active.isEmpty {
                            header("Downloading")
                            rows(manager.active)
                        }
                        if !manager.queued.isEmpty {
                            header("Queue", count: manager.queued.count)
                                .padding(.top, manager.active.isEmpty ? 0 : sectionGap)
                            rows(manager.queued)
                        }
                        if !manager.done.isEmpty {
                            header("Finished") {
                                ClearButton { manager.clearFinished() }
                            }
                            .padding(.top, manager.active.isEmpty && manager.queued.isEmpty ? 0 : sectionGap)
                            rows(manager.done)
                        }
                    }
                    .padding(.vertical, 10)
                    .overlayScroller()
                }
            }
            // Full-width rule so it meets the video status bar's rule on the left and the window edge on the right.
            Hairline()
            HStack(spacing: 6) {
                Image(systemName: "folder")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.quiet)
                Text(FileManager.default.displayName(atPath: folderPath))
                    .font(.system(size: TypeScale.small))
                    .foregroundStyle(Color.soft)
                    .lineLimit(1).truncationMode(.middle)
                    .help(folderPath)
                Spacer()
                IconButton(symbol: "arrow.up.forward.app", size: 24, symbolSize: 11, label: "Open the download folder") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: folderPath))
                }
            }
            .padding(.leading, inset)
            .padding(.trailing, inset - 6)
            // As high as the page's status bar, so the two lines meet.
            .frame(height: StatusBarMetrics.height - 1)
        }
    }
}

/// "Clear": a light text button (§7). It can disappear under the mouse, so an AppKit tooltip.
private struct ClearButton: View {
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Text("Clear")
                .font(.system(size: TypeScale.small, weight: .medium))
                .foregroundStyle(hover ? Color.strong : Color.soft)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color.primary.opacity(hover ? 0.08 : 0)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
        .tip("Remove finished downloads from the list (the files stay)")
    }
}

extension QueueSidebar {
    /// A section title (§9): 15 semibold in `soft`, the count in 13 `quiet` with fixed digits.
    private func header(_ title: String, count: Int? = nil, @ViewBuilder trailing: () -> some View = { EmptyView() }) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title)
                .font(.system(size: TypeScale.large, weight: .semibold))
                .foregroundStyle(Color.soft)
            if let count {
                Text("\(count)")
                    .font(.system(size: TypeScale.body).monospacedDigit())
                    .foregroundStyle(Color.quiet)
            }
            Spacer()
            trailing()
        }
        .frame(height: 26)
        .padding(.leading, inset)
        .padding(.trailing, inset - 6)
    }

    private func rows(_ items: [DownloadItem]) -> some View {
        ForEach(items) { item in
            QueueRow(item: item)
                .padding(.horizontal, inset)
                .padding(.vertical, 4)
        }
    }
}

/// Stop, Pause and Play for the queue, in the queue's part of the top bar.
struct QueueControls: View {
    private var manager = DownloadManager.shared

    var body: some View {
        HStack(spacing: 4) {
            IconButton(symbol: "stop.fill", size: 30, symbolSize: 13,
                       label: "Stop the queue: the current download starts again from the beginning with Play") { manager.stop() }
                .disabled(!manager.canStop)
            IconButton(symbol: "pause.fill", size: 30, symbolSize: 13, label: "Pause the queue and its current download") { manager.pause() }
                .disabled(!manager.canPause)
            IconButton(symbol: "play.fill", size: 30, symbolSize: 13,
                       label: manager.queueState == .paused ? "Resume the queue" : "Start the queue: one download at a time") { manager.play() }
                .disabled(!manager.canPlay)
        }
        .fixedSize()
    }
}

struct QueueRow: View {
    let item: DownloadItem

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            AsyncImage(url: item.thumbnail) { img in
                img.resizable().scaledToFill()
            } placeholder: {
                Color.well
            }
            .frame(width: 52, height: 30)
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Color.edge, lineWidth: 1))

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .top, spacing: 4) {
                    Text(item.title)
                        .font(.system(size: TypeScale.body, weight: .medium))
                        .foregroundStyle(Color.strong)
                        .lineLimit(2)
                    Spacer(minLength: 2)
                    buttons
                }
                Text(item.detail)
                    .font(.system(size: TypeScale.small))
                    .foregroundStyle(Color.quiet)
                    .lineLimit(1)
                switch item.state {
                case .downloading, .converting:
                    NeutralProgressBar(value: item.fraction)
                        .opacity(item.isPaused ? 0.5 : 1)
                        .padding(.vertical, 3)
                case .processing, .waiting:
                    IndeterminateBar()
                        .padding(.vertical, 3)
                default:
                    EmptyView()
                }
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    if let (symbol, tone) = statusMark {
                        StatusDot(symbol: symbol, tone: tone, size: 14)
                            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4 }
                    }
                    Text(item.statusText)
                        .font(.system(size: TypeScale.small).monospacedDigit())
                        .foregroundStyle(Color.soft)
                        .lineLimit(3)
                        .textSelection(.enabled)
                }
            }
        }
        .padding(.vertical, 3)
        .contextMenu {
            if case .finished(let url) = item.state {
                Button("Open") { NSWorkspace.shared.open(url) }
                Button("Show in Finder") { DownloadManager.shared.reveal(url) }
            }
            if item.isDone { Button("Remove from List") { DownloadManager.shared.remove(item) } }
        }
        .onTapGesture(count: 2) {
            if case .finished(let url) = item.state { NSWorkspace.shared.open(url) }
        }
    }

    /// A small "cartoncino" sticker for the end states (§12), never coloured text.
    private var statusMark: (String, StatusTone)? {
        switch item.state {
        case .failed: ("exclamationmark", .danger)
        case .finished: ("checkmark", .positive)
        default: nil
        }
    }

    /// Small icon buttons: pause/resume and cancel while running, remove while queued,
    /// show in Finder when done, retry after a failure.
    @ViewBuilder private var buttons: some View {
        HStack(spacing: 2) {
            switch item.state {
            case .finished(let url):
                small("magnifyingglass", "Show in Finder") { DownloadManager.shared.reveal(url) }
            case .failed, .cancelled:
                small("arrow.clockwise", "Try again") { DownloadManager.shared.retry(item) }
                small("xmark", "Remove from the list") { DownloadManager.shared.remove(item) }
            case .queued:
                small("xmark", "Remove from the queue") { DownloadManager.shared.cancel(item) }
            default:
                small(item.isPaused ? "play.fill" : "pause.fill", item.isPaused ? "Resume" : "Pause") {
                    DownloadManager.shared.togglePause(item)
                }
                small("xmark", "Cancel") { DownloadManager.shared.cancel(item) }
            }
        }
    }

    private func small(_ symbol: String, _ help: String, action: @escaping () -> Void) -> some View {
        IconButton(symbol: symbol, size: 20, symbolSize: 9, weight: .bold, label: help, safeTip: true, action: action)
    }
}

/// A 3 pt bar for work without a percentage yet: a short `soft` segment that slides along the
/// primary 10 % track. Static with Reduce Motion.
struct IndeterminateBar: View {
    @State private var phase = false

    var body: some View {
        GeometryReader { g in
            let w = g.size.width * 0.28
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.10))
                Capsule().fill(Color.soft)
                    .frame(width: w)
                    .offset(x: phase ? g.size.width - w : 0)
            }
        }
        .frame(height: 3)
        .clipped()
        .onAppear {
            guard !Motion.reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { phase = true }
        }
    }
}

// MARK: - Tooltips

extension View {
    /// A tooltip for a view that can disappear under the mouse (a row's buttons, the progress ring,
    /// Clear). SwiftUI's own `.help` crashed then (its tooltip tracking read the removed view); an
    /// AppKit tooltip goes away with its view.
    func tip(_ text: String) -> some View {
        overlay(TooltipView(text: text).allowsHitTesting(false))
    }
}

private struct TooltipView: NSViewRepresentable {
    let text: String

    final class View: NSView {
        override func hitTest(_ point: NSPoint) -> NSView? { nil }   // clicks go to the button
    }

    func makeNSView(context: Context) -> View {
        let v = View()
        v.toolTip = text
        return v
    }

    func updateNSView(_ v: View, context: Context) {
        if v.toolTip != text { v.toolTip = text }
    }
}
