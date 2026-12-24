#!/usr/bin/env python3
"""Add a writing to Writings/added-writings.json, the online list the apps download.

Run it from the repository folder in Terminal, for example:

    python3 scripts/add-writing.py \
        --text "The earth is but one country, and mankind its citizens." \
        --author "Bahá’u’lláh" \
        --source "Gleanings from the Writings of Bahá’u’lláh" \
        --starts-on 2027-03-21

Copy the text exactly from the Bahá’í Reference Library. The script picks the widget size
from the text's length and gives the writing an id made from its words. Then run
`swift test` (or push and let GitHub check it) before the day comes.
"""
import argparse
import datetime
import hashlib
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
LIST = ROOT / "Writings" / "added-writings.json"
BUNDLED = ROOT / "Sources" / "BahaiDatabase" / "Resources"


def size_for(text):
    # The same lengths as the writings that came with the package.
    n = len(text)
    if n <= 130:
        return "small"
    if n <= 300:
        return "medium"
    if n <= 650:
        return "large"
    return "extraLarge"


def id_for(text, taken):
    letters = re.sub(r"\W", "", text.lower())
    number = int(hashlib.sha256(letters.encode("utf-8")).hexdigest(), 16) % 2_000_000_000 + 10_000_000
    while number in taken:
        number += 1
    return number


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--text", required=True)
    parser.add_argument("--author", required=True, help="Bahá’u’lláh or The Báb")
    parser.add_argument("--source", required=True, help="The book, as in the Reference Library")
    parser.add_argument("--starts-on", required=True, help="First day it shows, like 2027-03-21")
    parser.add_argument("--size", choices=["small", "medium", "large", "extraLarge"], help="Only to override the length rule")
    args = parser.parse_args()

    text = args.text.strip()
    try:
        day = datetime.date.fromisoformat(args.starts_on)
    except ValueError:
        sys.exit("--starts-on must look like 2027-03-21")
    if day < datetime.date.today() + datetime.timedelta(days=7):
        print("Note: give phones at least a week to download a new writing before its day,"
              " or some will show a different writing than others for a while.")

    data = json.loads(LIST.read_text(encoding="utf-8"))
    taken = {w["id"] for w in data["writings"]}
    for name in ("writings.json", "hidden-words.json"):
        taken |= {w["id"] for w in json.loads((BUNDLED / name).read_text(encoding="utf-8"))}
    letters = re.sub(r"\W", "", text.lower())
    for name in ("writings.json",):
        for w in json.loads((BUNDLED / name).read_text(encoding="utf-8")):
            if re.sub(r"\W", "", w["text"].lower()) == letters:
                sys.exit(f"This writing is already in the package (id {w['id']}).")
    for w in data["writings"]:
        if re.sub(r"\W", "", w["text"].lower()) == letters:
            sys.exit(f"This writing is already in the list (id {w['id']}).")

    writing = {
        "id": id_for(text, taken),
        "text": text,
        "author": args.author,
        "source": args.source,
        "size": args.size or size_for(text),
        "startsOn": day.isoformat(),
    }
    data["writings"].append(writing)
    data["writings"].sort(key=lambda w: (w["startsOn"], w["id"]))
    LIST.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Added {writing['id']} ({writing['size']}), starting {writing['startsOn']}.")


if __name__ == "__main__":
    main()
