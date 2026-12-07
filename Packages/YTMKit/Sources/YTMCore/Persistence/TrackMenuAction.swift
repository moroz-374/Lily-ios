/// Stable identifiers for track menu visibility in Settings.
public enum TrackMenuAction: String, CaseIterable, Codable, Hashable, Sendable {
    case play
    case playNext
    case addToQueue
    case goToArtist
    case select
    case startRadio
    case removeFile
    case download
    case removeDownload
    case markListened
    case like
    case dislike
    case removeRating
    case saveToPlaylist
    case pinToLibrary
    case removeFromPlaylist
    case deleteUpload
    case removeFromHistory
    case goToAlbum
    case goToPodcast
    case songCredits
    case otherVersions
    case copyLink
    case share
    case blockArtist
    case blockSong
    case saveToLibrary
}
