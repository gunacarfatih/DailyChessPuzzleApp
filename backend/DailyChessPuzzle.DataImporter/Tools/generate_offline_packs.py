#!/usr/bin/env python3

import argparse
import csv
import hashlib
import json
from pathlib import Path

from validate_lichess_csv import (
    REQUIRED_FIELDS,
    validate_row,
)


ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
OFFLINE_ID_BASE = 1_100_000_000

PACK_SIZE = 2500
MIXED_PER_TIER = 500

TIERS = (
    ("beginner", 800, 1199),
    ("easy", 1200, 1599),
    ("intermediate", 1600, 1999),
    ("hard", 2000, 2399),
    ("expert", 2400, 3200),
)

PACK_NAMES = tuple(
    f"{name}-2500"
    for name, _, _ in TIERS
) + ("mixed-2500",)

LANGUAGES = ("tr", "en", "de", "fr", "es")

DEFAULT_CATALOG = (
    Path(__file__).resolve().parents[2]
    / "DailyChessPuzzleApi"
    / "OfflinePracticePacks"
    / "catalog.json"
)


def offline_id(lichess_id):
    if len(lichess_id) != 5:
        raise ValueError("Invalid Lichess ID length.")

    number = 0

    for char in lichess_id:
        number = number * 62 + ALPHABET.index(char)

    return OFFLINE_ID_BASE + number


def rating_tier(rating):
    for name, minimum, maximum in TIERS:
        if minimum <= rating <= maximum:
            return name

    return None


def selection_key(seed, group, puzzle_id):
    value = f"{seed}\0{group}\0{puzzle_id}"

    return (
        hashlib.sha256(value.encode("utf-8")).digest(),
        puzzle_id,
    )


def json_bytes(value):
    return json.dumps(
        value,
        ensure_ascii=False,
        separators=(",", ":"),
        allow_nan=False,
    ).encode("utf-8")


def load_catalog(path, version):
    catalog = json.loads(
        path.read_text(encoding="utf-8-sig")
    )

    if catalog["format"] != "checkrix-offline-catalog-v2":
        raise ValueError("Invalid base catalog format.")

    items = catalog["packs"]

    entries = {
        item["id"]: item
        for item in items
    }

    if (
        len(items) != len(PACK_NAMES)
        or set(entries) != set(PACK_NAMES)
    ):
        raise ValueError("Unexpected base catalog packs.")

    for name in PACK_NAMES:
        entry = entries[name]

        if version <= entry["version"]:
            raise ValueError(
                f"New version must exceed existing version: {name}"
            )

        names = entry["names"]

        if not all(
            isinstance(names.get(language), str)
            and names[language].strip()
            for language in LANGUAGES
        ):
            raise ValueError(
                f"Missing translations: {name}"
            )

    return entries


def load_candidates(source):
    groups = {
        name: []
        for name, _, _ in TIERS
    }

    seen = {}

    scanned = 0
    invalid = 0
    outside = 0
    duplicates = 0

    with source.open(
        "r",
        encoding="utf-8-sig",
        newline="",
    ) as csv_file:

        reader = csv.DictReader(csv_file)

        if (
            not reader.fieldnames
            or not REQUIRED_FIELDS.issubset(reader.fieldnames)
        ):
            raise ValueError("Required CSV headers are missing.")

        for row in reader:
            scanned += 1

            if None in row or not validate_row(row):
                invalid += 1
                continue

            rating = int(row["Rating"])

            tier = rating_tier(rating)

            if tier is None:
                outside += 1
                continue

            puzzle = {
                "puzzleId": offline_id(row["PuzzleId"]),
                "fen": row["FEN"],
                "moves": row["Moves"].split(),
                "rating": rating,
                "themes": sorted(set(row["Themes"].split())),
            }

            puzzle_id = puzzle["puzzleId"]

            if puzzle_id in seen:
                if seen[puzzle_id] != puzzle:
                    raise ValueError(
                        f"Conflicting source puzzle: {puzzle_id}"
                    )

                duplicates += 1
                continue

            seen[puzzle_id] = puzzle
            groups[tier].append(puzzle)

            if scanned % 10000 == 0:
                print(
                    f"Scanned: {scanned} | "
                    f"Eligible: {len(seen)}",
                    flush=True,
                )

    print()
    print(f"Scanned: {scanned}")
    print(f"Invalid: {invalid}")
    print(f"Outside package bands: {outside}")
    print(f"Duplicate rows: {duplicates}")

    for tier, puzzles in groups.items():
        print(f"{tier}: {len(puzzles)}")

    return groups


