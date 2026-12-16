"""Restore pinned premade character sources without overwriting local edits."""
from hashlib import sha256
import json
from pathlib import Path
from urllib.request import urlopen

repo = Path(__file__).resolve().parents[1]
stock = repo / "build"
base = "https://raw.githubusercontent.com/memoriesrohit/avatar-studio/2fd9ec82fbe1613d40ae38aadcca3f410725f740/"


def read(name):
    return json.loads((repo / "docs" / name).read_text(encoding="utf8"))


def fetch(folder, name, url, digest):
    assert Path(name).name == name and url.startswith("https://raw.githubusercontent.com/")
    path = folder / name
    exists = path.exists()
    data = path.read_bytes() if exists else urlopen(url, timeout=60).read()
    if sha256(data).hexdigest() != digest:
        raise ValueError(f"Checksum mismatch for {path}. Local files left intact.")
    if not exists:
        folder.mkdir(parents=True, exist_ok=True)
        with path.open("xb") as handle:
            handle.write(data)


if __name__ == "__main__":
    import sys

    if "--professions" in sys.argv:
        files = read("profession-sources.json")
        for row in files:
            relative = Path(row["file"])
            if relative.anchor or ".." in relative.parts:
                raise ValueError(relative)
            fetch(stock / "rocketbox-professions" / relative.parent, relative.name, row["url"], row["sha256"])
        print(f"Verified {len(files)} Rocketbox profession files including MIT notice")
        sys.exit(0)

    folder = stock / "rocketbox-extra"
    for name, url, digest in read("npc-notices.json"):
        fetch(folder / "Studio", name, url, digest)
    people = read("civilians-extra.json")
    for row in people:
        fetch(folder, row["file"], base + "models/" + row["file"], row["sha256"])
    animals = read("creature-sources.json")["assets"]
    for row in animals:
        fetch(stock / "creature-scout", row["file"], row["url"], row["sha256"])
    actors = read("settler-sources.json")
    for name, row in actors.items():
        fetch(stock / "settler-scout", name, row["url"], row["sha256"])
    field = read("field-cast.json")["assets"]
    for row in field:
        fetch(stock / "field-cast", row["file"], row["url"], row["sha256"])
    print(f"Verified {len(people)+len(animals)+len(actors)+len(field)} source models and three notices")
