"""Summarize isolated runs. A loss label describes evidence, not a causal claim."""
import argparse
import json
from collections import Counter, defaultdict
from pathlib import Path

from summarize import summarize


def replay(path, row):
    lines = [s.split("\t") for s in path.read_text(encoding="utf8").splitlines()]
    confirmed = {s[1] for s in lines if s[0] == "ACK"}
    rounds, hands, spend = [], Counter(), Counter()
    action = 0
    for fields in lines:
        event, *v = fields
        if event == "ROUND":
            _, ante, blind, target, cash, plays, drops, jokers = v
            rounds.append(dict(ante=int(ante), blind=blind, target=float(target),
                               cash=float(cash), hands=int(plays), drops=int(drops),
                               jokers=jokers, plays=[], discarded=0, result="open"))
        elif event == "ACTION":
            index, kind, cash, cost, score, card, name, detail = v
            action += 1
            if int(index) != action:
                raise ValueError(f"{path}: missing or duplicate action")
            if index in confirmed and kind in ("roll", "buy", "pack", "voucher"):
                spend[kind] += float(cost)
            if kind == "cash":
                rounds[-1].update(result="won", score=float(score))
            if kind == "discard" and index in confirmed:
                rounds[-1]["discarded"] += 1
        elif event == "POINTS":
            points, name = v
            hands[name] += 1
            rounds[-1]["plays"].append((name, float(points)))
    if action != row["actions"] or not rounds:
        raise ValueError(f"{path}: incomplete trace")
    if row["status"] in ("won", "ended"):
        last = rounds[-1]
        if last["blind"] != row["blind"] or len(rounds) != row["cashouts"] + 1:
            raise ValueError(f"{path}: terminal blind mismatch")
        last.update(result=row["status"], score=row["score"])
    return rounds, hands, spend


def compare(before, after):
    if set(before["seeds"]) != set(after["seeds"]) or before["fast"] != after["fast"]:
        raise ValueError("Comparison requires identical seeds and speed mode")
    def results(data):
        summarize(data)
        return {r["seed"]: r["status"] for r in data["runs"]
                if r.get("passed") and r["status"] in ("won", "ended")
                and r.get("state") == (8 if r["status"] == "won" else 4)
                and r["deck"] == "Red Deck" and r["stake"] == 1}
    a, b = results(before), results(after)
    return Counter((a.get(seed), b.get(seed)) for seed in before["seeds"])


def divergence(seed, before, after):
    def actions(folder):
        lines = (folder / (seed+".tsv")).read_text(encoding="utf8").splitlines()
        return [line.split("\t")[-1].strip() for line in lines if line.startswith("ACTION\t")]
    for i, (x, y) in enumerate(zip(actions(before), actions(after)), 1):
        if x != y:
            return f"第 {i} 步，{x} → {y}"
    return "共同操作记录无差异"


def report(data, traces, previous=None, before_traces=None):
    digest = traces / "build.txt"
    if digest.exists() and digest.read_text(encoding="ascii").strip() != data["build"]:
        raise ValueError("Trace directory and report have different builds")
    totals, passed = summarize(data)
    n = len(data["seeds"])
    output = [f"# 白注红牌组复盘 · {data['build'][:12]}", "",
              f"共 {n} 局，通关 {totals['won']} 局，落败 {totals['ended']} 局，"
              f"其余 {n-totals['won']-totals['ended']} 局。核分 {totals['checked']} 手，"
              f"越界 {totals['errors']} 手。验收{'通过' if passed else '未通过'}。", ""]
    if previous:
        changes = compare(previous, data)
        flips = changes["ended","won"] + changes["won","ended"]
        same = changes["won","won"] + changes["ended","ended"]
        output += [f"与 {previous['build'][:12]} 对比，负转胜 {changes['ended','won']} 局，"
                   f"胜转负 {changes['won','ended']} 局，胜负未变 {same} 局，"
                   f"无有效配对 {n-same-flips} 局。", ""]
        if before_traces:
            old = {r["seed"]:r["status"] for r in previous["runs"]}
            output += ["### 结局变化与首次操作差异", "",
                       "对比操作描述，包含评分变化。首次差异不一定导致最终胜负。", ""]
            for row in sorted(data["runs"], key=lambda r:r["seed"]):
                seed, status = row["seed"], row["status"]
                if old.get(seed) != status and seed in old and "error" not in (old[seed],status):
                    output.append(f"- {seed} · {old[seed]} → {status} · {divergence(seed,before_traces,traces)}")
            output.append("")
    antes, bosses, styles = (defaultdict(Counter) for _ in range(3))
    spend, failures, issues = Counter(), [], []
    for row in sorted(data["runs"], key=lambda r:r["seed"]):
        seed, status = row["seed"], row["status"]
        if not row["passed"] or status not in ("won","ended"):
            issues.append(f"- {seed} · {status} · 核分越界 {row.get('mismatches','未知')}")
        if status not in ("won","ended"):
            continue
        rounds, hands, costs = replay(traces / (seed+".tsv"), row)
        spend.update(costs)
        styles[hands.most_common(1)[0][0] if hands else "未知"][status] += 1
        for r in rounds:
            if r["blind"] not in ("Small Blind", "Big Blind"):
                bosses[r["blind"]][r["result"]] += 1
                antes[r["ante"]][r["result"]] += 1
            elif r["result"] == "ended":
                antes[r["ante"]]["ended"] += 1
        if status == "ended":
            last = rounds[-1]
            ratio = last["score"]/last["target"]
            label = "差距≤5%" if ratio>=.95 else "不足一半" if ratio<.5 else "分数不足"
            if last["cash"] >= 25:
                label += "、入关持有≥25"
            line = "、".join(f"{name} {score:g}" for name,score in last["plays"]) or "无有效计分"
            failures.append(f"| {seed} | {last['ante']} | {last['blind']} | {ratio:.1%} | {label} | "
                            f"{last['discarded']}/{last['drops']} | {line} | {last['jokers']} |")
    if issues:
        output += ["## 异常与核分问题", "", *issues, ""]
    output += ["以下统计只含正常结束的对局。主力牌型取全局计分次数最多的一种，"
               "仅用于分组。消费按已确认交易的标价累计，不抵扣卖牌收入。", "",
               " · ".join(f"{k} ${spend[k]:g}" for k in ("buy","roll","pack","voucher")), ""]
    for title, groups in (("底注",antes),("Boss",bosses),("主力牌型",styles)):
        output += [f"| {title} | 通过 | 落败 | 通过率 |","|---|---:|---:|---:|"]
        for key, c in sorted(groups.items()):
            output.append(f"| {key} | {c['won']} | {c['ended']} | {c['won']/c.total():.1%} |")
        output.append("")
    output += ["## 落败关卡", "", "达成率按实际得分除以目标计算。标签描述观察到的情况，不能直接判定失败原因。", "",
               "| 种子 | 底注 | 关卡 | 达成率 | 标签 | 弃牌使用 | 出牌与得分 | 初始阵容 |",
               "|---|---:|---|---:|---|---|---|---|", *failures]
    return "\n".join(output)+"\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch", type=Path)
    parser.add_argument("traces", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--before", type=Path)
    parser.add_argument("--before-traces", type=Path)
    args = parser.parse_args()
    def load(path):
        return json.loads(path.read_text(encoding="utf8"))
    args.output.write_text(report(load(args.batch), args.traces, load(args.before) if args.before else None,
                                  args.before_traces),
                           encoding="utf8")
