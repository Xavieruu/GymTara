"""Rebuild the English text catalog. No third-party media is fetched."""
import json
from collections import Counter
from pathlib import Path
from urllib.request import urlopen

REVISION = "7455efae41b330c265e7cd4b78dfa848e7ce5ebd"
BASE = f"https://raw.githubusercontent.com/hasaneyldrm/exercises-dataset/{REVISION}/"
OUT = Path(__file__).resolve().parents[1] / "assets/exercises"


def fetch(path):
    with urlopen(BASE + path, timeout=45) as response:
        return response.read().decode("utf8")


def main():
    records = json.loads(fetch("data/exercises.json"))
    assert len(records) == len({r["id"] for r in records}) == 1324
    names = Counter(r["name"].strip().casefold() for r in records)
    rows = []
    for r in records:
        name = r["name"].strip()
        if names[name.casefold()] > 1:
            name += f' (#{r["id"]})'
        steps = r["instruction_steps"]["en"]
        assert steps and all(isinstance(s, str) and s.strip() for s in steps)
        rows.append(dict(id=r["id"], name=name[0].upper() + name[1:],
                         body=r["body_part"], target=r["target"],
                         equipment=r["equipment"], secondary=r["secondary_muscles"],
                         steps=steps))
    rows.sort(key=lambda row: row["name"].casefold())
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "LICENSE.txt").write_text(fetch("LICENSE"), encoding="utf8")
    (OUT / "catalog.json").write_text(
        "[\n" + ",\n".join(json.dumps(row, ensure_ascii=False) for row in rows) + "\n]\n",
        encoding="utf8")


if __name__ == "__main__":
    main()
