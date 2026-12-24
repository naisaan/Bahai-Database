import Foundation
import Testing
@testable import BahaiDatabase

/// The schedule must pick exactly what the Prayer Book 1.1 widgets pick today, or widgets
/// already on people's Home Screens would jump to other writings when an app moves over to
/// this package.
@Suite("Writing schedule")
struct ScheduleTests {
    /// Golden/golden-<language>.json holds the id Prayer Book 1.1 (main 6703057) shows for
    /// every widget size in rounds -10 to 799 (December 2025 to February 2027), made by running
    /// the app's own QuoteSchedule and QuoteLibrary code. Writings added since then change the
    /// order from their day on, so only the rounds before the first one are checked.
    @Test(arguments: ["en", "fr", "ar", "zh-Hans"])
    func matchesPrayerBook(language: String) throws {
        let golden = try Self.golden(language)
        let library = WritingLibrary(hiddenWordsLanguage: language == "en" ? nil : language)
        #expect(golden.count == (language == "en" ? WritingSize.allCases.count : 12))
        for (name, ids) in golden {
            let size = try #require(WritingSize(rawValue: name))
            let end = Self.firstAddedRound
            let picked = (-10..<end).map { library.writing(for: size, round: $0)?.id ?? -1 }
            #expect(picked == Array(ids.prefix(end + 10)), "\(language) \(name)")
        }
    }

    @Test func writingsNotStartedYetChangeNothing() throws {
        let golden = try Self.golden("en")
        let later = (0..<5).map { Self.added(id: 900_000_000 + $0, size: .small, startsOn: "2099-01-0\($0 + 1)") }
        let library = WritingLibrary(hiddenWordsLanguage: nil, added: later)
        let end = Self.firstAddedRound
        let picked = (-10..<end).map { library.writing(for: .small, round: $0)?.id ?? -1 }
        #expect(picked == Array(golden["small"]!.prefix(end + 10)))
        #expect(library.writings(for: .small).count == WritingLibrary().writings(for: .small).count + 5)
    }

    @Test func newWritingsComeFirstOnTheirDay() throws {
        let golden = try Self.golden("en")
        let startRound = try #require(WritingSchedule.day(from: "2026-06-01")).doubled
        let newIDs = [900_000_001, 900_000_002, 900_000_003]
        let library = WritingLibrary(hiddenWordsLanguage: nil, added: newIDs.map { Self.added(id: $0, size: .small, startsOn: "2026-06-01") })

        // Before: the same as without them.
        let before = (-10..<startRound).map { library.writing(for: .small, round: $0)!.id }
        #expect(before == Array(golden["small"]!.prefix(startRound + 10)))

        // That morning, the three new ones, then everything once before anything repeats.
        let count = library.writings(for: .small).filter { $0.startsOn == nil || newIDs.contains($0.id) }.count
        let pass = (startRound..<startRound + count).map { library.writing(for: .small, round: $0)!.id }
        #expect(Set(pass.prefix(3)) == Set(newIDs))
        #expect(Set(pass).count == count)

        // The next pass is a fresh shuffle with everything in it once.
        let next = (startRound + count..<startRound + 2 * count).map { library.writing(for: .small, round: $0)!.id }
        #expect(Set(next).count == count)
        #expect(next != pass)

        // Other sizes don't notice.
        let end = Self.firstAddedRound
        let medium = (-10..<end).map { library.writing(for: .medium, round: $0)!.id }
        #expect(medium == Array(golden["medium"]!.prefix(end + 10)))
    }

    @Test func roundsChangeAtFiveAndSeventeen() {
        let calendar = Calendar(identifier: .gregorian)
        func date(_ hour: Int) -> Date {
            var components = DateComponents(year: 2026, month: 11, day: 15, hour: hour)
            components.timeZone = .current
            return calendar.date(from: components)!
        }
        let morning = WritingSchedule.round(at: date(5))
        #expect(WritingSchedule.round(at: date(4)) == morning - 1)
        #expect(WritingSchedule.round(at: date(16)) == morning)
        #expect(WritingSchedule.round(at: date(17)) == morning + 1)
        #expect(WritingSchedule.start(ofRound: morning) == date(5))
        #expect(WritingSchedule.isEvening(morning + 1))
        #expect(WritingSchedule.round(ofMorning: WritingSchedule.day(from: "2026-11-15")!) == morning)
    }

    @Test func daysAreReadTheSameEverywhere() {
        #expect(WritingSchedule.day(from: "2026-01-01") == 0)
        #expect(WritingSchedule.day(from: "2026-03-21") == 79)
        #expect(WritingSchedule.day(from: "2027-01-01") == 365)
        #expect(WritingSchedule.day(from: "2025-12-31") == -1)
        for bad in ["2027-02-30", "2027-13-01", "27-01-01", "2027-1-1", "2027/01/01", "", "soon"] {
            #expect(WritingSchedule.day(from: bad) == nil, "\(bad)")
        }
    }

    @Test func eachPassShowsEveryWritingOnce() {
        let library = WritingLibrary()
        for size in WritingSize.allCases {
            let count = library.writings(for: size).count
            #expect(count > 0, "\(size)")
            #expect(Set(WritingSchedule.order(count: count, size: size, cycle: 3)).count == count)
        }
    }

    /// The shuffle must never change between versions of iOS or devices: these are its first
    /// numbers.
    @Test func theShuffleIsFixed() {
        var generator = SplitMix64(seed: 0)
        #expect(generator.next() == 0xE220_A839_7B1D_CDAF)
        #expect(generator.next() == 0x6E78_9E6A_A1B9_65F4)
    }

    // MARK: Helpers

    /// The first round a writing added to the package after the first 442 shows in, or 800
    /// (the end of the golden files) when there's none before then.
    static let firstAddedRound: Int = min(800, WritingLibrary().writings.map(\.firstRound).filter { $0 != .min }.min() ?? 800)

    static func golden(_ language: String) throws -> [String: [Int]] {
        let url = try #require(Bundle.module.url(forResource: "golden-\(language)", withExtension: "json", subdirectory: "Golden"))
        var file = try JSONDecoder().decode([String: [String]].self, from: Data(contentsOf: url))
        file["language"] = nil
        return file.mapValues { $0.map { Int($0)! } }
    }

    static func added(id: Int, size: WritingSize, startsOn: String) -> Writing {
        Writing(id: id, text: "A new writing \(id).", author: "Bahá’u’lláh", source: "Test", size: size, startsOn: startsOn)
    }
}

private extension Int {
    var doubled: Int { self * 2 }
}
