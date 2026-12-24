import Foundation

/// Which widget a writing is for, by its length: the short ones fit the small widget, and only
/// the longest go on the large one. The extra large widget (on iPad) gets the very longest,
/// over 650 characters, together with the longer large ones.
///
/// Each widget at each size goes through its own list of writings, and each widget draws its
/// quote as big as fits, so shorter writings come out in bigger text. With Larger Text
/// (on unless turned off in Widgets), every size takes shorter writings than standard: the
/// "Larger" sizes, or the "Largest" when the iPhone's Text Size is set bigger than usual.
public enum WritingSize: String, Codable, CaseIterable, Sendable {
    /// The Bahá’í Writings widget at standard text size.
    case small, medium, large, extraLarge
    /// The Adjusted Size widget of earlier 1.1 builds (taken out on 21 Nov 2026). Kept so
    /// the writings it showed still list in Previous Quotes.
    case smallLonger, mediumLonger, largeShorter, extraLargeShorter
    /// The Hidden Words widget at standard text size.
    case hiddenSmall, hiddenMedium, hiddenLarge, hiddenExtraLarge
    /// The Bahá’í Writings with Larger Text: bigger, then bigger still.
    case smallLarger, mediumLarger, largeLarger, extraLargeLarger
    case smallLargest, mediumLargest, largeLargest, extraLargeLargest
    /// The Hidden Words with Larger Text.
    case hiddenSmallLarger, hiddenMediumLarger, hiddenLargeLarger, hiddenExtraLargeLarger
    case hiddenSmallLargest, hiddenMediumLargest, hiddenLargeLargest, hiddenExtraLargeLargest

    /// The widget's size on the Home Screen.
    public enum Shape: Sendable, CaseIterable {
        case small, medium, large, extraLarge
    }

    /// How big the text comes out: standard, larger (Larger Text), or larger still
    /// (Larger Text with the iPhone's Text Size set bigger than usual).
    public enum TextLevel: Int, Sendable {
        case standard, larger, largest
    }

    public init(_ shape: Shape, hiddenWords: Bool, level: TextLevel) {
        let all: [WritingSize] = switch (hiddenWords, level) {
        case (false, .standard): [.small, .medium, .large, .extraLarge]
        case (false, .larger): [.smallLarger, .mediumLarger, .largeLarger, .extraLargeLarger]
        case (false, .largest): [.smallLargest, .mediumLargest, .largeLargest, .extraLargeLargest]
        case (true, .standard): [.hiddenSmall, .hiddenMedium, .hiddenLarge, .hiddenExtraLarge]
        case (true, .larger): [.hiddenSmallLarger, .hiddenMediumLarger, .hiddenLargeLarger, .hiddenExtraLargeLarger]
        case (true, .largest): [.hiddenSmallLargest, .hiddenMediumLargest, .hiddenLargeLargest, .hiddenExtraLargeLargest]
        }
        self = all[Shape.allCases.firstIndex(of: shape) ?? 0]
    }

    public var shape: Shape {
        switch self {
        case .small, .smallLonger, .hiddenSmall, .smallLarger, .smallLargest, .hiddenSmallLarger, .hiddenSmallLargest: .small
        case .medium, .mediumLonger, .hiddenMedium, .mediumLarger, .mediumLargest, .hiddenMediumLarger, .hiddenMediumLargest: .medium
        case .large, .largeShorter, .hiddenLarge, .largeLarger, .largeLargest, .hiddenLargeLarger, .hiddenLargeLargest: .large
        case .extraLarge, .extraLargeShorter, .hiddenExtraLarge, .extraLargeLarger, .extraLargeLargest, .hiddenExtraLargeLarger, .hiddenExtraLargeLargest: .extraLarge
        }
    }

    public var isHiddenWords: Bool { rawValue.hasPrefix("hidden") }

    /// A different starting point for each size's shuffle, so the sizes don't move in step.
    /// The first ones are fixed numbers that must never change, or widgets already on a Home
    /// Screen would jump to other writings; the later ones come from their names.
    public var seed: UInt64 {
        switch self {
        case .small: 0x5141_4C4C_5F31_3935
        case .medium: 0x4D45_4449_554D_3139
        case .large: 0x4C41_5247_455F_3935
        case .extraLarge: 0x5845_4C41_5247_4539
        case .smallLonger: 0x534D_4C4C_4F4E_4731
        case .mediumLonger: 0x4D45_444C_4F4E_4732
        case .largeShorter: 0x4C41_5253_484F_5233
        case .extraLargeShorter: 0x584C_5348_4F52_5434
        case .hiddenSmall: 0x4857_534D_414C_4C31
        case .hiddenMedium: 0x4857_4D45_4449_5532
        case .hiddenLarge: 0x4857_4C41_5247_4533
        case .hiddenExtraLarge: 0x4857_584C_4152_4734
        // The small Hidden Words take the same writings with a bigger Text Size (see
        // WritingLibrary), so in the same order too: changing Text Size leaves the quote as it is.
        case .hiddenSmallLargest: WritingSize.hiddenSmallLarger.seed
        default:
            // FNV-1a of the name: the same on every iPhone.
            rawValue.utf8.reduce(0xCBF2_9CE4_8422_2325 as UInt64) { ($0 ^ UInt64($1)) &* 0x100_0000_01B3 }
        }
    }
}
