import SwiftUI
import YTMCore

extension TrackMenuAction {
    var settingLabel: LocalizedStringResource {
        switch self {
        case .play: "Play"
        case .playNext: "Play next"
        case .addToQueue: "Add to queue"
        case .goToArtist: "Go to artist"
        case .select: "Select"
        case .startRadio: "Start radio"
        case .removeFile: "Remove file"
        case .download: "Download"
        case .removeDownload: "Remove download"
        case .markListened: "Mark as listened"
        case .like: "Like"
        case .dislike: "Dislike"
        case .removeRating: "Remove rating"
        case .saveToPlaylist: "Save to playlist"
        case .pinToLibrary: "Pin to library"
        case .removeFromPlaylist: "Remove from playlist"
        case .deleteUpload: "Delete from uploads"
        case .removeFromHistory: "Remove from history"
        case .goToAlbum: "Go to album"
        case .goToPodcast: "Go to podcast"
        case .songCredits: "View song credits"
        case .otherVersions: "Other versions"
        case .copyLink: "Copy link"
        case .share: "Share"
        case .blockArtist: "Block artist"
        case .blockSong: "Block song"
        case .saveToLibrary: "Save to library"
        }
    }
}

struct TrackMenu: View {
    let track: Track

    @Environment(AppModel.self) private var app

    var body: some View {
        let hidden = app.settings.value.hiddenTrackMenuActions
        QueueMenuActions(track: track, shortcuts: true)
        QueueMenuActions(track: track, shortcuts: false)
        if !hidden.contains(.goToArtist) { ArtistNavigationItem(track: track) }
        if !hidden.contains(.select) { SelectItem(track: track) }
        if !hidden.contains(.startRadio), track.seedsRadio {
            Button("Start radio") { app.player.startRadio(from: track) }
        }
        TrackDownloadItem(track: track, hiddenActions: hidden)
        if !hidden.contains(.markListened) { ListenedItem(episode: track) }

        Section {
            TrackLibraryMenu(track: track, hiddenActions: hidden)
            if !hidden.contains(.removeFromHistory) { HistoryItem(track: track) }
        }

        Section {
            TrackLinks(track: track, hiddenActions: hidden)
        }
    }
}

/// Reuse the same visibility choices and player commands in the shortcut and text rows.
private struct QueueMenuActions: View {
    let track: Track
    let shortcuts: Bool

    @Environment(AppModel.self) private var app

    var body: some View {
        if shortcuts {
            let settings = app.settings.value
            if settings.showsTrackMenuQueueShortcuts,
               !settings.hiddenTrackMenuActions.isSuperset(of: [.playNext, .addToQueue]) {
                Section { ControlGroup { actions } }
            }
        } else {
            actions
        }
    }

    @ViewBuilder private var actions: some View {
        let hidden = app.settings.value.hiddenTrackMenuActions
        if !hidden.contains(.playNext) {
            item(.playNext, image: "text.line.first.and.arrowtriangle.forward") { app.player.playNext([track]) }
        }
        if !hidden.contains(.addToQueue) {
            item(.addToQueue, image: "text.badge.plus") { app.player.addToQueue([track]) }
        }
    }

    private func item(_ option: TrackMenuAction, image: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if shortcuts {
                Label { Text(plain: option.settingLabel) } icon: { Image(systemName: image) }
            } else {
                Text(plain: option.settingLabel)
            }
        }
    }
}

/// An episode's show, in place of an artist and album
struct PodcastLink: View {
    let episode: Track

    @Environment(AppModel.self) private var app

    var body: some View {
        Button("Go to podcast") { if let show = episode.showId { app.open(.podcast(show)) } }
            .disabled(episode.showId == nil)
    }
}

/// Shared by track lists, cards and the queue.
struct ArtistNavigationItem: View {
    let track: Track
    @Environment(AppModel.self) private var app

    var body: some View {
        if !track.isEpisode {
            if track.firstArtistId != nil {
                Button("Go to artist") { app.openArtist(of: track) }
            } else if let artist = track.artists.first, !artist.name.isEmpty {
                Button("Find artist") {
                    app.sheet = nil
                    app.tab = .search
                    app.navigation(for: .search).routes.removeAll()
                    app.requestedSearch = artist.name
                }
            }
        }
    }
}

struct TrackLinks: View {
    let track: Track
    let hiddenActions: Set<TrackMenuAction>

    @Environment(AppModel.self) private var app

    var body: some View {
        if track.isEpisode {
            if !hiddenActions.contains(.goToPodcast) { PodcastLink(episode: track) }
        } else if !hiddenActions.contains(.goToAlbum) {
            Button("Go to album") { app.openAlbum(of: track) }
                .disabled(track.album == nil)
        }
        SongInfoItems(track: track, hiddenActions: hiddenActions)
        LinkItems(link: track.link, title: track.title, hiddenActions: hiddenActions)
        if !hiddenActions.contains(.blockArtist), let artist = track.artists.first { BlockItem(artist: artist) }
        if !hiddenActions.contains(.blockSong) { BlockSongItem(track: track) }
    }
}

struct TrackLibraryMenu: View {
    let track: Track
    var hiddenActions: Set<TrackMenuAction> = []

    @Environment(AppModel.self) private var app
    @Environment(\.ownPlaylist) private var ownPlaylist
    @Environment(\.localPlaylist) private var localPlaylist

