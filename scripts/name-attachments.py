"""Names the screen tour's exported attachments after the screen they show and drops everything else.

xcresulttool exports attachments under generated names with a manifest of what each was called; this renames
`screen-12-home_0_<id>.png` to `screen-12-home.png`, and the tree, audit, and cut-off text alike.
Usage: name-attachments.py <export folder>
"""
import json
import pathlib
import re
import sys

KEPT = re.compile(r"^((?:screen|tree|audit|cut)-[\w-]+?)(?:_\d+_[0-9A-F-]+)?(\.\w+)?$")


def main():
    folder = pathlib.Path(sys.argv[1])
    manifest = folder / "manifest.json"
    kept = set()
    for test in json.loads(manifest.read_text()):
        for attachment in test["attachments"]:
            exported = folder / attachment["exportedFileName"]
            match = KEPT.match(attachment["suggestedHumanReadableName"])
            if not match or not exported.exists():
                continue
            extension = exported.suffix or (".png" if match.group(1).startswith("screen-") else ".txt")
            target = folder / f"{match.group(1)}{extension}"
            exported.rename(target)
            kept.add(target)
    for path in folder.iterdir():
        if path not in kept:
            path.unlink()


if __name__ == "__main__":
    main()