def select_packs(groups, seed):
    selected = {}
    mixed = []

    required = PACK_SIZE + MIXED_PER_TIER

    for tier, _, _ in TIERS:

        candidates = sorted(
            groups[tier],
            key=lambda puzzle: selection_key(
                seed,
                tier,
                puzzle["puzzleId"],
            ),
        )

        if len(candidates) < required:
            raise ValueError(
                f"Not enough valid puzzles in {tier}: "
                f"{len(candidates)}/{required}"
            )

        selected[f"{tier}-2500"] = candidates[:PACK_SIZE]

        mixed.extend(
            candidates[PACK_SIZE:required]
        )

    selected["mixed-2500"] = sorted(
        mixed,
        key=lambda puzzle: selection_key(
            seed,
            "mixed",
            puzzle["puzzleId"],
        ),
    )

    all_ids = set()

    for name in PACK_NAMES:
        puzzles = selected[name]

        if len(puzzles) != PACK_SIZE:
            raise ValueError(
                f"Invalid package size: {name}"
            )

        for puzzle in puzzles:
            puzzle_id = puzzle["puzzleId"]

            if puzzle_id in all_ids:
                raise ValueError(
                    f"Duplicate puzzle across packs: {puzzle_id}"
                )

            all_ids.add(puzzle_id)

    if len(all_ids) != 15000:
        raise ValueError("Invalid total puzzle count.")

    for tier, _, _ in TIERS:
        count = sum(
            rating_tier(puzzle["rating"]) == tier
            for puzzle in selected["mixed-2500"]
        )

        if count != MIXED_PER_TIER:
            raise ValueError(
                f"Mixed package distribution error: {tier}"
            )

    return selected


def build_artifacts(selected, previous, version):
    artifacts = {}
    catalog_entries = []

    for name in PACK_NAMES:

        document = {
            "format": "checkrix-offline-v2",
            "id": name,
            "version": version,
            "puzzles": selected[name],
        }

        data = json_bytes(document)

        if not 0 < len(data) <= 5_000_000:
            raise ValueError(
                f"Pack exceeds client size limit: {name}"
            )

        filename = f"{name}-{version}.json"

        artifacts[filename] = data

        catalog_entries.append({
            "id": name,
            "version": version,
            "names": previous[name]["names"],
            "count": len(selected[name]),
            "sizeBytes": len(data),
            "sha256": hashlib.sha256(data).hexdigest(),
        })

    catalog = {
        "format": "checkrix-offline-catalog-v2",
        "packs": catalog_entries,
    }

    artifacts["catalog.json"] = json_bytes(catalog)

    return artifacts, catalog


def publish_to_output_directory(output, artifacts, catalog):
    # A new directory is required. Never overwrite old packs.
    output.mkdir(parents=True, exist_ok=False)

    for filename, data in artifacts.items():
        if filename == "catalog.json":
            continue

        with (output / filename).open("xb") as file:
            file.write(data)

    for entry in catalog["packs"]:

        filename = (
            f'{entry["id"]}-{entry["version"]}.json'
        )

        data = (output / filename).read_bytes()

        if len(data) != entry["sizeBytes"]:
            raise ValueError(
                f"Written file size mismatch: {filename}"
            )

        if hashlib.sha256(data).hexdigest() != entry["sha256"]:
            raise ValueError(
                f"Written file checksum mismatch: {filename}"
            )

        print(f"[OK] {filename}: {entry['count']} puzzles")

    # Publish the catalog only after all package files are verified.
    with (output / "catalog.json").open("xb") as file:
        file.write(artifacts["catalog.json"])


def main():
    parser = argparse.ArgumentParser(
        description="Build six Checkrix offline puzzle packs."
    )

    parser.add_argument(
        "--input",
        required=True,
        type=Path,
        help="CSV export containing active Lichess puzzles.",
    )

    parser.add_argument(
        "--output",
        required=True,
        type=Path,
        help="New output directory.",
    )

    parser.add_argument(
        "--version",
        required=True,
        type=int,
    )

    parser.add_argument(
        "--seed",
        default="checkrix-offline-packs",
    )

    parser.add_argument(
        "--catalog",
        type=Path,
        default=DEFAULT_CATALOG,
        help="Latest published catalog.",
    )

    args = parser.parse_args()

    if not 1 <= args.version <= 2147483647:
        parser.error("Invalid package version.")

    output = args.output.resolve()
    published_root = args.catalog.resolve().parent

    if output.exists():
        parser.error("Output directory already exists.")

    if (
        output == published_root
        or published_root in output.parents
    ):
        parser.error(
            "Output must be outside the published pack directory."
        )

    previous = load_catalog(
        args.catalog,
        args.version,
    )

    groups = load_candidates(args.input)

    selected = select_packs(
        groups,
        args.seed,
    )

    artifacts, catalog = build_artifacts(
        selected,
        previous,
        args.version,
    )

    publish_to_output_directory(
        output,
        artifacts,
        catalog,
    )

    print()
    print("========== RESULT ==========")
    print("Packages: 6")
    print("Unique puzzles: 15000")
    print("Duplicate puzzles: 0")
    print(f"Version: {args.version}")
    print(f"Output: {output}")
    print("[OK] SHA-256 verification completed.")


if __name__ == "__main__":
    main()
