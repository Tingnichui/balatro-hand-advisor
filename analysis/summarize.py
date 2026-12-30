"""Summarize a frozen batch without dropping losses, errors or unverified wins."""
import argparse
from collections import Counter
import json
from pathlib import Path


def acceptance_batch(report):
    # Older reports did not distinguish a predeclared set from manually selected runs.
    return len(report["seeds"]) in (20,100) and ("holdout" not in report or bool(report["holdout"]))


def summarize(report):
    seeds = report["seeds"]
    rows = {row["seed"]: row for row in report["runs"]}
    if len(set(seeds)) != len(seeds) or len(rows) != len(report["runs"]) or not set(rows) <= set(seeds):
        raise ValueError("Duplicate or unregistered seeds")
    counts = Counter()
    for seed in seeds:
        row = rows.get(seed, {})
        status = row.get("status", "missing")
        # The first runner did not persist the terminal game state. A won flag
        # alone isn't valid evidence of a clear under current acceptance rules.
        if (status == "won" and row.get("state") != 8) or (status == "ended" and row.get("state") not in (4,None)):
            status = "unverified"
        counts[status] += 1
        counts["checked"] += row.get("checked", 0)
        counts["errors"] += row.get("mismatches", 0)
        if (not row.get("passed") or row.get("deck") != "Red Deck" or row.get("stake") != 1
                or row.get("checked",0)<=0 or "mismatches" not in row or "state" not in row):
            counts["invalid"] += 1
    n = len(seeds)
    passed = (acceptance_batch(report) and counts["won"]*2 >= n and counts["won"] + counts["ended"] == n
              and not counts["invalid"] and not counts["errors"])
    return counts, passed


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("files", type=Path, nargs="+")
    for file in parser.parse_args().files:
        data = json.loads(file.read_text(encoding="utf8"))
        totals, accepted = summarize(data)
        print(file.name, data["build"][:12], f'{totals["won"]}/{len(data["seeds"])}',
              dict(totals), "DIAGNOSTIC" if not acceptance_batch(data) else "PASS" if accepted else "FAIL")
