import Foundation

/// When each writing shows. A new one comes at 5 AM and at 5 PM, the reader's own time: each of
/// these half days is a "round", counted from 5 AM on 1 January 2026.
///
/// Each widget size goes through its writings in a shuffled order, then shuffles them again and
/// starts over. The shuffles come from a fixed formula rather than the device's own random
/// numbers, so every device, in every app that uses this package, shows the same writing in
/// the same round: friends using the same widget size see the same writing each morning and
/// evening, wherever they live.
///
/// New writings (from the online list, see `WritingUpdater`) join on their `startsOn` day.
/// That morning a new "season" begins for each widget size they belong to: the writings are
/// shuffled afresh, with the new ones first, so they show in the next few rounds. Before the
/// first new writing's day, everything is exactly as it was in Prayer Book 1.1.
public enum WritingSchedule {
    /// The hours a new writing arrives.
    public static let morningHour = 5
    public static let eveningHour = 17

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    private static var firstDay: Date {
        calendar.date(from: DateComponents(year: 2026, month: 1, day: 1))!
    }

    /// The round a moment falls in. Before 5 AM it's still the evening before.
    public static func round(at date: Date) -> Int {
        let calendar = calendar
        let days = calendar.dateComponents([.day], from: firstDay, to: calendar.startOfDay(for: date)).day ?? 0
        let hour = calendar.component(.hour, from: date)
        if hour < morningHour { return days * 2 - 1 }
        return hour < eveningHour ? days * 2 : days * 2 + 1
    }

    /// When a round starts: 5 AM or 5 PM on its day.
    public static func start(ofRound round: Int) -> Date {
        let calendar = calendar
        let day = Int((Double(round) / 2).rounded(.down))
        let isEvening = round - day * 2 == 1
        let date = calendar.date(byAdding: .day, value: day, to: firstDay)!
        return calendar.date(bySettingHour: isEvening ? eveningHour : morningHour, minute: 0, second: 0, of: date)!
    }

    /// Whether a round is an evening one, for "this evening's writing".
    public static func isEvening(_ round: Int) -> Bool {
        ((round % 2) + 2) % 2 == 1
    }

    /// The writing a widget size shows in a round.
    public static func writing(for size: WritingSize, round: Int, in library: WritingLibrary) -> Writing? {
        let pool = library.writings(for: size)
        // The latest day new writings joined this size, up to this round. Writings whose day
        // hasn't come yet are left out.
        let seasonStart = pool.lazy.map(\.firstRound).filter { $0 != .min && $0 <= round }.max()
        let writings = pool.filter { $0.firstRound <= round }
        guard !writings.isEmpty else { return nil }
        let count = writings.count

        // The first season, from 1 January 2026, counts its rounds from then and mixes nothing
        // into the shuffle, so it matches Prayer Book 1.1 exactly. Later ones count from their
        // own first morning and mix that day into the shuffle.
        let roundInSeason = round - (seasonStart ?? 0)
        let salt = seasonStart.map(salt(forSeasonStartingAt:)) ?? 0

        // Rounds before the first day count backwards through the same cycles.
        let cycle = Int((Double(roundInSeason) / Double(count)).rounded(.down))
        let position = roundInSeason - cycle * count
        var order = order(count: count, size: size, cycle: cycle, salt: salt)
        if let seasonStart, cycle == 0 {
            // A season's first pass starts with the writings that just arrived.
            let isNew = writings.map { $0.firstRound == seasonStart }
            order = order.filter { isNew[$0] } + order.filter { !isNew[$0] }
        }
        return writings[order[position]]
    }

    /// The order of one pass through `count` writings: the same on every device. `salt` is 0
    /// in the first season.
    public static func order(count: Int, size: WritingSize, cycle: Int, salt: UInt64 = 0) -> [Int] {
        var generator = SplitMix64(seed: size.seed ^ salt ^ (UInt64(bitPattern: Int64(cycle)) &* 0x9E37_79B9_7F4A_7C15))
        var indices = Array(0..<count)
        // Fisher–Yates, with the generator above in place of the system's random numbers.
        if count > 1 {
            for i in stride(from: count - 1, to: 0, by: -1) {
                let j = Int(generator.next() % UInt64(i + 1))
                indices.swapAt(i, j)
            }
        }
        return indices
    }

    /// What a later season mixes into its shuffles, from its first round.
    static func salt(forSeasonStartingAt round: Int) -> UInt64 {
        var generator = SplitMix64(seed: UInt64(bitPattern: Int64(round)) ^ 0x5345_4153_4F4E_5321)
        return generator.next() | 1
    }

    // MARK: Days

    /// The days from 1 January 2026 to a day written "2027-03-21", the same in every time
    /// zone; nil when it can't be read.
    static func day(from text: String) -> Int? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (1...12).contains(month), (1...31).contains(day)
        else { return nil }
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let components = DateComponents(year: year, month: month, day: day)
        guard utc.dateComponents([.year, .month, .day], from: utc.date(from: components)!) == components,
              let start = utc.date(from: DateComponents(year: 2026, month: 1, day: 1)),
              let date = utc.date(from: components)
        else { return nil }
        return utc.dateComponents([.day], from: start, to: date).day
    }

    /// The morning round of a day counted from 1 January 2026.
    static func round(ofMorning day: Int) -> Int { day * 2 }
}

/// A small, well-known random number formula (SplitMix64). Given the same starting number it
/// gives the same numbers on every device, which is the point.
public struct SplitMix64: Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
