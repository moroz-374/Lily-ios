import Foundation

/// The signed-in Home feed (`FEmusic_home`).
enum HomeFeed {
    /// Requests made for one page of the feed before giving up.
    static let attempts = 4
    /// Pages fetched at most after the first; the whole feed is five or six.
    static let continuations = 8
    static let listLimit = 10
    /// The web feed's Listen again, which YouTube's phone apps show as Speed dial.
    private static let speedDialId = "FEmusic_listen_again"
    static let speedDialTitle = "Speed dial"
    /// For when the title leads nowhere; the feed is always in English (`InnerTube.language`).
    private static let speedDialTitles: Set<String> = ["Listen again", speedDialTitle]
    private static let songMixesTitle = "Song mixes"
    /// Song mixes' older name
    private static let quickPicksTitle = "Quick picks"
    private static let mixedForYouTitle = "Mixed for you"
    /// Home's title for a shelf by where its More leads
    private static let titlesByMore = [speedDialId: speedDialTitle, "FEmusic_mixed_for_you": mixedForYouTitle]
    /// The shelves Home shows, in this order: those made from the account's own listening.
    static let shelfOrder = [
        speedDialTitle, songMixesTitle, "Forgotten favorites", "Trending songs for you", mixedForYouTitle,
        "Fresh finds, old favorites",
    ]
    /// Of `shelfOrder`, the song lists; the rest are carousels, but Speed dial.
    static let songShelves: Set = [songMixesTitle, "Trending songs for you"]
    /// The latest plays mixed into YouTube's Speed dial, which seldom has them, one after every `recentEvery` of its
    /// own picks, so they never lead it.
    static let recentPlays = 5
    static let recentEvery = 3
    private static let shelfKinds: Set<String> = [
        "musicCarouselShelfRenderer", "musicImmersiveCarouselShelfRenderer", "musicShelfRenderer", "gridRenderer",
    ]

    /// YouTube refuses a share of signed-in feed requests in bursts with "400: invalid argument", then answers the
    /// same request a moment later.
    static func isRefusal(_ error: any Error) -> Bool {
        (error as? YTMError)?.status == 400
    }

    static func retryDelay(after attempt: Int) -> Duration {
        .milliseconds(300 * attempt)
    }

    /// Whether a failed Home is asked again rather than given up for the saved feed: a dropped connection or an odd
    /// answer, while under `attempts` and 20 seconds, as a timeout's own retries can take most of a minute.
    static func asksAgain(after error: any Error, attempt: Int, elapsed: Duration) -> Bool {
        guard let error = error as? YTMError, [.network, .parse].contains(error.kind) else { return false }
        return attempt < attempts && elapsed < .seconds(20)
    }

    /// A page's shelves and the next page's token.
    typealias Shelves = (sections: [Section], next: String?)
    /// Shelves read from one or more pages, and how many.
    typealias Pages = (sections: [Section], next: String?, pages: Int)

    static func firstPage(_ response: JSON) throws -> Shelves {
        let list = response["contents", "singleColumnBrowseResultsRenderer", "tabs"][0]["tabRenderer", "content", "sectionListRenderer"]
        guard list.exists else { throw YTMError(.parse, String(localized: "YouTube sent Home in a shape the app doesn't know.")) }
        return (shelves(list), Renderers.continuation(list))
    }

    static func nextPage(_ response: JSON) -> Shelves {
        let list = response["continuationContents", "sectionListContinuation"]
        return (shelves(list), Renderers.continuation(list))
    }

    /// Other shelves (the taste picker, banners) are skipped.
    private static func shelves(_ list: JSON) -> [Section] {
        let context = ItemContext(subtitles: .asShown, musicVideosOnly: true)
        return list["contents"].array.compactMap { wrapped -> Section? in
            guard let kind = wrapped.onlyValue?.key, shelfKinds.contains(kind) else { return nil }
            switch Renderers.section(wrapped, context: context) {
            case .tracks(var shelf)?:
                shelf.tracks = Array(shelf.tracks.prefix(listLimit))
                // A known list keeps its title, Trending can be a copy of Song mixes
                if !shelfOrder.contains(shelf.title), isSongMixes(wrapped) { shelf.title = songMixesTitle }
                return withKnownTitle(.tracks(shelf))
            case let section?:
                return withKnownTitle(section)
            case nil:
                return nil
            }
        }
    }

    /// By its songs starting their own radio, whatever YouTube calls it
    private static func isSongMixes(_ wrapped: JSON) -> Bool {
        let row = wrapped.onlyValue?.value["contents"][0]["musicResponsiveListItemRenderer"] ?? .missing
        let title = Renderers.columnText(row["flexColumns"][0]).runs.first ?? .missing
        return title["navigationEndpoint", "watchEndpoint", "playlistId"].string?.hasPrefix("RDAMVM") == true
    }

