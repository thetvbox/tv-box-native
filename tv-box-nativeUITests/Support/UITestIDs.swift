/// The offline catalog's shows that tests open by ID.
enum ShowID {
    static let bear = 136_315
    static let shogun = 126_308
    static let severance = 95_396
    static let slowHorses = 95_480
    static let lighthouseKeepers = 990_100
    static let secondFairway = 990_104
    static let longWinter = 990_101
    static let saltMarsh = 990_102
    static let andor = 83_867
    static let slowHorsesOrigins = 990_103
    /// A made-up actor in Severance and The Bear.
    static let noraVale = 701
}

/// The system's own controls, found by the words iOS gives them.
enum UITestLabel {
    static let overflowMenu = "More"
    /// Safari's in-app view closes with a button iOS names either way.
    static let browserClose = ["Close", "Done"]
}

/// The sign-in agreement's links, found by their words (joined by non-breaking spaces) since links in text carry no identifier.
enum LegalLink {
    static let terms = "Terms\u{00A0}of\u{00A0}Use"
    static let privacy = "Privacy\u{00A0}Policy"
}

/// The offline services' calls, by method name and sometimes an argument, that a test makes fail or answer slowly.
enum Fault {
    static let sampleUserID = "5A3B1C2D-0000-4000-8000-0000000000A1"
    static let adaID = "00000000-0000-4000-8000-00000000ADA0"
    static let andorID = String(ShowID.andor)
    static let account = "resolveAccount()"
    static let home = "fetchShowSummaries(userID:)"
    static let markWatched = "upsert(_:)"
    static let activity = "fetch(ofMembers:)Seasons"
    static let findPeople = "find(_:)"
    static let memberCard = "fetchCard(username:)"
    static let answerRequest = "answerRequest(from:accept:)"
    static let readPrivacy = "fetch(userID:)Privacy"
    static let savePrivacy = "save(_:userID:)Privacy"
    static let profile = "fetchUndatedSummaries(userID:)" + sampleUserID
    static let members = "fetchAll()"
    static let adasProfile = "fetchUndatedSummaries(userID:)" + adaID
    static let adasRatings = "fetch(userID:limit:)ShowRating" + adaID
    static let showDiary = "fetchOne(userID:showID:)ShowRating"
    static let listDetail = "fetchList(id:)"
    static let trending = "trendingShows()"
    static let browse = "discoverShows(matching:)Browse"
    static let andor = "showDetail(id:)" + andorID
    static let andorSeason = season(of: ShowID.andor)
    static let notifications = "fetchRecent(userID:limit:)Notifications"
    static let showProgress = "fetch(userID:showID:limit:)"
    static let services = "allTvProviders(region:)"
    static let watchLinks = "links(showID:region:)"
    static let whereOriginsStreams = whereItStreams(ShowID.slowHorsesOrigins)
    static let episodeGroup = "fetchEpisodeAllUsers(showID:episode:)"
    static let declaredAge = "standInAge()"
    static let listMembership = "fetchMembership(userID:showID:)"
    static let report = "send(_:)"
    static let importHistory = "importEpisodes(_:)"
    static let findShow = "findShow(tvdbID:)"
    static let searchShows = "searchShows(query:)"
    static let blocks = "fetchBlocked(by:)"
    static let block = "block(_:by:)"
    static let memberReport = "report(_:reason:details:)"
    /// Removing a show from a list of the member's rows: the watchlist, dropped, or hidden from Home.
    static let startShow = "upsert(_:)ShowStarted"
    static let removeRow = "delete(userID:showID:)"
    static let passkeySignIn = "beginPasskeySignIn()"
    static let sendCode = "sendEmailOTP(email:)"
    static let verifyCode = "verifyEmailOTP(email:code:)"
    static let createAccount = "createAccount(_:)"
    static let saveNames = "saveNames(userID:names:username:)"
    static let passkeys = "fetchPasskeys()"
    static let saveBirthday = "saveBirthday(userID:date:)"
    static let savePicture = "save(_:userID:)"
    static let catchUp = "write(prompt:instructions:)"
    static let charts = "charts(region:)"

    static func season(of show: Int) -> String { "seasonDetail(showID:seasonNumber:)\(show)" }
    static func whereItStreams(_ show: Int) -> String { "watchProviders(showID:)\(show)" }
}
