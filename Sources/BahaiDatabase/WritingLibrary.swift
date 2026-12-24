import Foundation

/// Every writing for the widgets: the Writings of the Báb and Bahá’u’lláh (bundled with the
/// package, plus any added through the online list) and The Hidden Words, in English or
/// another language.
///
/// Make one with `WritingLibrary(hiddenWordsLanguage:added:)`, or `WritingLibrary.cached(...)`
/// to include the added writings saved on this device. It's a plain value: make a new one when
/// new writings arrive.
public struct WritingLibrary: Sendable {
    /// The Writings of the Báb and Bahá’u’lláh, sorted by id, bundled and added together,
    /// including added ones whose day hasn't come yet.
    public let writings: [Writing]

    /// The Hidden Words in English, each with its address.
    public let englishHiddenWords: [Writing]

    /// The Hidden Words for the Hidden Words widget: in `hiddenWordsLanguage` when the package
    /// has them in it, otherwise in English.
    public let hiddenWords: [Writing]

    /// The language of `hiddenWords`, or nil for English.
    public let hiddenWordsLanguage: String?

    private let pools: [WritingSize: [Writing]]
    private let byID: [Int: Writing]

    /// - Parameters:
    ///   - hiddenWordsLanguage: a code from `WritingLibrary.hiddenWordsLanguages`, such as
    ///     "fr" or "zh-Hant"; nil (or one the package doesn't have) for English.
    ///   - added: writings from the online list. Any whose id the package already has are
    ///     left out.
    public init(hiddenWordsLanguage: String? = nil, added: [Writing] = []) {
        let bundled = Self.bundled("writings")
        let known = Set(bundled.map(\.id))
        let added = added.filter { !known.contains($0.id) && !$0.size.isHiddenWords }
        // Always in the same order, whatever order the files are in, so every device shuffles
        // the same list.
        writings = Self.unique(bundled + added).sorted { $0.id < $1.id }
        englishHiddenWords = Self.bundled("hidden-words")

        if let code = hiddenWordsLanguage, Self.hiddenWordsLanguages.contains(code) {
            let words = Self.bundled("hidden-words-\(code)")
            self.hiddenWords = words.isEmpty ? englishHiddenWords : words
            self.hiddenWordsLanguage = words.isEmpty ? nil : code
        } else {
            self.hiddenWords = englishHiddenWords
            self.hiddenWordsLanguage = nil
        }
        pools = Self.pools(writings: writings, hiddenWords: self.hiddenWords)
        byID = Dictionary((writings + englishHiddenWords + self.hiddenWords).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// The library with the added writings saved on this device by `WritingUpdater`.
    public static func cached(hiddenWordsLanguage: String? = nil, updater: WritingUpdater) -> WritingLibrary {
        WritingLibrary(hiddenWordsLanguage: hiddenWordsLanguage, added: updater.cachedWritings())
    }

    /// The writings a widget size goes through, sorted by id, including added ones whose day
    /// hasn't come yet (`WritingSchedule` leaves those out until then).
    public func writings(for size: WritingSize) -> [Writing] {
        pools[size] ?? []
    }

    /// The writing a widget size shows in a round. The same as
    /// `WritingSchedule.writing(for:round:in:)`.
    public func writing(for size: WritingSize, round: Int) -> Writing? {
        WritingSchedule.writing(for: size, round: round, in: self)
    }

    /// The writing a widget size shows at a moment.
    public func writing(for size: WritingSize, at date: Date = .now) -> Writing? {
        writing(for: size, round: WritingSchedule.round(at: date))
    }

    /// A writing by its id, in English or this library's Hidden Words language.
    public func writing(withID id: Int) -> Writing? {
        byID[id]
    }

    /// The Hidden Words of another language, for finding a writing shown in a language other
    /// than this library's.
    public static func hiddenWords(inLanguage code: String) -> [Writing] {
        hiddenWordsLanguages.contains(code) ? bundled("hidden-words-\(code)") : []
    }

    // MARK: Files

    /// The languages with their own Hidden Words, besides English: the same as the Prayer
    /// Book's.
    public static let hiddenWordsLanguages: Set<String> = [
        "af", "ar", "az", "bn", "cs", "cy", "de", "el", "eo", "es", "et", "fa", "fi", "fil",
        "fr", "gil", "ha", "hi", "ht", "hu", "iba", "it", "ja", "kl", "ko", "lg", "lt", "lv",
        "mi", "mn", "mr", "ms", "mt", "nb", "nl", "pl", "pt-BR", "ro", "ru", "se", "sk", "sq",
        "sv", "tg", "tk", "to", "tpi", "tr", "uk", "ur", "vi", "zh-Hans", "zh-Hant",
    ]

    private static func bundled(_ name: String) -> [Writing] {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Resources"),
              let data = try? Data(contentsOf: url),
              let writings = try? JSONDecoder().decode([Writing].self, from: data)
        else { return [] }
        return writings.sorted { $0.id < $1.id }
    }

    private static func unique(_ writings: [Writing]) -> [Writing] {
        var seen = Set<Int>()
        return writings.filter { seen.insert($0.id).inserted }
    }

    // MARK: Which writings each size takes

    /// The shortest writing the extra large widget also shows, besides its own longest ones.
    static let extraLargeShortest = 380

    /// The longest writing the medium Adjusted Size widget showed.
    static let mediumLongerLongest = 500

    private static func pools(writings: [Writing], hiddenWords: [Writing]) -> [WritingSize: [Writing]] {
        let bySize = Dictionary(grouping: writings, by: \.size)
        func sized(_ size: WritingSize) -> [Writing] { bySize[size] ?? [] }
        func upTo(_ size: WritingSize, _ longest: Int) -> [Writing] {
            sized(size).filter { $0.text.count <= longest }
        }
        // The Hidden Words by length, address included. The ranges overlap, so each size has
        // plenty: the small widget also takes the shorter of the medium ones, in smaller text.
        func hidden(_ range: ClosedRange<Int>) -> [Writing] {
            hiddenWords.filter { range.contains($0.length) }
        }
        let hiddenSmallLarger = hidden(0...150)

        var pools: [WritingSize: [Writing]] = [:]
        for size in WritingSize.allCases {
            pools[size] = switch size {
            case .small, .medium, .large: sized(size)
            case .extraLarge: writings.filter { $0.size == .extraLarge || $0.text.count >= extraLargeShortest }
            // Adjusted Size: the small one showed the medium widget's writings, the medium one
            // the shorter of the large widget's, the large one the medium widget's and the
            // extra large one the large widget's, each in bigger text.
            case .smallLonger: sized(.medium)
            case .mediumLonger: upTo(.large, mediumLongerLongest)
            case .largeShorter: sized(.medium)
            case .extraLargeShorter: sized(.large)
            case .hiddenSmall: hidden(0...200)
            case .hiddenMedium: hidden(131...400)
            case .hiddenLarge: hidden(250...750)
            // The extra large one has every Hidden Word, its text sized to each.
            case .hiddenExtraLarge: hiddenWords
            // Larger Text: each size takes shorter writings, so the text comes out bigger.
            // With the device's Text Size set bigger than usual, shorter still: the two don't
            // overlap, so a bigger Text Size always gets a shorter writing.
            case .smallLarger: upTo(.small, 85).filter { $0.text.count > 65 }
            case .mediumLarger: upTo(.medium, 220)
            case .largeLarger: sized(.medium).filter { $0.text.count > 200 }
            case .extraLargeLarger: sized(.large)
            case .smallLargest: upTo(.small, 65)
            case .mediumLargest: sized(.small)
            case .largeLargest: upTo(.medium, 200)
            case .extraLargeLargest: sized(.medium)
            case .hiddenSmallLarger: hiddenSmallLarger
            case .hiddenMediumLarger: hidden(161...225)
            case .hiddenLargeLarger: hidden(221...330)
            case .hiddenExtraLargeLarger: hidden(151...250)
            // Few Hidden Words are short enough to go shorter still, so the small widget keeps
            // the same ones with a bigger Text Size.
            case .hiddenSmallLargest: hiddenSmallLarger
            case .hiddenMediumLargest: hidden(0...160)
            case .hiddenLargeLargest: hidden(131...220)
            case .hiddenExtraLargeLargest: hidden(0...150)
            }
        }
        return pools
    }
}
