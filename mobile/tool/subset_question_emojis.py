"""Build the color emoji font used by the question options."""

import argparse
import json
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont


def catalog_emojis(catalog):
    emojis = set()
    for path in catalog.glob("*.json"):
        for question in json.loads(path.read_text(encoding="utf-8")).get("questions", []):
            for option in question.get("options", []):
                prefix, separator, _ = option["label"].partition(" ")
                if separator and prefix and not prefix[0].isalnum():
                    emojis.add(prefix)
    return sorted(emojis)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="upstream Noto-COLRv1.ttf")
    args = parser.parse_args()
    assets = Path(__file__).resolve().parents[1] / "assets"
    output = assets / "fonts" / "PillaraEmoji.ttf"
    emojis = catalog_emojis(assets / "catalog")
    if not emojis:
        parser.error("no emoji prefixes were found in the catalog")

    with TTFont(args.source, recalcTimestamp=False) as font:
        cmap = font.getBestCmap()
        missing = [emoji for emoji in emojis if ord(emoji[0]) not in cmap]
        if missing:
            parser.error(f"source font is missing catalog emojis: {', '.join(missing)}")
        if "COLR" not in font:
            parser.error("use the Noto COLRv1 color font")

        options = subset.Options()
        options.name_IDs = ["*"]
        shrink = subset.Subsetter(options=options)
        shrink.populate(text="".join(emojis))
        shrink.subset(font)

        names = {
            1: "Pillara Emoji",
            3: "Pillara Emoji Regular",
            4: "Pillara Emoji Regular",
            6: "PillaraEmoji-Regular",
            16: "Pillara Emoji",
            21: "Pillara Emoji",
        }
        for entry in font["name"].names:
            if entry.nameID in names:
                entry.string = names[entry.nameID]
        font.save(output)
    print(f"{len(emojis)} emojis, {output.stat().st_size:,} bytes")


if __name__ == "__main__":
    main()
