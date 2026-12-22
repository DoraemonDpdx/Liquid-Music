import Foundation

/// Turns Innertube renderers into models. Pure functions, so they can be tested against saved responses.
enum Parser {
    // MARK: Pages

    static func page(_ json: JSON) -> BrowsePage {
        let contents = json["contents"]
        let twoColumn = contents["twoColumnBrowseResultsRenderer"]
        let searchTabs = contents["tabbedSearchResultsRenderer"]["tabs"].array
        let tab = searchTabs.first { $0["tabRenderer"]["selected"].bool == true } ?? searchTabs.first
            ?? (twoColumn.exists ? twoColumn : contents["singleColumnBrowseResultsRenderer"])["tabs"][0]

        let lists = [
            tab["tabRenderer"]["content"]["sectionListRenderer"],
            twoColumn["secondaryContents"]["sectionListRenderer"],
            contents["sectionListRenderer"],
        ].filter(\.exists)

        let sections = lists.flatMap { $0["contents"].array }
        let header = sections.lazy.compactMap(responsiveHeader).first ?? topHeader(json["header"])
        var page = BrowsePage(
            header: header,
            shelves: shelves(sections),
            continuation: lists.lazy.compactMap { continuation($0) }.first,
            chips: lists.first.map(chips) ?? []
        )
        for mutation in json["frameworkUpdates"]["entityBatchUpdate"]["mutations"].array {
            let choice = mutation["payload"]["musicFormBooleanChoice"]
            guard let code = choice["opaqueToken"].string else { continue }
            page.countries.append(code)
            if choice["selected"].bool == true { page.country = code }
        }
        if let header { page.inheritFromHeader(header) }
        return page
    }

    /// Search results have a row like this too, but its chips search instead of browsing.
    private static func chips(_ list: JSON) -> [PageChip] {
        let header = list["header"]
        let aligned = header["musicSideAlignedItemRenderer"]["startItems"].array.lazy.map { $0["chipCloudRenderer"] }.first(where: \.exists)
        return (aligned ?? header["chipCloudRenderer"])["chips"].array.compactMap { chip in
            let body = chip["chipCloudChipRenderer"]
            guard let title = body["text"].text, let endpoint = browse(body["navigationEndpoint"]) else { return nil }
            return PageChip(title: title, endpoint: endpoint, isSelected: body["isSelected"].bool ?? false)
        }
    }

    static func pageContinuation(_ json: JSON) -> BrowsePage {
        let list = json["continuationContents"]["sectionListContinuation"]
        return BrowsePage(shelves: shelves(list["contents"].array), continuation: continuation(list))
    }

    static func shelfContinuation(_ json: JSON) -> ShelfContinuation {
        let contents = json["continuationContents"]
        for key in ["musicShelfContinuation", "musicPlaylistShelfContinuation", "gridContinuation"] {
            let body = contents[key]
            guard body.exists else { continue }
            let rows = body["contents"].array + body["items"].array
            return ShelfContinuation(items: rows.compactMap(item), continuation: continuation(body))
        }
        let appended = json["onResponseReceivedActions"][0]["appendContinuationItemsAction"]["continuationItems"].array
        return ShelfContinuation(items: appended.compactMap(item), continuation: trailingToken(appended))
    }

    // MARK: Shelves

