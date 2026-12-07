import ActivityKit
import Foundation

/// The Live Activity for synced lyrics and the shortcut into Now Playing
nonisolated struct LyricActivity: ActivityAttributes {
    static let playerURL = URL(string: "lily-custom-player://now-playing")

    nonisolated struct ContentState: Codable, Hashable, Sendable {
        var title: String
        var artist: String
        /// Nil before the first line, in a break, or without timed lyrics
        var line: String?
        // Optional fields keep activities from earlier versions decodable.
        var showsLyrics: Bool? = nil
        var showsLockScreenShortcut: Bool? = nil
        var showsIslandShortcut: Bool? = nil
        // The 1.0.8 switch enabled a player on both surfaces.
        var showsControls: Bool? = nil

        var lyricsEnabled: Bool { showsLyrics ?? (line != nil || showsControls != true) }
        var lockScreenShortcut: Bool { showsLockScreenShortcut ?? (showsControls == true) }
        var islandShortcut: Bool { showsIslandShortcut ?? (showsControls == true) }
    }
}
