import Foundation
import Testing
@testable import BahaiDatabase

@Suite("Online list")
struct UpdaterTests {
    @Test func readingKeepsOnlyWritingsFitToShow() throws {
        let json = """
        {"format": 1, "writings": [
          {"id": 5, "text": "Good.", "author": "The Báb", "source": "S", "size": "small", "startsOn": "2027-01-01"},
          {"id": 6, "text": "No day.", "author": "The Báb", "source": "S", "size": "small"},
          {"id": 7, "text": "Bad day.", "author": "The Báb", "source": "S", "size": "small", "startsOn": "2027-02-30"},
          {"id": 8, "text": "  ", "author": "The Báb", "source": "S", "size": "small", "startsOn": "2027-01-01"},
          {"id": 9, "text": "Hidden.", "author": "Bahá’u’lláh", "source": "S", "size": "hiddenSmall", "startsOn": "2027-01-01"},
          {"id": 5, "text": "Twice.", "author": "The Báb", "source": "S", "size": "small", "startsOn": "2027-01-01"}
        ]}
        """
        let writings = try WritingUpdater.read(Data(json.utf8))
        #expect(writings.map(\.id) == [5])
        #expect(writings.first?.text == "Good.")
    }

    @Test func aNewerFormatIsLeftForANewerPackage() {
        #expect(throws: WritingUpdater.UpdateError.self) {
            try WritingUpdater.read(Data(#"{"format": 2, "writings": []}"#.utf8))
        }
        #expect(throws: WritingUpdater.UpdateError.self) {
            try WritingUpdater.read(Data("not a list".utf8))
        }
    }

    @Test func aDownloadIsSavedAndABadOneKeepsTheCopy() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let list = folder.appendingPathComponent("list.json")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("""
        {"format": 1, "writings": [
          {"id": 900000001, "text": "New.", "author": "The Báb", "source": "S", "size": "medium", "startsOn": "2027-01-01"}
        ]}
        """.utf8).write(to: list)

        let updater = WritingUpdater(folder: folder, url: list)
        #expect(updater.cachedWritings().isEmpty)
        #expect(updater.lastChecked == nil)
        #expect(await updater.refreshIfNeeded())
        #expect(updater.cachedWritings().map(\.id) == [900_000_001])
        #expect(updater.lastChecked != nil)
        // Checked just now, so not again.
        #expect(await updater.refreshIfNeeded() == false)

        // A broken list online leaves the saved copy alone.
        try Data("oops".utf8).write(to: list)
        await #expect(throws: (any Error).self) { try await updater.refresh() }
        #expect(updater.cachedWritings().map(\.id) == [900_000_001])

        let library = WritingLibrary.cached(updater: updater)
        #expect(library.writing(withID: 900_000_001)?.startsOn == "2027-01-01")
    }

    @Test func addedWritingsCantReplaceBundledOnes() throws {
        let bundled = try #require(WritingLibrary().writings.first)
        let copy = Writing(id: bundled.id, text: "Changed.", author: bundled.author, source: bundled.source, size: bundled.size, startsOn: "2027-01-01")
        let library = WritingLibrary(added: [copy])
        #expect(library.writing(withID: bundled.id)?.text == bundled.text)
        #expect(library.writings.count == WritingLibrary().writings.count)
    }

    /// The real list in this repository, Writings/added-writings.json: this test fails if a
    /// change to it would be thrown away by the apps, so a mistake is caught before anyone's
    /// widget sees it.
    @Test func theListInThisRepositoryIsFine() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Writings/added-writings.json")
        let data = try Data(contentsOf: file)
        let raw = try JSONDecoder().decode(WritingUpdater.AddedList.self, from: data)
        #expect(raw.format == WritingUpdater.format)
        let kept = try WritingUpdater.read(data)
        // Every entry must be kept: a missing or misspelled startsOn, an empty text, a Hidden
        // Words size or a repeated id would make the apps skip it.
        for writing in raw.writings where !kept.contains(writing) {
            Issue.record("Writing \(writing.id) would be skipped: check its startsOn (like 2027-03-21), text, author, size and id.")
        }
        let bundledIDs = Set(WritingLibrary().writings.map(\.id) + WritingLibrary().englishHiddenWords.map(\.id))
        for writing in raw.writings where bundledIDs.contains(writing.id) {
            Issue.record("Writing \(writing.id) uses an id the package already has. Give it a new one.")
        }
        for writing in raw.writings where ![WritingSize.small, .medium, .large, .extraLarge].contains(writing.size) {
            Issue.record("Writing \(writing.id): size must be small, medium, large or extraLarge.")
        }
    }
}