    static func shelves(_ sections: [JSON]) -> [Shelf] {
        var result: [Shelf] = []
        for (index, section) in sections.enumerated() {
            guard let (name, body) = section.renderer else { continue }
            let id = "\(index)-\(name)"
            switch name {
            case "musicCarouselShelfRenderer":
                let header = body["header"]["musicCarouselShelfBasicHeaderRenderer"]
                let items = body["contents"].array.compactMap(item)
                append(Shelf(
                    id: id, title: header["title"].text, strapline: header["strapline"].text,
                    layout: .carousel, items: items,
                    more: browse(header["moreContentButton"]["buttonRenderer"]["navigationEndpoint"])
                        ?? browse(header["title"]["runs"][0]["navigationEndpoint"]),
                    continuation: nil
                ))
            case "musicShelfRenderer", "musicPlaylistShelfRenderer":
                let rows = body["contents"].array
                append(Shelf(
                    id: id, title: body["title"].text, strapline: nil,
                    layout: .list, items: rows.compactMap(item),
                    more: browse(body["bottomEndpoint"]) ?? browse(body["title"]["runs"][0]["navigationEndpoint"]),
                    continuation: continuation(body) ?? trailingToken(rows)
                ))
            case "gridRenderer":
                append(Shelf(
                    id: id, title: body["header"]["gridHeaderRenderer"]["title"].text, strapline: nil,
                    layout: .grid, items: body["items"].array.compactMap(item), more: nil,
                    continuation: continuation(body)
                ))
            case "musicCardShelfRenderer":
                append(topResult(body, id: id))
            case "itemSectionRenderer":
                // The library may wrap whole shelves in one.
                let nested = shelves(body["contents"].array)
                if !nested.isEmpty {
                    nested.enumerated().forEach { append($1.with(id: "\(id)-\($0)")) }
                    continue
                }
                // Mixed search results arrive as one section per row. Read them as a single list.
                let items = body["contents"].array.compactMap(item)
                if let last = result.indices.last, result[last].id.hasSuffix(name) {
                    result[last].items += items
                } else {
                    append(Shelf(id: id, title: nil, strapline: nil, layout: .list, items: items, more: nil, continuation: nil))
                }
            default:
                continue
            }
        }
        return result

        func append(_ shelf: Shelf) {
            if !shelf.items.isEmpty { result.append(shelf) }
        }
    }

    private static func topResult(_ body: JSON, id: String) -> Shelf {
        let title = body["title"].text ?? ""
        let endpoint = body["title"]["runs"][0]["navigationEndpoint"]
        let byline = Byline(body["subtitle"]["runs"].array)
        let art = artwork(body["thumbnail"])
        var items: [ShelfItem] = []
        if let videoID = endpoint["watchEndpoint"]["videoId"].string {
            items.append(.track(Track(
                videoID: videoID, title: title, artists: byline.artists, album: byline.album,
                duration: byline.duration, artwork: art, isExplicit: isExplicit(body["subtitleBadges"]),
                playCount: byline.playCount, kind: byline.kind
            )))
        } else if let target = browse(endpoint) {
            items.append(.card(Card(
                title: title, subtitle: body["subtitle"].text, artwork: art, endpoint: target,
                playlistID: playlistID(in: body["thumbnailOverlay"]) ?? playlistID(in: body["buttons"]),
                shuffleID: station(body["buttons"], icon: "MUSIC_SHUFFLE"), mixID: station(body["buttons"], icon: "MIX")
            )))
            // Rows under an artist leave out that artist's name.
            let owner = target.kind == .artist ? [LinkedText(text: title, endpoint: target)] : []
            items += body["contents"].array.compactMap(item).map { entry in
                guard case .track(var track) = entry, track.artists.isEmpty else { return entry }
                track.artists = owner
                return .track(track)
            }
            return Shelf(id: id, title: "Top result", strapline: nil, layout: .topResult, items: items, more: nil, continuation: nil)
        }
        items += body["contents"].array.compactMap(item)
        return Shelf(id: id, title: "Top result", strapline: nil, layout: .topResult, items: items, more: nil, continuation: nil)
    }

    private static func station(_ buttons: JSON, icon: String) -> String? {
        buttons.array.lazy.map { $0["buttonRenderer"] }.first { $0["icon"]["iconType"].string == icon }?["command"]["watchPlaylistEndpoint"]["playlistId"].string
    }

    // MARK: Items

