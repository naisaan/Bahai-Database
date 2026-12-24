import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Fetches the online list of added writings (Writings/added-writings.json in the
/// Bahai-Database repository) and keeps a copy on the device, so new writings arrive without
/// an app update and the widgets still have them with no internet.
///
/// Give it the app group the app and its widgets share, so both read the same copy:
///
/// ```swift
/// let updater = WritingUpdater(appGroup: "group.com.naisaan.prayerbook")
/// await updater.refreshIfNeeded()          // in the app, and in the widget's timeline
/// let library = WritingLibrary.cached(updater: updater)
/// ```
///
/// A download that fails, or a list that can't be read, never removes the copy already saved.
public struct WritingUpdater: Sendable {
    /// The list on GitHub. The repository must stay public for apps to read it.
    public static let defaultURL = URL(string: "https://raw.githubusercontent.com/naisaan/Bahai-Database/main/Writings/added-writings.json")!

    /// The list format this version of the package reads.
    public static let format = 1

    /// Where the list is downloaded from.
    public let url: URL

    /// The file the copy is saved in.
    public let cacheFile: URL

    /// Saves the copy in the app group's shared folder, or, with no app group (or one the
    /// app isn't in), in the app's own Application Support folder.
    public init(appGroup: String?, url: URL = WritingUpdater.defaultURL) {
        self.init(folder: Self.folder(appGroup: appGroup), url: url)
    }

    /// Saves the copy in a folder of your choosing.
    public init(folder: URL, url: URL = WritingUpdater.defaultURL) {
        self.url = url
        cacheFile = folder.appendingPathComponent("BahaiDatabase", isDirectory: true)
            .appendingPathComponent("added-writings.json")
    }

    // MARK: The saved copy

    /// The added writings saved on this device: empty before the first download.
    public func cachedWritings() -> [Writing] {
        savedCopy()?.writings ?? []
    }

    /// When the list was last downloaded, or nil if never.
    public var lastChecked: Date? {
        savedCopy()?.checked
    }

    // MARK: Downloading

    /// Downloads the list if it hasn't been in the last `interval` seconds (six hours unless
    /// you say otherwise). Returns true when the added writings changed, so you can reload
    /// the widgets (`WidgetCenter.shared.reloadAllTimelines()`). Never throws: with no
    /// internet it just keeps the saved copy.
    @discardableResult
    public func refreshIfNeeded(every interval: TimeInterval = 6 * 60 * 60, session: URLSession = .shared) async -> Bool {
        if let lastChecked, Date().timeIntervalSince(lastChecked) < interval, lastChecked <= Date() {
            return false
        }
        let before = cachedWritings()
        guard let after = try? await refresh(session: session) else { return false }
        return before != after
    }

    /// Downloads the list now and saves it. Returns the added writings.
    @discardableResult
    public func refresh(session: URLSession = .shared) async throws -> [Writing] {
        let data: Data
        if url.isFileURL {
            // A list on this computer, for trying out a change before it goes online.
            data = try Data(contentsOf: url)
        } else {
            var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            request.setValue("application/json", forHTTPHeaderField: "Accept")
            let (downloaded, response) = try await session.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw UpdateError.badResponse(http.statusCode)
            }
            data = downloaded
        }
        let writings = try Self.read(data)
        try save(SavedCopy(checked: Date(), writings: writings))
        return writings
    }

    /// Reads a downloaded list, keeping only the writings that are fit to show. Throws when the
    /// file isn't a list this version understands.
    public static func read(_ data: Data) throws -> [Writing] {
        guard data.count <= maximumBytes else { throw UpdateError.tooLarge }
        let list: AddedList
        do {
            list = try JSONDecoder().decode(AddedList.self, from: data)
        } catch {
            throw UpdateError.unreadable(error)
        }
        // A later format may need a newer package; keep what's saved until the app updates.
        guard list.format <= format else { throw UpdateError.newerFormat(list.format) }
        var seen = Set<Int>()
        return list.writings.filter { writing in
            writing.startsOn.flatMap(WritingSchedule.day(from:)) != nil
                && !writing.size.isHiddenWords
                && !writing.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !writing.author.isEmpty
                && seen.insert(writing.id).inserted
        }
        .sorted { $0.id < $1.id }
    }

    public enum UpdateError: Error, Sendable {
        case badResponse(Int)
        case tooLarge
        case unreadable(any Error)
        case newerFormat(Int)
    }

    // MARK: Behind the scenes

    /// The biggest list it will read: far more than thousands of writings need.
    static let maximumBytes = 5_000_000

    /// The file on GitHub: a format number, then the writings.
    struct AddedList: Codable {
        var format: Int
        var writings: [Writing]
    }

    private struct SavedCopy: Codable {
        var checked: Date
        var writings: [Writing]
    }

    private func savedCopy() -> SavedCopy? {
        guard let data = try? Data(contentsOf: cacheFile) else { return nil }
        return try? JSONDecoder().decode(SavedCopy.self, from: data)
    }

    private func save(_ copy: SavedCopy) throws {
        try FileManager.default.createDirectory(at: cacheFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(copy).write(to: cacheFile, options: .atomic)
    }

    private static func folder(appGroup: String?) -> URL {
        #if canImport(Darwin)
        if let appGroup, let shared = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup) {
            return shared.appendingPathComponent("Library/Application Support", isDirectory: true)
        }
        #endif
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }
}
