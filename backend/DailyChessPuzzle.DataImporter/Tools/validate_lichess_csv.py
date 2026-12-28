#!/usr/bin/env python3

import csv
import re
import sys

import chess


ID_PATTERN = re.compile(r"[A-Za-z0-9]{5}")
MOVE_PATTERN = re.compile(r"[a-h][1-8][a-h][1-8][qrbn]?")

REQUIRED_FIELDS = {
    "PuzzleId",
    "FEN",
    "Moves",
    "Rating",
    "Popularity",
    "Themes",
}


def validate_row(row):
    try:
        puzzle_id = row["PuzzleId"].strip()

        if not ID_PATTERN.fullmatch(puzzle_id):
            return False

        rating = int(row["Rating"])

        if rating <= 0:
            return False

        int(row["Popularity"])

        fen = " ".join(row["FEN"].split())

        if len(fen.split()) != 6:
            return False

        board = chess.Board(fen)

        if not board.is_valid():
            return False

        moves = row["Moves"].split()

        if len(moves) < 2 or len(moves) % 2 != 0:
            return False

        for uci in moves:
            if not MOVE_PATTERN.fullmatch(uci):
                return False

            move = chess.Move.from_uci(uci)

            if not board.is_legal(move):
                return False

            board.push(move)

        row["PuzzleId"] = puzzle_id
        row["FEN"] = fen
        row["Moves"] = " ".join(moves)
        row["Themes"] = row["Themes"].strip()

        return True

    except (ValueError, TypeError, KeyError, AttributeError):
        return False


def main():
    reader = csv.DictReader(sys.stdin)

    if (
        not reader.fieldnames
        or not REQUIRED_FIELDS.issubset(reader.fieldnames)
    ):
        print(
            "Required Lichess CSV fields are missing.",
            file=sys.stderr,
        )
        return 1

    writer = csv.DictWriter(
        sys.stdout,
        fieldnames=reader.fieldnames,
        lineterminator="\n",
    )

    writer.writeheader()

    scanned = 0
    valid = 0
    invalid = 0

    for row in reader:
        scanned += 1

        if None in row or not validate_row(row):
            invalid += 1
        else:
            writer.writerow(row)
            valid += 1

        if scanned % 10000 == 0:
            print(
                f"Scanned: {scanned} | "
                f"Valid: {valid} | "
                f"Invalid: {invalid}",
                file=sys.stderr,
                flush=True,
            )

    print(
        f"Validation completed. "
        f"Scanned: {scanned} | "
        f"Valid: {valid} | "
        f"Invalid: {invalid}",
        file=sys.stderr,
    )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
