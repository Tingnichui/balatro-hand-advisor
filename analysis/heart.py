"""Screen visible Crimson Heart shop trades. No access to the game or its RNG."""
import argparse
from pathlib import Path
from statistics import mean


def review(lines):
    rows = [line.split("\t") for line in lines]
    confirmed = {r[1] for r in rows if r[0] == "ACK"}
    actions = {r[1]: r[2] for r in rows if r[0] == "ACTION"}
    ordinary = {r[1] for r in rows if r[0] == "PUBLIC" and r[2] == "trade"}
    held, keep, trades, drops = {}, {}, [], []
    for row in rows:
        if row[0] != "PUBLIC" or row[2] not in ("roster", "swap", "disabled"):
            continue
        _, step, kind, *data = row
        if kind == "roster" and step in ordinary:
            continue
        if step not in confirmed or step not in actions:
            raise ValueError(f"Unconfirmed evidence at {step}")
        if kind == "disabled":
            if actions[step] == "discard":
                drops.append((step, data[0]))
        elif kind == "roster":
            held[step] = [j.split("/")[0] for j in data[3].split(",") if j]
        else:
            offer, slot, cash, reason, gain, near, main, backup, cases = data
            slot = int(slot)
            scores = [case.split("/") for case in cases.split(",") if case]
            if len(scores) != len(held[step]) + int(not slot and reason != "keep"):
                raise ValueError(f"Incomplete disabled slots at {step}")
            first = [int(a) for _, a, _, _ in scores]
            second = [int(b) for _, _, _, b in scores]
            # Per-slot best route is optimistic. Check the fallback separately.
            metrics = (int(near), min(first, default=0), mean(first or [0]), mean(second or [0]))
            if reason == "keep":
                keep[step] = metrics
            elif reason != "funds":
                delta = tuple(round(x-y, 2) for x, y in zip(metrics, keep[step]))
                trades.append((step, actions[step], held[step][slot-1] if slot else "-",
                               offer, reason, int(cash), *delta))
    if not held or held.keys() != keep.keys():
        raise ValueError("Missing shop evidence")
    return trades, drops


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs="+", type=Path)
    parser.add_argument("--all", action="store_true", help="Include trades with weaker primary estimates")
    args = parser.parse_args()
    for path in args.logs:
        trades, drops = review(path.read_text(encoding="utf8").splitlines())
        print(path.stem, len(trades), "affordable options, discards by disabled slot", drops)
        print("step action sold offer filter cash delta_near delta_worst delta_mean delta_backup")
        for trade in trades:
            if args.all or min(trade[6:9]) >= 0 and max(trade[6:9]) > 0:
                print(*trade)
