# Bahá’í Database

The writings behind the widgets of the Bahá’í Faith Prayer Book app, as a Swift Package that
any of Naisaan's apps can use. Change something here once and every app that uses the
package gets the same change.

- **The Writings** of the Báb and Bahá’u’lláh (442 passages, exactly as in the Bahá’í
  Reference Library) and **The Hidden Words** in English and 53 other languages.
- **Everything is stored on the device.** Nothing is ever downloaded, and the package never
  goes online.
- **The same writing everywhere.** A new writing comes at 5 AM and 5 PM. Every device, in
  every app that uses this package, shows the same writing for the same widget size, so
  friends can ask "did you see this evening's writing?"

The picks are exactly the ones Prayer Book 1.1 made before it moved over to this package (the
tests check every widget size for 400 days against the app's old code), so nothing changed on
anyone's Home Screen.

## Adding a new writing

See [docs/ADDING-WRITINGS.md](docs/ADDING-WRITINGS.md). In short:

```sh
python3 scripts/add-writing.py --text "…" --author "Bahá’u’lláh" \
    --source "Gleanings from the Writings of Bahá’u’lláh" --starts-on 2027-03-21
git commit -am "Add a writing for Naw-Rúz" && git push
```

GitHub runs the tests after each push: a green check means the writings are fine. Each app
then picks it up when its package is updated in Xcode and a new version of the app is
released.

## Using it in an app

In Xcode: **File › Add Package Dependencies…**, paste
`https://github.com/naisaan/Bahai-Database`, choose the **main** branch, and add the
**BahaiDatabase** library to the app and to its widget extension. To pick up changes later:
**File › Packages › Update to Latest Package Versions**.

```swift
import BahaiDatabase

let library = WritingLibrary(hiddenWordsLanguage: "fr")   // nil for English
let size = WritingSize(.medium, hiddenWords: false, level: .standard)
let writing = library.writing(for: size, at: .now)        // this half day's writing
let next = WritingSchedule.start(ofRound: WritingSchedule.round(at: .now) + 1)  // when it changes
```

## How it works

| File | What it does |
| --- | --- |
| `Sources/BahaiDatabase/Writing.swift` | One writing: text, author, book, size, and for later additions the day it starts. |
| `Sources/BahaiDatabase/WritingSize.swift` | The widget sizes (with Larger Text and Hidden Words versions), each with its own fixed shuffle seed. |
| `Sources/BahaiDatabase/WritingLibrary.swift` | All the writings, and which ones each widget size goes through. |
| `Sources/BahaiDatabase/WritingSchedule.swift` | Which writing shows in each half day ("round"): a shuffle from a fixed formula, the same on every device. |
| `Sources/BahaiDatabase/Resources/` | The writings (`writings.json`) and The Hidden Words (`hidden-words*.json`). |
| `scripts/add-writing.py` | Adds a writing to `writings.json`. |

**Seasons.** Each widget size goes through its writings in a shuffled order, then reshuffles.
On the morning a newly added writing starts, the sizes it belongs to begin a new "season": a
fresh shuffle with the new writings first, so everyone sees them within the next few rounds.
Writings whose day hasn't come yet are ignored, so a writing added for next month changes
nothing today.

**Never change** an existing writing's id, or `WritingSize`'s seeds and names: widgets
already on Home Screens would jump to other writings.