    var body: some View {
        if app.isSignedIn {
            let rating = app.rating(of: track)
            if !hiddenActions.contains(.like) {
                Button(rating == .like ? "Remove from liked songs" : "Like") { app.rate(track, .like) }
            }
            if !hiddenActions.contains(.dislike) {
                Button(rating == .dislike ? "Remove dislike" : "Dislike") { app.rate(track, .dislike) }
            }
            // Unknown for any but the playing song, so offered to clear.
            if !hiddenActions.contains(.removeRating), !app.isPlaying(track) {
                Button("Remove rating") { app.rate(track, .none) }
            }
        }
        // Signed out, to the phone's own playlists
        if !hiddenActions.contains(.saveToPlaylist) {
            Button("Save to playlist") { app.addToPlaylist(track) }
        }
        if app.isSignedIn {
            if !hiddenActions.contains(.pinToLibrary) { PinItem(card: Card(song: track)) }
            if !hiddenActions.contains(.removeFromPlaylist), let ownPlaylist {
                Button("Remove from playlist") { app.removeFromPlaylist(track, in: ownPlaylist) }
            }
            if !hiddenActions.contains(.deleteUpload) { DeleteUploadItem(track: track) }
        }
        if !hiddenActions.contains(.removeFromPlaylist), let localPlaylist {
            Button("Remove from playlist") { app.removeLocally([track], from: localPlaylist) }
        }
    }
}

struct CardMenu: View {
    let card: Card

    @Environment(AppModel.self) private var app

    var body: some View {
        let track = card.track
        let hidden: Set<TrackMenuAction> = track == nil ? [] : app.settings.value.hiddenTrackMenuActions
        if card.kind != .genre {
            if let track { QueueMenuActions(track: track, shortcuts: true) }
            if !hidden.contains(.play) { Button("Play") { app.play(card) } }
            if let track {
                QueueMenuActions(track: track, shortcuts: false)
                if !hidden.contains(.goToArtist) { ArtistNavigationItem(track: track) }
            }
            if !hidden.contains(.startRadio), card.seedsRadio {
                Button("Start radio") { app.startRadio(from: card) }
            }
            if !hidden.contains(.pinToLibrary) { PinItem(card: card) }
            FolderItem(card: card)
            if !hidden.contains(.saveToLibrary), !app.isSignedIn, card.savesLocally {
                Button(app.locals.library.isSaved(card) ? "Remove from library" : "Save to library") { app.toggleSavedLocally(card) }
            }
        }
        CardDownloadItem(card: card, hiddenActions: hidden)
        if let track {
            if !hidden.contains(.markListened) { ListenedItem(episode: track) }
            if !hidden.contains(.saveToPlaylist) { Button("Save to playlist") { app.addToPlaylist(track) } }
            SongInfoItems(track: track, hiddenActions: hidden)
        }
        if let link = card.link {
            LinkItems(link: link, title: card.title, hiddenActions: hidden)
        }
        if !hidden.contains(.blockArtist), let artist = card.artist ?? track?.artists.first {
            BlockItem(artist: artist)
        }
        if !hidden.contains(.blockSong), let track { BlockSongItem(track: track) }
    }
}

struct LinkItems: View {
    let link: String
    /// Given so the share sheet needn't fetch the page for its title.
    let title: String
    var hiddenActions: Set<TrackMenuAction> = []

    @Environment(AppModel.self) private var app

    var body: some View {
        if !hiddenActions.contains(.copyLink) { Button("Copy link") { app.copyLink(link) } }
        if !hiddenActions.contains(.share) { Button("Share") { app.share(link, title: title) } }
    }
}

/// Needs no sign-in, as blocks are kept on the phone.
struct BlockItem: View {
    let artist: ArtistRef

    @Environment(AppModel.self) private var app

    var body: some View {
        Button(app.blockTitle(artist)) { app.toggleBlock(artist) }
    }
}

/// Uploads are the account's own and episodes have no takes, videos never have credits either
struct SongInfoItems: View {
    let track: Track
    var hiddenActions: Set<TrackMenuAction> = []

    @Environment(AppModel.self) private var app

    var body: some View {
        if !track.isEpisode, !track.isUpload {
            if !hiddenActions.contains(.songCredits), !track.isVideo {
                Button("View song credits") { app.showCredits(of: track) }
            }
            if !hiddenActions.contains(.otherVersions) { Button("Other versions") { app.showVersions(of: track) } }
        }
    }
}

/// Not interested, kept on the phone too, episodes left out
struct BlockSongItem: View {
    let track: Track

    @Environment(AppModel.self) private var app

    var body: some View {
        if !track.isEpisode {
            Button(app.isBlocked(song: track) ? "Unblock song" : "Block song") { app.toggleBlock(song: track) }
        }
    }
}

struct PinItem: View {
    let card: Card

    @Environment(AppModel.self) private var app

    var body: some View {
        if app.canPin {
            Button(app.pinTitle(card)) { app.togglePin(card) }
        }
    }
}

/// Folders group playlists alone, as Spotify's do
struct FolderItem: View {
    let card: Card

    @Environment(AppModel.self) private var app

    var body: some View {
        if card.kind == .playlist, app.canPin {
            Button("Move to folder") { app.sheet = .moveToFolder(card) }
        }
    }
}