    static func item(_ json: JSON) -> ShelfItem? {
        guard let (name, body) = json.renderer else { return nil }
        return switch name {
        case "musicResponsiveListItemRenderer": row(body)
        case "musicTwoRowItemRenderer": tile(body)
        case "musicMultiRowListItemRenderer": episode(body)
        case "musicNavigationButtonRenderer": mood(body)
        default: nil
        }
    }

    private static func row(_ body: JSON) -> ShelfItem? {
        let columns = body["flexColumns"].array.map { $0["musicResponsiveListItemFlexColumnRenderer"]["text"] }
        guard let title = columns.first?.text else { return nil }
        let art = artwork(body["thumbnail"])

        if let target = browse(body["navigationEndpoint"]) {
            return .card(Card(
                title: title, subtitle: columns.dropFirst().first?.text, artwork: art,
                endpoint: target, playlistID: playlistID(in: body["overlay"])
            ))
        }

        let play = body["overlay"]["musicItemThumbnailOverlayRenderer"]["content"]["musicPlayButtonRenderer"]
        guard let videoID = body["playlistItemData"]["videoId"].string
            ?? play["playNavigationEndpoint"]["watchEndpoint"]["videoId"].string
            ?? columns[0]["runs"][0]["navigationEndpoint"]["watchEndpoint"]["videoId"].string
        else { return nil }

        // A separator keeps text from neighbouring columns apart.
        let runs = columns.dropFirst().flatMap { $0["runs"].array + [JSON(["text": Byline.separator])] }
        let byline = Byline(runs)
        let fixed = body["fixedColumns"][0]["musicResponsiveListItemFixedColumnRenderer"]["text"].text
        return .track(Track(
            videoID: videoID, title: title, artists: byline.artists, album: byline.album,
            duration: fixed.flatMap(seconds) ?? byline.duration, artwork: art,
            isExplicit: isExplicit(body["badges"]),
            isPlayable: body["musicItemRendererDisplayPolicy"].string != "MUSIC_ITEM_RENDERER_DISPLAY_POLICY_GREY_OUT",
            isLiked: isRated("LIKE", body["menu"]), isDisliked: isRated("DISLIKE", body["menu"]),
            playCount: byline.playCount, kind: byline.kind,
            playlistItemID: body["playlistItemData"]["playlistSetVideoId"].string
        ))
    }

    private static func tile(_ body: JSON) -> ShelfItem? {
        guard let title = body["title"].text else { return nil }
        let endpoint = body["navigationEndpoint"]
        let art = artwork(body["thumbnailRenderer"])
        if let videoID = endpoint["watchEndpoint"]["videoId"].string {
            let byline = Byline(body["subtitle"]["runs"].array)
            return .track(Track(
                videoID: videoID, title: title, artists: byline.artists, album: byline.album,
                duration: byline.duration, artwork: art, isExplicit: isExplicit(body["subtitleBadges"]),
                isLiked: isRated("LIKE", body["menu"]), isDisliked: isRated("DISLIKE", body["menu"]), playCount: byline.playCount
            ))
        }
        let playlist = playlistID(in: body["thumbnailOverlay"])
        guard let target = browse(endpoint)
            ?? endpoint["watchPlaylistEndpoint"]["playlistId"].string.map({ BrowseEndpoint(id: "VL" + $0, kind: .playlist) })
        else { return nil }
        return .card(Card(title: title, subtitle: body["subtitle"].text, artwork: art, endpoint: target, playlistID: playlist))
    }

    private static func episode(_ body: JSON) -> ShelfItem? {
        guard let title = body["title"].text, let videoID = body["onTap"]["watchEndpoint"]["videoId"].string else { return nil }
        let name = body["secondTitle"].text ?? body["subtitle"].text ?? ""
        return .track(Track(
            videoID: videoID, title: title, artists: [LinkedText(text: name, endpoint: browse(body["secondTitle"]["runs"][0]["navigationEndpoint"]))],
            artwork: artwork(body["thumbnail"]), playCount: body["secondTitle"].exists ? body["subtitle"].text : nil, kind: "Episode"
        ))
    }

