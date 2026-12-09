import SwiftUI

/// Search results and playlists: thumbnails straight on the page (no cards, Reeder §1), title and
/// channel under each. Grid as in §6: 196-280 pt columns, 22 pt apart, 26 between rows.
struct ResultsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(model.resultsTitle)
                    .font(.system(size: TypeScale.title, weight: .semibold))
                    .foregroundStyle(Color.strong)
                    .lineLimit(2)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 196, maximum: 280), spacing: 22, alignment: .top)],
                          alignment: .leading, spacing: 26) {
                    ForEach(model.results) { r in
                        ResultCard(result: r)
                    }
                }
                if model.canLoadMore {
                    HStack {
                        Spacer()
                        RaisedButton(title: "Show More Results") { model.loadMore() }
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 22)
            .padding(.bottom, 40)
            .overlayScroller()
        }
    }
}

struct ResultCard: View {
    @Environment(AppModel.self) private var model
    let result: SearchResult
    @State private var hover = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        VStack(alignment: .leading, spacing: 8) {
            // Photo (§10): corners 10, 1 pt edge, the shadow drawn by a shape behind; primary 4 %
            // while it loads, a quiet symbol when there is none; it fades in.
            Color.well
                .aspectRatio(16 / 9, contentMode: .fit)
                .overlay {
                    AsyncImage(url: result.thumbnail, transaction: Transaction(animation: Motion.anim(Motion.standard))) { phase in
                        if let img = phase.image {
                            img.resizable().scaledToFill().transition(.opacity)
                        } else if phase.error != nil || result.thumbnail == nil {
                            Image(systemName: model.platform.prefersAudio ? "music.note" : "photo")
                                .font(.system(size: 20))
                                .foregroundStyle(Color.quiet)
                        }
                    }
                }
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.edge, lineWidth: 1))
                .background(shape.fill(Color.page).shadow(color: Color.shadow, radius: 1.5, y: 1))
                // Over the picture, light tokens (§11): the duration in the corner, play on hover.
                .overlay(alignment: .bottomTrailing) {
                    if result.isLive {
                        StatusPill(text: "LIVE", tone: .danger).padding(7)
                    } else if let d = Fmt.duration(result.duration) {
                        Text(d)
                            .font(.system(size: TypeScale.micro, weight: .semibold).monospacedDigit())
                            .foregroundStyle(tokenInk)
                            .padding(.horizontal, 7).frame(height: 18)
                            .token(Capsule())
                            .padding(7)
                    }
                }
                .overlay {
                    Image(systemName: "play.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(tokenInk)
                        .frame(width: 24, height: 24)
                        .token(Circle())
                        .opacity(hover ? 1 : 0)
                }

            Text(result.title)
                .font(.system(size: TypeScale.body, weight: .medium))
                .foregroundStyle(Color.strong)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Text([result.channel, Fmt.views(result.views)].compactMap { $0 }.joined(separator: " · "))
                .font(.system(size: TypeScale.small))
                .foregroundStyle(Color.quiet)
                .lineLimit(1)
        }
        .contentShape(Rectangle())
        .onHover { h in withAnimation(Motion.hover) { hover = h } }
        .onTapGesture { model.open(result) }
        .help(result.title)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { model.open(result) }
    }
}
