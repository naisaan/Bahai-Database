# Bahá’í Database

The writings behind the widgets of the Bahá’í Faith Prayer Book app, as a Swift Package that
any of Naisaan's apps can use.

- **The Writings** of the Báb and Bahá’u’lláh (442 passages, exactly as in the Bahá’í
  Reference Library) and **The Hidden Words** in English and 53 other languages.
- **The same writing everywhere.** A new writing comes at 5 AM and 5 PM. Every device, in
  every app that uses this package, shows the same writing for the same widget size, so
  friends can ask "did you see this evening's writing?"
- **New writings without an app update.** Add them to
  [`Writings/added-writings.json`](Writings/added-writings.json) with the day they start. The
  apps download the list and keep a copy, so widgets still work with no internet.

The picks are exactly the ones Prayer Book 1.1 makes today (the tests check every widget size
for 400 days against the app's own code), so moving the app over to this package changes
nothing on anyone's Home Screen.

## Adding a new writing

See [docs/ADDING-WRITINGS.md](docs/ADDING-WRITINGS.md). In short:

```sh
python3 scripts/add-writing.py --text "…" --author "Bahá’u’lláh" \
    --source "Gleanings from the Writings of Bahá’u’lláh" --starts-on 2027-03-21
git commit -am "Add a writing for Naw-Rúz" && git push
```

GitHub runs the tests after each push. A green check means the apps will accept the list.

## Using it in an app

In Xcode: **File › Add Package Dependencies…**, paste
`https://github.com/naisaan/Bahai-Database`, and add the **BahaiDatabase** library to the app
and to its widget extension.

```swift
import BahaiDatabase

// The app and its widgets share an app group, so they share the downloaded list.
let updater = WritingUpdater(appGroup: "group.com.naisaan.prayerbook")

// In the widget's timeline (and when the app opens): download the list at most every 6 hours.
await updater.refreshIfNeeded()

let library = WritingLibrary.cached(hiddenWordsLanguage: "fr", updater: updater)
let size = WritingSize(.medium, hiddenWords: false, level: .standard)
let writing = library.writing(for: size, at: .now)        // this round's writing
let next = WritingSchedule.start(ofRound: WritingSchedule.round(at: .now) + 1)  // when it changes
```

## How it works

| File | What it does |
| --- | --- |
| `Sources/BahaiDatabase/Writing.swift` | One writing: text, author, book, size, and for added ones the day it starts. |
| `Sources/BahaiDatabase/WritingSize.swift` | The widget sizes (with Larger Text and Hidden Words versions), each with its own fixed shuffle seed. |
| `Sources/BahaiDatabase/WritingLibrary.swift` | All the writings, and which ones each widget size goes through. |
| `Sources/BahaiDatabase/WritingSchedule.swift` | Which writing shows in each half day ("round"): a shuffle from a fixed formula, the same on every device. |
| `Sources/BahaiDatabase/WritingUpdater.swift` | Downloads the online list and keeps a copy in the app group. |
| `Sources/BahaiDatabase/Resources/` | The bundled writings (`writings.json`) and The Hidden Words (`hidden-words*.json`). |
| `Writings/added-writings.json` | The online list of new writings. |

**Seasons.** Each widget size goes through its writings in a shuffled order, then reshuffles.
On the morning a new writing starts, the sizes it belongs to begin a new "season": a fresh
shuffle with the new writings first, so everyone sees them within the next few rounds.
Writings whose day hasn't come yet are ignored, so a writing added for next month changes
nothing today.

**Never change** a bundled writing's id or `WritingSize`'s seeds and names: widgets already on
Home Screens would jump to other writings.