    private static func mood(_ body: JSON) -> ShelfItem? {
        guard let title = body["buttonText"].text, let target = browse(body["clickCommand"]) else { return nil }
        return .card(Card(title: title, subtitle: nil, artwork: nil, endpoint: target, playlistID: nil))
    }

    // MARK: Headers

    private static func responsiveHeader(_ section: JSON) -> PageHeader? {
        let editable = section["musicEditablePlaylistDetailHeaderRenderer"]
        let body = (editable.exists ? editable["header"] : section)["musicResponsiveHeaderRenderer"]
        let edit = editable["editHeader"]["musicPlaylistEditHeaderRenderer"]
        guard let title = body["title"].text else { return nil }
        let strapline = body["straplineTextOne"]["runs"][0]
        // The user's own playlists show faces in place of a name.
        let faces = body["facepile"]["avatarStackViewModel"]
        let onTap = faces["rendererContext"]["commandContext"]["onTap"]["innertubeCommand"]
        let isCollaborative = onTap["showEngagementPanelEndpoint"]["identifier"]["tag"].string == "PAplaylist_collaborate"
        let people = isCollaborative ? faces["rendererContext"]["accessibilityContext"]["label"].string : faces["text"]["content"].string
        return PageHeader(
            title: title, subtitle: body["subtitle"].text, detail: body["secondSubtitle"].text,
            description: body["description"]["musicDescriptionShelfRenderer"]["description"].text,
            byline: strapline["text"].string.map { LinkedText(text: $0, endpoint: browse(strapline["navigationEndpoint"])) }
                ?? people.map { LinkedText(text: $0, endpoint: isCollaborative ? nil : browse(onTap)) },
            artwork: artwork(body["thumbnail"]),
            // Edits need the exact identifier, which a play button may not have.
            playlistID: edit["playlistId"].string ?? editable["playlistId"].string ?? playlistID(in: body["buttons"]),
            channelID: nil,
            isSaved: body["buttons"].array.contains { $0["toggleButtonRenderer"]["isToggled"].bool == true },
            editable: edit.exists ? PlaylistDetails(
                title: edit["title"].text ?? title, description: edit["description"].text ?? "",
                privacy: edit["privacy"].string.flatMap(PlaylistPrivacy.init) ?? .private
            ) : nil,
            isCollaborative: isCollaborative
        )
    }

    private static func topHeader(_ header: JSON) -> PageHeader? {
        guard let (name, body) = header.renderer, let title = body["title"].text else { return nil }
        let subscribe = body["subscriptionButton"]["subscribeButtonRenderer"]
        // Plain titles ("Explore", a mood's name) carry no actions or artwork.
        let isArtist = name == "musicImmersiveHeaderRenderer" || name == "musicVisualHeaderRenderer"
        return PageHeader(
            title: title, subtitle: isArtist ? "Artist" : nil,
            detail: body["monthlyListenerCount"].text ?? subscribe["longSubscriberCountText"].text,
            description: body["description"].text, byline: nil,
            artwork: artwork(body["thumbnail"]) ?? artwork(body["foregroundThumbnail"]),
            playlistID: isArtist ? playlistID(in: body["playButton"]) ?? playlistID(in: body["startRadioButton"]) : nil,
            mixID: isArtist ? playlistID(in: body["startRadioButton"]) : nil,
            channelID: subscribe["channelId"].string, isSaved: subscribe["subscribed"].bool ?? false
        )
    }

    // MARK: Playlist editing

