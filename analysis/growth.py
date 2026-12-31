"""Audit confirmed extra plays, their immediate alternatives and later hand reuse."""
import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path

from replay import check_build, replay


def held(cards, slots):
    used = {int(s) for s in slots.split(",")}
    left = [c.split("/") for i, c in enumerate(cards.split(","), 1) if i not in used]
    if any(len(c) != 6 for c in left):
        return "", ""
    return (sum(c[2] == "m_gold" and c[5] == "on" for c in left),
            sum(c[3] == "Blue" and c[5] == "on" for c in left))


def audit(path, row):
    rounds = replay(path, row)[0]
    lines = [line.split("\t") for line in path.read_text(encoding="utf8").splitlines()]
    confirmed = {r[1] for r in lines if r[0] == "ACK"}
    hands = {r[1]: r[3:] for r in lines if r[:1] == ["PUBLIC"] and r[2] == "hand"}
    detail = {r[1]: r[3:] for r in lines if r[0] == "PUBLIC" and r[2] == "growth"}
    events, counts = [], Counter()
    index, cashout = -1, None
    for fields in lines:
        kind, step = fields[:2]
        if kind == "ROUND":
            index += 1
        if kind != "ACTION" or step not in confirmed:
            continue
        if cashout is not None:
            cashout["next_cash"] = fields[3]
            cashout = None
        r = rounds[index] if index >= 0 else None
        if fields[2] == "cash":
            r["cash"] = fields[3]
            cashout = r
        if fields[2] != "play":
            continue
        remaining, _, cards, alt = hands[step]
        slots = fields[8].split()[1]
        r["retained"] = held(cards, slots)
        if "build growth" not in fields[8]:
            continue
        name = fields[7]
        match = re.fullmatch(r"play ([0-9,]+)\s+([0-9.]+)-[0-9.]+.*", alt)
        if not match:
            raise ValueError(f"{path}: missing clear alternative at {step}")
        direct, low = match.groups()
        need = r["target"] - float(fields[5])
        if float(low) < need:
            raise ValueError(f"{path}: alternative below target at {step}")
        extra = ["", "", "", "", ""]
        if step in detail:
            gap, first, cover, win, route, ids, cash, played = detail[step]
            if (float(gap) != need or float(first)+float(cover) < need or
                    float(win) != float(low) or ids != direct):
                raise ValueError(f"{path}: inconsistent coverage at {step}")
            extra = [first, cover, route, cash, played]
        counts[index, name] += 1
        events.append((index, step, name, remaining, need, low, held(cards, direct), extra))
    for i, step, name, remaining, need, low, saved, extra in events:
        r = rounds[i]
        source = [k for k in ("j_supernova", "j_green_joker", "j_ride_the_bus")
                  if k in r["jokers"].split(",")]
        reuse = ""
        if "j_supernova" in source:
            reuse = 0
            for j in range(i+1, len(rounds)):
                later = rounds[j]
                if "j_supernova" not in later["jokers"].split(","):
                    break
                reuse += sum(n == name for n, _ in later["plays"]) - counts[j, name]
        yield [path.stem, step, r["ante"], r["blind"], "+".join(source),
               r.get("forecast", {}).get("route", ""), name, remaining, need, low, *extra,
               *saved, *r["retained"], r["hands"]-len(r["plays"]), r.get("cash", ""),
               r.get("next_cash", ""), r["result"], reuse]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path)
    parser.add_argument("traces", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    data = json.loads(args.report.read_text(encoding="utf8"))
    check_build(data, args.traces)
    rows = [e for run in data["runs"] for e in audit(args.traces/(run["seed"]+".tsv"), run)]
    with args.output.open("w", encoding="utf8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow("seed step ante blind sources forecast played hands_left need direct_lo "
                        "growth_lo follow_lo direct_type direct_cash_est prior_plays direct_gold direct_blue "
                        "last_gold last_blue unused cashout_balance next_balance result later_reuse".split())
        writer.writerows(rows)
