"""Export late shop evaluations after checking the trace against its uninstrumented run."""
import argparse
import csv
from collections import defaultdict
from pathlib import Path


def entries(path, baseline):
    lines = path.read_text(encoding="utf8").splitlines()
    decisions, rosters, offers, actions, confirmed = defaultdict(list), {}, {}, {}, set()
    original = []
    for line in lines:
        fields = line.split("\t")
        kind, step = fields[:2]
        if kind == "PUBLIC" and fields[2] == "growth":
            continue
        if kind == "PUBLIC" and fields[2] == "trade":
            decisions[step].append(fields[3:])
            continue
        if kind == "PUBLIC" and fields[2] == "roster":
            rosters[step] = fields[3:]
            continue
        if kind == "PUBLIC" and fields[2] == "shop":
            offers[step] = fields[3:]
        if kind == "ACTION":
            actions[step] = fields[2:]
        if kind == "ACK":
            confirmed.add(step)
        original.append(line)
    # Heart has its own swap records. Compare swap lines while ignoring optional roster and growth detail.
    ref = [line for line in baseline.read_text(encoding="utf8").splitlines()
           if not (line.startswith("PUBLIC\t") and line.split("\t")[2] in ("roster", "growth"))]
    if original != ref or not decisions:
        raise ValueError(f"{path}: changed trace or no late comparisons")
    for step, rows in decisions.items():
        if step not in confirmed or rows[0][3] != "keep":
            raise ValueError(f"{path}: incomplete comparison at {step}")
        _, _, cash, _, _, power, main, backup, target, ante, boss, budget, *future = rows[0]
        slots, reserve, _, row = rosters[step]
        roll, goods, vouchers, packs = offers[step]
        if actions[step][1] != cash:
            raise ValueError(f"{path}: stale balance at {step}")
        # Compare against the actual target after a possible Luchador sale.
        choices = [r for r in rows[1:] if r[3] not in ("funds", "reserve", "protected")]
        best = max(choices, key=lambda r: int(r[5])/float(r[8]), default=rows[0])
        yield [path.stem, step, ante, boss, target, power, main, backup, cash, slots, row,
               budget, reserve, roll, goods, vouchers, packs, actions[step][-1].strip(),
               *(future or ["",""]), best[12] if future else "",
               best[0], best[1], best[2], best[3], best[5], best[8]]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("traces", type=Path)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if (args.traces/"build.txt").read_text() != (args.baseline/"build.txt").read_text():
        parser.error("Different builds")
    rows = [row for path in sorted(args.traces.glob("*.tsv"))
            for row in entries(path, args.baseline/path.name)]
    if not rows:
        parser.error("No traces")
    with args.output.open("w", encoding="utf8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow("seed step ante boss target power main backup cash slots held reroll_budget "
                        "reserved roll goods vouchers packs action later next_target candidate_later candidate sell_slot cash_after "
                        "filter candidate_power candidate_target".split())
        writer.writerows(rows)