    /// The answer to "which of my playlists can this song go into?"
    static func playlistOptions(_ json: JSON) -> [PlaylistOption] {
        (json.firstDescendant("addToPlaylistRenderer")?["playlists"].array ?? []).compactMap { entry in
            let body = entry["playlistAddToOptionRenderer"]
            guard let title = body["title"].text,
                  let id = body["playlistId"].string ?? body.firstDescendant("playlistId")?.string else { return nil }
            return PlaylistOption(
                id: id, title: title, subtitle: body["shortBylineText"].text,
                artwork: artwork(body["thumbnailRenderer"]) ?? artwork(body)
            )
        }
    }

    // MARK: Queue, lyrics, suggestions

    static func queue(_ json: JSON) -> WatchQueue {
        let tabs = json["contents"]["singleColumnMusicWatchNextResultsRenderer"]["tabbedRenderer"]["watchNextTabbedResultsRenderer"]["tabs"].array
        let panel = tabs.first.map { $0["tabRenderer"]["content"]["musicQueueRenderer"]["content"]["playlistPanelRenderer"] }
        let body = panel.flatMap { $0.exists ? $0 : nil } ?? json["continuationContents"]["playlistPanelContinuation"]

        func tabID(_ pageType: String) -> String? {
            tabs.lazy.map { $0["tabRenderer"]["endpoint"]["browseEndpoint"] }
                .first { self.pageType($0) == pageType }?["browseId"].string
        }
        let chips = tabs.first?["tabRenderer"]["content"]["musicQueueRenderer"]["subHeaderChipCloud"]["chipCloudRenderer"]["chips"].array ?? []
        let comments = tabs.lazy.map { $0["tabRenderer"] }.first { $0["title"].string == "Comments" }?["content"]["sectionListRenderer"]["continuations"][0]
        return WatchQueue(
            tracks: body["contents"].array.compactMap(panelTrack), continuation: continuation(body),
            lyricsID: tabID("MUSIC_PAGE_TYPE_TRACK_LYRICS"), relatedID: tabID("MUSIC_PAGE_TYPE_TRACK_RELATED"),
            commentsToken: comments?["reloadContinuationData"]["continuation"].string ?? comments?["nextContinuationData"]["continuation"].string,
            tunings: chips.compactMap { chip in
                let body = chip["chipCloudChipRenderer"]
                let target = body["navigationEndpoint"]["queueUpdateCommand"]["fetchContentsCommand"]["watchEndpoint"]
                guard let title = body["text"].text, let id = target["playlistId"].string else { return nil }
                return RadioTuning(title: title, playlistID: id, params: target["params"].string)
            }
        )
    }

    /// The order comes from the page, and what each comment says from a separate list.
    static func comments(_ json: JSON) -> CommentPage {
        var contents: [String: JSON] = [:]
        for mutation in json["frameworkUpdates"]["entityBatchUpdate"]["mutations"].array {
            let body = mutation["payload"]["commentEntityPayload"]
            if let key = body["key"].string { contents[key] = body }
        }
        let rows = json["onResponseReceivedEndpoints"].array.flatMap {
            $0["reloadContinuationItemsCommand"]["continuationItems"].array + $0["appendContinuationItemsAction"]["continuationItems"].array
        }
        let header = rows.lazy.map { $0["commentsHeaderRenderer"] }.first(where: \.exists)
        let orders = header?["sortMenu"]["sortFilterSubMenuRenderer"]["subMenuItems"].array ?? []
        return CommentPage(
            count: header?["commentsCount"].text,
            comments: rows.compactMap { row in
                let thread = row["commentThreadRenderer"]
                // Replies aren't wrapped in a thread, and threads wrap the model twice.
                let model = thread.exists ? thread["commentViewModel"]["commentViewModel"] : row["commentViewModel"]
                guard let body = model["commentKey"].string.flatMap({ contents[$0] }),
                      let id = body["properties"]["commentId"].string,
                      let text = body["properties"]["content"]["content"].string else { return nil }
                let author = body["author"], toolbar = body["toolbar"]
                func count(_ key: String) -> String? {
                    toolbar[key].string.map { $0.trimmingCharacters(in: .whitespaces) }.flatMap { $0.isEmpty || $0 == "0" ? nil : $0 }
                }
                return Comment(
                    id: id, author: author["displayName"].string ?? "", avatar: author["avatarThumbnailUrl"].string.flatMap(URL.init),
                    text: text, date: body["properties"]["publishedTime"].string ?? "",
                    likeCount: count("likeCountNotliked"), replyCount: count("replyCount"),
                    repliesToken: thread["replies"].firstDescendant("continuationCommand")?["token"].string,
                    isByArtist: author["isCreator"].bool == true || author["isArtist"].bool == true
                )
            },
            continuation: trailingToken(rows),
            orders: orders.compactMap { order in
                guard let title = order["title"].string,
                      let token = order["continuation"]["reloadContinuationData"]["continuation"].string else { return nil }
                return CommentPage.Order(title: title, token: token, isSelected: order["selected"].bool ?? false)
            }
        )
    }

