import Foundation
import Testing
@testable import BahaiDatabase

/// Checks Sources/BahaiDatabase/Resources/writings.json, so a mistake made while adding a
/// writing shows up as a failed test (and a red X on GitHub) before any app gets it.
@Suite("The writings")
struct DataTests {
    let library = WritingLibrary()

    @Test func theFirstWritingsAreAllThere() {
        #expect(library.writings.filter { $0.startsOn == nil }.count == 442)
        #expect(library.englishHiddenWords.count == 153)
    }

    @Test func everyWritingIsFitToShow() {
        let hiddenIDs = Set(library.englishHiddenWords.map(\.id))
        var seen = Set<Int>()
        for writing in library.writings {
            #expect(seen.insert(writing.id).inserted, "Writing \(writing.id) is in writings.json twice. Give one a new id.")
            #expect(!hiddenIDs.contains(writing.id), "Writing \(writing.id) has the same id as a Hidden Word. Give it a new one.")
            #expect([WritingSize.small, .medium, .large, .extraLarge].contains(writing.size),
                    "Writing \(writing.id): size must be small, medium, large or extraLarge.")
            #expect(["Bahá’u’lláh", "The Báb"].contains(writing.author),
                    "Writing \(writing.id): the author must be written Bahá’u’lláh or The Báb.")
            #expect(!writing.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Writing \(writing.id) has no text.")
            #expect(!writing.source.isEmpty, "Writing \(writing.id) has no source.")
            if let startsOn = writing.startsOn {
                #expect(WritingSchedule.day(from: startsOn) != nil,
                        "Writing \(writing.id): startsOn \"\(startsOn)\" must look like 2027-03-21.")
            }
        }
    }

    @Test func everyLanguagesHiddenWordsLoad() {
        for code in WritingLibrary.hiddenWordsLanguages {
            #expect(WritingLibrary.hiddenWords(inLanguage: code).count > 100, "\(code)")
        }
    }
}
