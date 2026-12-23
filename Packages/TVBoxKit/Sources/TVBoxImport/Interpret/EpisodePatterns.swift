import Foundation

/// TV Box's own reading of free text: episode codes such as S01E02 or 1x02, whole seasons and shows, dates, and lists under a show.
nonisolated enum EpisodePatterns {
    /// Every watch in the text, line by line; a line naming only a show, or only a date, carries it to the lines under it.
    static func claims(in text: String, now: Date = .now) -> [WatchClaim] {
        var reading = Reading()
        for line in text.split(whereSeparator: \.isNewline) where !Relevance.isHeading(String(line)) {
            reading.read(String(line), now: now)
        }
        reading.finish()
        return reading.claims
    }

    /// The episodes a piece of text names, such as a cell holding "S1 E1-8", or nil when it names none.
    static func spans(in text: String) -> [WatchClaim.Span]? {
        found(in: text)?.spans
    }

    /// Whether the text says a whole show was watched, such as "finished" or "all seasons".
    static func saysWholeShow(_ text: String) -> Bool {
        text.firstMatch(of: Pattern.wholeShow) != nil
    }

    /// Whether the text speaks of seasons or episodes at all.
    static func speaksOfEpisodes(_ text: String) -> Bool {
        text.firstMatch(of: Pattern.anyEpisode) != nil
    }

    /// The spans in a line and the stretch of text that named them.
    fileprivate static func found(in text: String) -> (spans: [WatchClaim.Span], range: Range<String.Index>)? {
        if let match = text.firstMatch(of: Pattern.episodes) {
            let season = Int(match.1) ?? 1
            let first = Int(match.2) ?? 1
            let last = match.3.flatMap { Int($0) }.map { max($0, first) } ?? first
            return ([.episodes(season: season, first: first, last: last)], match.range)
        }
        if let match = text.firstMatch(of: Pattern.crossed) {
            let season = Int(match.1) ?? 1
            let first = Int(match.2) ?? 1
            let last = match.3.flatMap { Int($0) }.map { max($0, first) } ?? first
            return ([.episodes(season: season, first: first, last: last)], match.range)
        }
        if let match = text.firstMatch(of: Pattern.seasons), let first = Int(match.1), let last = Int(match.2), first <= last {
            return ((first ... last).map { .season($0) }, match.range)
        }
        if let match = text.firstMatch(of: Pattern.season), let season = Int(match.1) {
            return ([.season(season)], match.range)
        }
        return text.firstMatch(of: Pattern.wholeShow).map { ([.show], $0.range) }
    }
}

/// The running state of reading text line by line.
private nonisolated struct Reading {
    private(set) var claims: [WatchClaim] = []
    /// The show the last title line named, and whether any line under it used it.
    private var context: Context?
    private var contextDate: Date?

    mutating func read(_ line: String, now: Date) {
        // "Finished Severance" means the whole show, so that's noticed before the leading verb comes off.
        let wholeShow = line.firstMatch(of: Pattern.wholeShow) != nil
        var rest = Self.stripped(line)
        guard !rest.isEmpty else { return }
        var found = EpisodePatterns.found(in: rest)
        if let match = found {
            rest.replaceSubrange(match.range, with: " ")
        } else if wholeShow {
            found = ([.show], rest.startIndex ..< rest.startIndex)
        }
        let year = Self.takeYear(from: &rest)
        var date: Date?
        if let dated = DateText.find(in: rest, now: now) {
            date = dated.date
            rest.replaceSubrange(dated.range, with: " ")
        }
        let title = Self.title(from: rest)
        guard let spans = found?.spans else {
            if title.isEmpty, let date { contextDate = date } else if Relevance.couldBeTitle(title) { begin(title, year: year) }
            return
        }
        if !title.isEmpty { begin(title, year: year) }
        guard let show = context else { return }
        context?.used = true
        for span in spans {
            claims.append(WatchClaim(title: show.title, year: show.year, span: span, watchedAt: date ?? contextDate))
        }
    }

    /// The text has run out; a show named with nothing under it is still worth listing.
    mutating func finish() {
        flush()
    }

    private mutating func begin(_ title: String, year: Int?) {
        flush()
        context = Context(title: title, year: year)
    }

    private mutating func flush() {
        guard let context, !context.used else { return }
        claims.append(WatchClaim(title: context.title, year: context.year, span: .unspecified, watchedAt: contextDate))
    }

    /// The line without its bullet, numbering, or a leading "Watched".
    private static func stripped(_ line: String) -> String {
        line.replacing(Pattern.bullet, with: "").replacing(Pattern.leadingVerb, with: "")
    }

    /// A first year in brackets, such as "(2019)", taken out of the line.
    private static func takeYear(from text: inout String) -> Int? {
        guard let match = text.firstMatch(of: Pattern.year) else { return nil }
        text.replaceSubrange(match.range, with: " ")
        return Int(match.1)
    }

    /// What's left of the line once codes and dates are out, without the separators that stood between them.
    private static func title(from text: String) -> String {
        var words = text.replacing(Pattern.trailingLabel, with: "").split(separator: " ")
            .map { $0.trimmingCharacters(in: Pattern.separators) }.filter { !$0.isEmpty }
        while let first = words.first, ImportConstants.connectors.contains(first.lowercased()) { words.removeFirst() }
        while let last = words.last, ImportConstants.connectors.contains(last.lowercased()) { words.removeLast() }
        return words.joined(separator: " ")
    }
}

