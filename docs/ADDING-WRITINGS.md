# Adding a new writing

All writings live in `Sources/BahaiDatabase/Resources/writings.json`, inside the package, on
the device. A new writing shows from 5 AM on its start day, in every app that has the updated
package.

## Steps

1. Copy the passage **exactly** from the Bahá’í Reference Library (bahai.org/library),
   with its curly quotes and accents.
2. In Terminal, in this repository's folder, run:

   ```sh
   python3 scripts/add-writing.py \
       --text "PASTE THE PASSAGE HERE" \
       --author "Bahá’u’lláh" \
       --source "Gleanings from the Writings of Bahá’u’lláh" \
       --starts-on 2027-03-21
   ```

   The author is `Bahá’u’lláh` or `The Báb`, spelled like that. The script picks the widget
   size from the length (small up to 130 letters, medium up to 300, large up to 650, extra
   large above), makes an id, and refuses a writing that's already there.
3. Commit and push. On GitHub, the commit gets a green check when the writings are fine, or
   a red X with the reason.
4. In each app's Xcode project: **File › Packages › Update to Latest Package Versions**, then
   release the app as usual.

## Rules

- **Pick a start day far enough away for every app to ship its update first.** Until an app's
  update is out, it doesn't know the new writing, and from the start day it would show
  different writings than the apps that do.
- **Don't change or delete a writing after its day has come.** Its widget size would start
  over with a different order.
- **Don't change a writing's id**, ever.
- Several writings can share a start day. They then show first, one each round, on the widget
  sizes they fit.