    private static func panelTrack(_ json: JSON) -> Track? {
        let wrapped = json["playlistPanelVideoWrapperRenderer"]["primaryRenderer"]["playlistPanelVideoRenderer"]
        let body = wrapped.exists ? wrapped : json["playlistPanelVideoRenderer"]
        guard let videoID = body["videoId"].string, let title = body["title"].text else { return nil }
        let byline = Byline(body["longBylineText"]["runs"].array)
        return Track(
            videoID: videoID, title: title, artists: byline.artists, album: byline.album,
            duration: body["lengthText"].text.flatMap(seconds), artwork: artwork(body),
            isExplicit: isExplicit(body["badges"]), isPlayable: body["unplayableText"].text == nil,
            isLiked: isRated("LIKE", body["menu"]), isDisliked: isRated("DISLIKE", body["menu"])
        )
    }

    /// The mobile client's response, the only one with timestamps.
    static func timedLyrics(_ json: JSON) -> Lyrics? {
        guard let data = json.firstDescendant("timedLyricsModel")?["lyricsData"] else { return nil }
        let lines = data["timedLyricsData"].array.compactMap { entry -> Lyrics.Line? in
            guard let text = entry["lyricLine"].string else { return nil }
            return Lyrics.Line(text: text, start: entry["cueRange"]["startTimeMilliseconds"].double.map { $0 / 1000 })
        }
        return lines.isEmpty ? nil : Lyrics(lines: lines, source: data["sourceMessage"].string)
    }

    static func plainLyrics(_ json: JSON) -> Lyrics? {
        let shelf = json["contents"]["sectionListRenderer"]["contents"][0]["musicDescriptionShelfRenderer"]
        guard let text = shelf["description"].text else { return nil }
        let lines = text.replacing("\r\n", with: "\n").components(separatedBy: "\n")
        return Lyrics(lines: lines.map { Lyrics.Line(text: $0, start: nil) }, source: shelf["footer"].text)
    }

    static func account(_ json: JSON) -> AccountInfo? {
        guard let header = json.firstDescendant("activeAccountHeaderRenderer"),
              let name = header["accountName"].text else { return nil }
        return AccountInfo(
            name: name,
            photo: header["accountPhoto"]["thumbnails"].array.last?["url"].string.flatMap(URL.init(string:)).map { Artwork(url: $0, aspectRatio: 1) },
            handle: header["channelHandle"].text,
            email: header["email"].text
        )
    }

    /// Suggested searches, then songs, albums, and artists that already match.
    static func suggestions(_ json: JSON) -> SearchSuggestions {
        // Two shapes are in use: one section per kind, or a single shelf with both.
        let entries = json["contents"].array.flatMap { part in
            part["searchSuggestionsSectionRenderer"]["contents"].array
                + part["sectionListRenderer"]["contents"].array.flatMap { $0["musicShelfRenderer"]["contents"].array }
        }
        var result = SearchSuggestions()
        for entry in entries {
            let body = entry["searchSuggestionRenderer"]
            let history = entry["historySuggestionRenderer"]
            if let query = (body.exists ? body : history)["navigationEndpoint"]["searchEndpoint"]["query"].string {
                result.queries.append(query)
            } else if let item = item(entry) {
                result.items.append(item)
            }
        }
        return result
    }