    /// Shelves under Home's titles, whatever YouTube calls them
    private static func withKnownTitle(_ section: Section) -> Section {
        if case .tracks(var shelf) = section, shelf.title == quickPicksTitle {
            shelf.title = songMixesTitle
            return .tracks(shelf)
        }
        guard case .cards(var shelf) = section, !shelf.cards.isEmpty else { return section }
        if case .browse(let id, _)? = shelf.more, let title = titlesByMore[id] { shelf.title = title }
        if speedDialTitles.contains(shelf.title) {
            shelf.title = speedDialTitle
            shelf.layout = .speedDial
        }
        return .cards(shelf)
    }

    /// YouTube reorders shelves each load, so each in `shelfOrder` waits for those above it and Home never moves, once `done`
    /// only they are kept, or the whole feed if none came, and another song list stands in for a missing Song mixes
    static func release(_ held: inout [Section], after shown: [Section], done: Bool) -> [Section] {
        var out: [Section] = []
        if done, shown.isEmpty, !held.contains(where: { shelfOrder.contains($0.title) }) {
            out = held
            held = []
        }
        for title in shelfOrder {
            guard !(shown + out).contains(where: { $0.title == title }) else { continue }
            if let index = held.firstIndex(where: { $0.title == title })
                ?? (done && title == songMixesTitle ? held.firstIndex(where: isUnknownSongs) : nil) {
                out.append(held.remove(at: index))
            } else if !done {
                break
            }
        }
        if done { held = [] }
        return out.map { section in
            guard case .tracks(var shelf) = section else { return section }
            shelf.mode = .radio
            return .tracks(shelf)
        }
    }

    private static func isUnknownSongs(_ section: Section) -> Bool {
        if case .tracks = section { !shelfOrder.contains(section.title) } else { false }
    }

    /// Whether every shelf Home shows has arrived, after which nothing later in the feed can show.
    static func isComplete(_ sections: [Section]) -> Bool {
        shelfOrder.allSatisfy { title in sections.contains { $0.title == title } }
    }

    /// A whole feed, such as the saved one, as `release` shows it; one saved by an earlier version has Listen again
    /// and Quick picks under those names.
    static func arranged(_ sections: [Section]) -> [Section] {
        var held = sections.map(withKnownTitle)
        return release(&held, after: [], done: true)
    }

    /// Keeps the feed's Speed dial, interleaves recent plays, then adds more local and account songs in source order.
    static func addingRecent(_ sections: [Section], recent: [Track], additional: [Track] = []) -> [Section] {
        var sections = sections
        let index = sections.firstIndex { if case .cards(let s) = $0 { s.layout == .speedDial } else { false } }
        var shelf = CardSection(title: speedDialTitle, cards: [], layout: .speedDial)
        if let index, case .cards(let existing) = sections[index] { shelf = existing }

        var seenTracks: Set<String> = []
        shelf.cards.removeAll { card in
            guard let track = card.track else { return false }
            return !seenTracks.insert(track.id).inserted
        }
        let fresh = recent.filter { seenTracks.insert($0.id).inserted }
        let slots = stride(from: recentEvery, to: shelf.cards.count, by: recentEvery + 1).prefix(recentPlays)
        let interleaved = Array(zip(slots, fresh))
        for (slot, track) in interleaved { shelf.cards.insert(Card(song: track), at: slot) }
        shelf.cards += fresh.dropFirst(interleaved.count).map(Card.init(song:))

        for (offset, section) in sections.enumerated() where offset != index {
            let tracks: [Track]
            switch section {
            case .tracks(let list): tracks = list.tracks
            case .cards(let list): tracks = list.cards.compactMap(\.track)
            }
            shelf.cards += tracks.filter { !$0.isEpisode && seenTracks.insert($0.id).inserted }.map(Card.init(song:))
        }
        shelf.cards += additional.filter { seenTracks.insert($0.id).inserted }.map(Card.init(song:))

        if let index {
            sections[index] = .cards(shelf)
        } else if !shelf.cards.isEmpty {
            sections.insert(.cards(shelf), at: 0)
        }
        return sections
    }

    /// YouTube can send Trending songs for you as a copy of Song mixes, so a track list drops songs an earlier one
    /// has, and goes if none are left.
    static func withoutRepeats(_ sections: [Section]) -> [Section] {
        var seen: Set<String> = []
        return sections.compactMap { section in
            guard case .tracks(var shelf) = section else { return section }
            shelf.tracks.removeAll { seen.contains($0.id) }
            seen.formUnion(shelf.tracks.map(\.id))
            return shelf.tracks.isEmpty ? nil : .tracks(shelf)
        }
    }
}

extension Page {
    /// Applied as Home shows rather than as it loads, so a Home from the cache or the disk has what played since too,
    /// and repeats no list's songs.
    public func withRecentPlays(_ recent: [Track], additional: [Track] = []) -> Page {
        let shown = HomeFeed.addingRecent(HomeFeed.withoutRepeats(sections), recent: recent, additional: additional)
        return Page(header: header, sections: shown, more: more)
    }
}
