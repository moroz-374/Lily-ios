import ActivityKit
import SwiftUI
import WidgetKit

struct LyricActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LyricActivity.self) { context in
            ActivityContentView(
                state: context.state, stale: context.isStale, showsShortcut: context.state.lockScreenShortcut
            )
            .activityBackgroundTint(context.state.lyricsEnabled ? nil : .clear)
            .widgetURL(context.state.lockScreenShortcut ? LyricActivity.playerURL : nil)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    ActivityContentView(
                        state: context.state, stale: context.isStale, showsShortcut: context.state.islandShortcut
                    )
                }
            } compactLeading: {
                if context.state.islandShortcut {
                    openGlyph
                } else if context.state.lyricsEnabled {
                    Image(systemName: "music.note").accessibilityHidden(true)
                }
            } compactTrailing: {
                if context.state.lyricsEnabled {
                    Image(systemName: "quote.bubble").accessibilityHidden(true)
                }
            } minimal: {
                if context.state.islandShortcut {
                    openGlyph
                } else if context.state.lyricsEnabled {
                    Image(systemName: "music.note").accessibilityLabel(Text("Lyrics"))
                }
            }
            .widgetURL(context.state.islandShortcut ? LyricActivity.playerURL : nil)
        }
    }

    private var openGlyph: some View {
        Image(systemName: "arrow.up.right.square")
            .accessibilityLabel(Text("Open Lily"))
    }
}

private struct ActivityContentView: View {
    let state: LyricActivity.ContentState
    let stale: Bool
    let showsShortcut: Bool

    var body: some View {
        if state.lyricsEnabled || showsShortcut {
            VStack(spacing: 8) {
                if state.lyricsEnabled {
                    VStack(spacing: 1) {
                        Text(state.title).font(.subheadline.weight(.semibold))
                        Text(state.artist).font(.caption).foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    if let line = state.line, !stale {
                        Text(line).font(.title3.weight(.bold)).lineLimit(2).contentTransition(.opacity)
                    }
                }
                if showsShortcut, let url = LyricActivity.playerURL {
                    Link(destination: url) {
                        Label("Open Lily", systemImage: "arrow.up.right.square")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .frame(minHeight: 44)
                            .contentShape(Capsule())
                            .glassEffect(.regular, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12)
            .padding(.vertical, state.lyricsEnabled ? 12 : 4)
        }
    }
}