    // MARK: Search

    static func search(_ json: JSON) -> SearchResults {
        let tabs = json["contents"]["tabbedSearchResultsRenderer"]["tabs"].array.map { $0["tabRenderer"] }
        let tab = tabs.first { $0["selected"].bool == true } ?? tabs.first
        let chips = tab?["content"]["sectionListRenderer"]["header"]["chipCloudRenderer"]["chips"].array ?? []
        return SearchResults(
            page: page(json),
            filters: chips.compactMap { chip in
                let body = chip["chipCloudChipRenderer"]
                // The chip that clears a filter has no text.
                guard let title = body["text"].text, let params = body["navigationEndpoint"]["searchEndpoint"]["params"].string else { return nil }
                return SearchOption(title: title, params: params, isSelected: body["isSelected"].bool ?? false)
            },
            places: tabs.compactMap { tab in
                tab["title"].string.map {
                    SearchOption(title: $0, params: tab["endpoint"]["searchEndpoint"]["params"].string, isSelected: tab["selected"].bool ?? false)
                }
            }
        )
    }

    static func credits(_ json: JSON) -> SongCredits {
        let sections = json.firstDescendant("dismissableDialogRenderer")?["sections"].array ?? []
        return SongCredits(roles: sections.compactMap { section in
            let body = section["dismissableDialogContentSectionRenderer"]
            guard let title = body["title"].text, let names = body["subtitle"].text else { return nil }
            return SongCredits.Role(title: title, names: names.split(whereSeparator: \.isNewline).map(String.init))
        })
    }

    // MARK: Fragments

    static func browse(_ endpoint: JSON) -> BrowseEndpoint? {
        let body = endpoint["browseEndpoint"]
        guard let id = body["browseId"].string else { return nil }
        let kind: BrowseEndpoint.Kind = switch pageType(body) {
        case "MUSIC_PAGE_TYPE_ALBUM", "MUSIC_PAGE_TYPE_AUDIOBOOK": .album
        case "MUSIC_PAGE_TYPE_ARTIST", "MUSIC_PAGE_TYPE_USER_CHANNEL", "MUSIC_PAGE_TYPE_LIBRARY_ARTIST": .artist
        case "MUSIC_PAGE_TYPE_PLAYLIST": .playlist
        default: .other
        }
        return BrowseEndpoint(id: id, params: body["params"].string, kind: kind)
    }

    private static func pageType(_ browseEndpoint: JSON) -> String? {
        browseEndpoint["browseEndpointContextSupportedConfigs"]["browseEndpointContextMusicConfig"]["pageType"].string
    }

    static func artwork(_ json: JSON) -> Artwork? {
        let direct = json["thumbnail"]["thumbnails"].array
        let list = direct.isEmpty ? json["musicThumbnailRenderer"]["thumbnail"]["thumbnails"].array : direct
        let cropped = json["croppedSquareThumbnailRenderer"]["thumbnail"]["thumbnails"].array
        guard let best = (list.isEmpty ? cropped : list).max(by: { ($0["width"].double ?? 0) < ($1["width"].double ?? 0) }),
              let url = best["url"].string.flatMap(URL.init) else { return nil }
        let width = best["width"].double ?? 1, height = best["height"].double ?? 1
        return Artwork(url: url, aspectRatio: height > 0 ? width / height : 1)
    }

    /// The playlist started by whichever play button lives inside `json`.
    private static func playlistID(in json: JSON) -> String? {
        for key in ["playNavigationEndpoint", "navigationEndpoint"] {
            guard let endpoint = json.firstDescendant(key) else { continue }
            if let id = endpoint["watchPlaylistEndpoint"]["playlistId"].string ?? endpoint["watchEndpoint"]["playlistId"].string {
                return id
            }
        }
        return nil
    }

