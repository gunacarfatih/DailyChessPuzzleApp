import hashlib
import json
import tempfile
import unittest
from pathlib import Path

from generate_offline_packs import (
    LANGUAGES,
    PACK_NAMES,
    TIERS,
    build_artifacts,
    load_catalog,
    offline_id,
    publish_to_output_directory,
    rating_tier,
    select_packs,
)

from validate_lichess_csv import validate_row


FEN = (
    "rnbqkbnr/pppppppp/8/8/8/8/"
    "PPPPPPPP/RNBQKBNR w KQkq - 0 1"
)


def valid_row():
    return {
        "PuzzleId": "Ab123",
        "FEN": FEN,
        "Moves": "e2e4 e7e5",
        "Rating": "399",
        "Popularity": "5",
        "Themes": "opening",
    }


def candidate_groups():
    groups = {}
    index = 0

    for tier, minimum, _ in TIERS:
        groups[tier] = []

        for _ in range(3000):
            groups[tier].append({
                "puzzleId": 1100000000 + index,
                "fen": FEN,
                "moves": ["e2e4", "e7e5"],
                "rating": minimum,
                "themes": ["opening"],
            })

            index += 1

    return groups


def catalog_entries():
    return {
        name: {
            "id": name,
            "version": 1,
            "names": {
                language: name
                for language in LANGUAGES
            },
        }
        for name in PACK_NAMES
    }


class OfflinePackToolsTests(unittest.TestCase):

    def test_valid_low_rating_puzzle(self):
        self.assertTrue(validate_row(valid_row()))

    def test_illegal_chess_move_is_rejected(self):
        row = valid_row()
        row["Moves"] = "e2e5 e7e5"
        self.assertFalse(validate_row(row))

    def test_invalid_chess_position_is_rejected(self):
        row = valid_row()
        row["FEN"] = "8/8/8/8/8/8/8/8 w - - 0 1"
        self.assertFalse(validate_row(row))

    def test_stable_case_sensitive_offline_ids(self):
        self.assertEqual(
            offline_id("00000"),
            1100000000,
        )

        self.assertEqual(
            offline_id("0000A"),
            1100000010,
        )

        self.assertEqual(
            offline_id("0000a"),
            1100000036,
        )

        self.assertEqual(
            offline_id("zzzzz"),
            2016132831,
        )

    def test_rating_boundaries(self):
        cases = {
            799: None,
            800: "beginner",
            1199: "beginner",
            1200: "easy",
            1599: "easy",
            1600: "intermediate",
            1999: "intermediate",
            2000: "hard",
            2399: "hard",
            2400: "expert",
            3200: "expert",
            3201: None,
        }

        for rating, expected in cases.items():
            with self.subTest(rating=rating):
                self.assertEqual(
                    rating_tier(rating),
                    expected,
                )

    def test_selection_is_deterministic_and_unique(self):
        groups = candidate_groups()

        first = select_packs(
            groups,
            "deterministic-test",
        )

        reversed_groups = {
            name: list(reversed(items))
            for name, items in groups.items()
        }

        second = select_packs(
            reversed_groups,
            "deterministic-test",
        )

        self.assertEqual(first, second)
        self.assertEqual(len(first), 6)

        ids = []

        for items in first.values():
            self.assertEqual(len(items), 2500)
            ids.extend(x["puzzleId"] for x in items)

        self.assertEqual(len(ids), 15000)
        self.assertEqual(len(set(ids)), 15000)

        for tier, _, _ in TIERS:
            count = sum(
                rating_tier(x["rating"]) == tier
                for x in first["mixed-2500"]
            )

            self.assertEqual(count, 500)

    def test_insufficient_candidates_fail(self):
        groups = candidate_groups()

        groups["expert"].pop()

        with self.assertRaises(ValueError):
            select_packs(groups, "insufficient")

    def test_artifacts_have_valid_hashes_and_identity(self):
        selected = select_packs(
            candidate_groups(),
            "artifact-test",
        )

        artifacts, catalog = build_artifacts(
            selected,
            catalog_entries(),
            2,
        )

        self.assertEqual(len(artifacts), 7)

        self.assertEqual(
            catalog["format"],
            "checkrix-offline-catalog-v2",
        )

        for entry in catalog["packs"]:
            filename = f'{entry["id"]}-2.json'
            data = artifacts[filename]

            self.assertEqual(
                len(data),
                entry["sizeBytes"],
            )

            self.assertEqual(
                hashlib.sha256(data).hexdigest(),
                entry["sha256"],
            )

            document = json.loads(data)

            self.assertEqual(
                document["format"],
                "checkrix-offline-v2",
            )

            self.assertEqual(
                document["id"],
                entry["id"],
            )

            self.assertEqual(document["version"], 2)
            self.assertEqual(len(document["puzzles"]), 2500)

    def test_existing_package_version_cannot_be_reused(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "catalog.json"

            path.write_text(
                json.dumps({
                    "format": "checkrix-offline-catalog-v2",
                    "packs": list(catalog_entries().values()),
                }),
                encoding="utf-8",
            )

            with self.assertRaises(ValueError):
                load_catalog(path, 1)

            self.assertEqual(
                len(load_catalog(path, 2)),
                6,
            )

    def test_existing_output_directory_is_not_overwritten(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "existing"
            output.mkdir()

            original = output / "original.json"
            original.write_bytes(b"preserve")

            with self.assertRaises(FileExistsError):
                publish_to_output_directory(
                    output,
                    {},
                    {"packs": []},
                )

            self.assertEqual(
                original.read_bytes(),
                b"preserve",
            )


if __name__ == "__main__":
    unittest.main()
