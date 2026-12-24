import Foundation

/// A passage from the Writings of Bahá’u’lláh or the Báb, or one of The Hidden Words.
///
/// The text is exactly as in the Bahá’í Reference Library. Its id comes from the words
/// themselves, so it stays the same when writings are added to the list or taken out of it.
/// Ids must never be reused for different words.
public struct Writing: Codable, Identifiable, Hashable, Sendable {
    public let id: Int
    public let text: String
    public let author: String
    /// The book it's from, like "Gleanings from the Writings of Bahá’u’lláh".
    public let source: String
    /// Which widget size it is written for (see `WritingSize`).
    public let size: WritingSize
    /// A Hidden Word's address, like "O SON OF SPIRIT!", shown above it.
    public var heading: String?
    /// A Hidden Word's part, "Arabic" or "Persian", and its number in that part.
    public var part: String?
    public var number: Int?
    /// In the other languages' Hidden Words: its entry in the Prayer Book's database
    /// (pbdb.db), which is also its id.
    public var prayerID: Int?
    /// How long it counts as, for which widget size it goes on: its length, evened out for
    /// how long its language runs compared with English. Only the other languages' Hidden
    /// Words have it.
    public var weight: Int?
    /// Written right to left (Arabic, Persian, Urdu).
    public var rtl: Bool?
    /// False for a language whose books have no drop caps, such as Chinese or Arabic.
    public var dropCap: Bool?
    /// The first day it shows on widgets, as "2027-03-21", from 5 AM that morning on the
    /// reader's own clock. Writings that came with the package have none: they have always
    /// been there. Only writings added later through the online list (see
    /// `WritingUpdater`) have one.
    public var startsOn: String?

    public init(
        id: Int, text: String, author: String, source: String, size: WritingSize,
        heading: String? = nil, part: String? = nil, number: Int? = nil, prayerID: Int? = nil,
        weight: Int? = nil, rtl: Bool? = nil, dropCap: Bool? = nil, startsOn: String? = nil
    ) {
        self.id = id
        self.text = text
        self.author = author
        self.source = source
        self.size = size
        self.heading = heading
        self.part = part
        self.number = number
        self.prayerID = prayerID
        self.weight = weight
        self.rtl = rtl
        self.dropCap = dropCap
        self.startsOn = startsOn
    }

    public var isRightToLeft: Bool { rtl ?? false }
    public var hasDropCap: Bool { dropCap ?? true }

    /// The Hidden Word's own entry in the Prayer Book, under From the Arabic or From the
    /// Persian. The English ids are 2002010000 + its number in Part One and 2002020000 + its
    /// number in Part Two. The other languages give theirs.
    public var bookPrayerID: Int? {
        if let prayerID { return prayerID }
        guard let number else { return nil }
        switch part {
        case "Arabic": return 2_002_010_000 + number
        case "Persian": return 2_002_020_000 + number
        default: return nil
        }
    }

    /// The words for VoiceOver and the like: the address, then the text.
    public var fullText: String {
        heading.map { "\($0) \(text)" } ?? text
    }

    /// How long it reads, address and all.
    public var length: Int {
        weight ?? text.count + (heading.map { $0.count + 1 } ?? 0)
    }

    /// The round it first shows in (see `WritingSchedule`): `Int.min` when it has always
    /// been there. A `startsOn` that can't be read counts as never starting (`Int.max`), so a
    /// mistake in the online list can't change what everyone sees.
    var firstRound: Int {
        guard let startsOn else { return .min }
        guard let day = WritingSchedule.day(from: startsOn) else { return .max }
        return WritingSchedule.round(ofMorning: day)
    }
}