    private static func isExplicit(_ badges: JSON) -> Bool {
        badges.array.contains { $0["musicInlineBadgeRenderer"]["icon"]["iconType"].string == "MUSIC_EXPLICIT_BADGE" }
    }

    private static func isRated(_ status: String, _ menu: JSON) -> Bool {
        menu["menuRenderer"]["topLevelButtons"].array.contains { $0["likeButtonRenderer"]["likeStatus"].string == status }
    }

    private static func continuation(_ json: JSON) -> String? {
        let entry = json["continuations"][0]
        return entry["nextContinuationData"]["continuation"].string
            ?? entry["nextRadioContinuationData"]["continuation"].string
    }

    private static func trailingToken(_ rows: [JSON]) -> String? {
        rows.last?["continuationItemRenderer"].firstDescendant("token")?.string
    }

    /// "4:36" → 276, "1:02:03" → 3723. Anything else is not a duration.
    static func seconds(_ text: String) -> TimeInterval? {
        guard text.wholeMatch(of: /\d+(:\d{2}){1,2}/) != nil else { return nil }
        return text.split(separator: ":").reduce(0) { $0 * 60 + (Double($1) ?? 0) }
    }
}

/// Picks artists, album, and duration out of "Song • Artist & Artist • Album • 5:38".
struct Byline {
    static let separator = " • "

    var artists: [LinkedText] = []
    var album: LinkedText?
    var duration: TimeInterval?
    var playCount: String?
    /// "Song" or "Video", which mixed lists put first.
    var kind: String?

    init(_ runs: [JSON]) {
        for run in runs {
            guard let text = run["text"].string, let endpoint = Parser.browse(run["navigationEndpoint"]) else { continue }
            switch endpoint.kind {
            case .artist: artists.append(LinkedText(text: text, endpoint: endpoint))
            case .album: album = album ?? LinkedText(text: text, endpoint: endpoint)
            default: continue
            }
        }

        let segments = runs.compactMap { $0["text"].string }.joined().components(separatedBy: Self.separator)
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        // Requests pin the language to English, so these labels are stable.
        let labels: Set = ["Song", "Video", "Episode", "Podcast"]
        kind = segments.first.flatMap { labels.contains($0) ? $0 : nil }
        var names: [String] = []
        for segment in segments where !labels.contains(segment) {
            if let time = Parser.seconds(segment) {
                duration = time
            } else if segment.contains(/^[\d.,]+[KMB]? (plays?|views?|likes?)$/) {
                playCount = playCount ?? segment
            } else {
                names.append(segment)
            }
        }
        // Some artists have no page of their own.
        if artists.isEmpty, let name = names.first, name != album?.text {
            artists = [LinkedText(text: name)]
        }
    }
}

private extension Shelf {
    func with(id: String) -> Shelf {
        Shelf(id: id, title: title, strapline: strapline, layout: layout, items: items, more: more, continuation: continuation)
    }
}

private extension BrowsePage {
    /// Album rows leave out what the header already says: artwork, album, and often the artist.
    mutating func inheritFromHeader(_ header: PageHeader) {
        guard header.subtitle?.hasPrefix("Album") == true || header.subtitle?.hasPrefix("Single") == true
            || header.subtitle?.hasPrefix("EP") == true else { return }
        for shelf in shelves.indices where shelves[shelf].layout == .list {
            shelves[shelf].items = shelves[shelf].items.map { item in
                guard case .track(var track) = item else { return item }
                track.artwork = track.artwork ?? header.artwork
                track.album = track.album ?? LinkedText(text: header.title)
                if track.artists.isEmpty, let byline = header.byline { track.artists = [byline] }
                return .track(track)
            }
        }
    }
}