/// A show named on a line of its own, carried to the lines under it.
private nonisolated struct Context {
    let title: String
    let year: Int?
    var used = false
}

/// The patterns, all ignoring case; the long ones spread over lines, where spaces don't count. A Regex never changes once built.
private nonisolated enum Pattern {
    /// S01E02, S1 E1-8, S01.E05, Season 2 Episode 3, Season 1, Episodes 1 to 4.
    nonisolated(unsafe) static let episodes = #/
        (?i) \b (?:s|season) \s* 0*(\d{1,2}) [\s,._:-]* (?:episodes? | eps? | e) \.? \s* 0*(\d{1,3})
        (?: \s* (?:-|–|—|to|through|thru|&|and) \s* (?:episode | ep | e)? \.? \s* 0*(\d{1,3}) )? \b
        /#
    /// 2x05, or 2x05-08.
    nonisolated(unsafe) static let crossed = /(?i)\b(\d{1,2})x(\d{1,3})(?:\s*(?:-|–)\s*(?:\d{1,2}x)?(\d{1,3}))?\b/
    /// Seasons 1-3, Seasons 1 and 2.
    nonisolated(unsafe) static let seasons = /(?i)\bseasons?\s*(\d{1,2})\s*(?:-|–|—|to|through|thru|and|&)\s*(?:season\s*)?(\d{1,2})\b/
    /// Season 2, S2.
    nonisolated(unsafe) static let season = /(?i)\b(?:s|season)\s*0*(\d{1,2})\b/
    /// The whole show: finished it, complete series, all seasons.
    nonisolated(unsafe) static let wholeShow = #/
        (?i) \b (?: finished | completed | complete \s+ series | all \s+ seasons | all \s+ episodes
        | whole \s+ (?:show|series) | entire \s+ (?:show|series) | binged ) \b
        /#
    /// Any mention of a season or an episode, in words or a code.
    nonisolated(unsafe) static let anyEpisode = /(?i)\b(?:seasons?|series|episodes?|eps?|part|s\d|e\d|\d{1,2}x\d)/
    nonisolated(unsafe) static let bullet = /^\s*(?:[-*•·▪◦►✓✔☑✅]+|\d{1,3}[.)])\s*/
    nonisolated(unsafe) static let leadingVerb = #/
        (?i) ^ \s* (?:i \s+)? (?: watched | finished | completed | saw | binged | started | rewatched | caught \s+ up \s+ on
        | done \s+ with ) \b \s* [:\-–]? \s*
        /#
    nonisolated(unsafe) static let year = /\((\d{4})\)/
    nonisolated(unsafe) static let trailingLabel = /(?i)\b(?:watched|episodes?|season|ep)\s*$/
    static let separators = CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–—:|,·;.\"'()[]"))
}
