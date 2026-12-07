import ActivityKit
import Foundation

/// The Live Activity showing the line being sung, updated by the app once a line
nonisolated struct LyricActivity: ActivityAttributes {
    static let playerURL = URL(string: "lily-custom-player://now-playing")

    nonisolated struct ContentState: Codable, Hashable, Sendable {
        var title: String
        var artist: String
        /// Nil before the first line, in a break, or without timed lyrics
        var line: String?
        // Optional additions keep existing activities decodable after an update.
        var showsControls: Bool? = nil
        var isPlaying: Bool? = nil
        var isBuffering: Bool? = nil
        var start: Date? = nil
        var end: Date? = nil
        var paused: Date? = nil
    }
}
