# Adding a new writing

New writings go in `Writings/added-writings.json`. The apps download that file (at most every
six hours, and whenever their widgets refresh) and show each new writing from 5 AM on its
start day.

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
3. Commit and push. On GitHub, the commit gets a green check when the list is fine, or a red
   X with the reason.

## Rules

- **Pick a start day at least a week away.** Phones need time to download the list. A phone
  that hasn't downloaded it yet shows the old order until it does.
- **Don't change or delete a writing after its day has come.** Its widget size would start
  over with a different order. Before its day, changes are fine.
- **Don't change a writing's id** once it's pushed.
- Several writings can share a start day. They then show first, one each round, on the widget
  sizes they fit.
- Only the Writings of the Báb and Bahá’u’lláh, in English, go in the online list. New Hidden
  Words languages come with a new version of the package instead.

## Moving writings into the package

Once in a while the added writings can be copied into
`Sources/BahaiDatabase/Resources/writings.json` with their `startsOn` kept, for apps that
haven't downloaded the list yet. Keep them in the online list too: nothing changes when a
writing is in both.
