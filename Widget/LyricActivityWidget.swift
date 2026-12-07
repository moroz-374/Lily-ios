import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct LyricActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LyricActivity.self) { context in
            SungLine(state: context.state, stale: context.isStale).padding().widgetURL(LyricActivity.playerURL)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    SungLine(state: context.state, stale: context.isStale)
                }
            } compactLeading: {
                Image(systemName: "music.note").accessibilityHidden(true)
            } compactTrailing: {
                Image(systemName: context.state.showsControls == true ? (context.state.isPlaying == true ? "waveform" : "pause.fill") : "quote.bubble").accessibilityHidden(true)
            } minimal: {
                Image(systemName: "music.note").accessibilityLabel(context.state.showsControls == true ? Text("Open Lily") : Text("Lyrics"))
            }
            .widgetURL(LyricActivity.playerURL)
        }
    }
}

/// Stale once the app has missed a line, so a wrong one never stays up
private struct SungLine: View {
    let state: LyricActivity.ContentState
    let stale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text(state.title).font(.subheadline.weight(.semibold))
                Text(state.artist).font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            let line = stale ? nil : state.line
            if let line {
                Text(line).font(.title3.weight(.bold)).lineLimit(2).contentTransition(.opacity)
            } else if state.showsControls != true {
                Text("♪").font(.title3.weight(.bold)).accessibilityHidden(true)
            }
            if state.showsControls == true {
                if !stale, let start = state.start, let end = state.end, end > start {
                    if let paused = state.paused {
                        ProgressView(value: min(max(paused.timeIntervalSince(start), 0), end.timeIntervalSince(start)), total: end.timeIntervalSince(start))
                    } else {
                        ProgressView(timerInterval: start...end, countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                    }
                }
                if state.isBuffering == true, !stale { Text("Buffering…").font(.caption).foregroundStyle(.secondary) }
                HStack(spacing: 24) {
                    Button(intent: PreviousSongIntent()) { Label("Previous song", systemImage: "backward.fill") }
                    Button(intent: PlayPauseIntent()) { Label("Play or Pause", systemImage: state.isPlaying == true ? "pause.fill" : "play.fill") }
                    Button(intent: NextSongIntent()) { Label("Next song", systemImage: "forward.fill") }
                    if let url = LyricActivity.playerURL { Link(destination: url) { Label("Open Lily", systemImage: "arrow.up.right.square") } }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .font(.title3)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
