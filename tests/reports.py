"""Regression tests for full-run acceptance and paired reviews. No game needed."""
import sys
import json
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "analysis"))
from replay import compare, replay, report, phase_report
from summarize import summarize
from losses import coverage, review
from core_runs import timed_run
from refresh import candidate
from heart import review as heart_review
from late_shops import entries
from growth import audit


def batch(n=100):
    seeds = [str(i) for i in range(n)]
    rows = [dict(seed=s, deck="Red Deck", stake=1, checked=1, mismatches=0, passed=True,
                 status="won" if i%2 else "ended", state=8 if i%2 else 4)
            for i,s in enumerate(seeds)]
    return dict(build="a", fast=True, seeds=seeds, runs=rows)


class Reports(unittest.TestCase):
    def test_growth_cost_and_cover(self):
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder)/"case.tsv"
            cards = "2/Clubs/m_gold/Blue/-/on,4/Clubs/c_base/-/-/on"
            text = ("ROUND\t1\t4\tSmall Blind\t5000\t25\t4\t4\tj_supernova\n"
                    "PUBLIC\t1\tgrowth\t5000\t776\t4400\t7104\tPair\t2\t3\t2\n"
                    f"PUBLIC\t1\thand\t4\t4\t{cards}\tplay 2   7104-7104\n"
                    "ACTION\t1\tplay\t25\t0\t0\t-\tHigh Card\tplay 1 build growth  776-776\n"
                    "POINTS\t776\tHigh Card\n"
                    f"PUBLIC\t2\thand\t3\t4\t{cards}\t-\n"
                    "ACTION\t2\tplay\t25\t0\t776\t-\tPair\tplay 1,2 clear now\n"
                    "POINTS\t4380\tPair\nACTION\t3\tcash\t25\t0\t5156\t-\t-\tcash\n"
                    "ACK\t1\nACK\t2\nACK\t3\n")
            log.write_text(text)
            run = dict(status="target", actions=3)
            event, = audit(log, run)
            self.assertEqual(event[15:20], [1, 1, 0, 0, 2])
            log.write_text(text.replace("4400", "4000"))
            with self.assertRaisesRegex(ValueError, "coverage"):
                list(audit(log, run))

    def test_late_shop_requires_identical_confirmed_actions(self):
        with tempfile.TemporaryDirectory() as folder:
            before, after = Path(folder)/"before.tsv", Path(folder)/"after.tsv"
            action = "PUBLIC\t1\tshop\t5\tj_half@5\t\t\nACTION\t1\tleave\t4\t0\t0\t-\t-\tleave\nACK\t1\n"
            detail = ("PUBLIC\t1\troster\t1\t0\t300\tj_joker/1/-/4/1/0\n"
                      "PUBLIC\t1\ttrade\t-\t0\t4\tkeep\t0\t450\tPair\tFlush\t300\t6\tbl_eye\t0\n"
                      "PUBLIC\t1\ttrade\t1/j_half\t1\t0\tbank\t3\t500\tPair\tFlush\t300\t6\tbl_eye\t0\n")
            before.write_text(action)
            after.write_text(detail+action)
            self.assertEqual(list(entries(after, before))[0][-6:], ["1/j_half","1","0","bank","500","300"])
            before.write_text(action.replace("leave", "roll"))
            with self.assertRaisesRegex(ValueError, "changed trace"):
                list(entries(after, before))

    def test_confirmation_time_is_a_subset(self):
        phase = dict(frames=5, seconds=1.5, waiting=2, wait_seconds=0.75)
        row = dict(phases={"SHOP": phase})
        self.assertEqual(phase_report([{}]), [])
        self.assertIn("| SHOP | 10 | 3.00 | 4 | 1.50 |", phase_report([row, {}, row]))
        phase.update(gc_s=0.2, event_s=0.5)
        self.assertIn("0.40", phase_report([row, row])[-2])
        phase["waiting"] = 6
        with self.assertRaises(ValueError):
            phase_report([row])

    def test_heart_review(self):
        rows = [
            "PUBLIC\t1\troster\t1\t0\t100000\tj_half/2/-/0/1/0",
            "PUBLIC\t1\tswap\t-\t0\t7\tkeep\t0\t60\tPair\tFlush\tPair/60/Flush/30",
            "PUBLIC\t1\tswap\t1/j_popcorn\t1\t4\tcompetitive\t5\t80\tPair\tFlush\tPair/80/Flush/25",
            "ACTION\t1\tsell", "ACK\t1",
            "PUBLIC\t2\tdisabled\t1/j_banner", "ACTION\t2\tdiscard", "ACK\t2",
        ]
        trades, drops = heart_review(rows)
        ordinary = ["PUBLIC\t3\troster\t1\t0\t5000\tj_joker/1/-/4/1/0",
                    "PUBLIC\t3\ttrade\t-\t0\t4\tkeep\t0\t450\tPair\tFlush\t5000\t4\tbl_eye\t0",
                    "ACTION\t3\tleave", "ACK\t3"]
        self.assertEqual(heart_review(rows + ordinary), (trades, drops))
        self.assertEqual(drops, [("2", "1/j_banner")])
        self.assertEqual(trades[0][6:], (20, 20, 20, -5))
        with self.assertRaisesRegex(ValueError, "Unconfirmed"):
            heart_review(rows[:-1])
        rows[2] += ",Pair/80/Flush/25"
        with self.assertRaisesRegex(ValueError, "Incomplete"):
            heart_review(rows)

    def test_two_hand_coverage(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)/"0.tsv"
            text = ("ROUND\t1\t6\tBig Blind\t600\t7\t3\t1\t\n"
                    "ACTION\t1\tplay\t7\t0\t0\t-\tPair\tplay\nPOINTS\t100\tPair\n"
                    "ACTION\t2\tdiscard\t7\t0\t100\t-\t-\tdiscard\n"
                    "ACTION\t3\tplay\t7\t0\t100\t-\tPair\tplay 1,2 two hands  200-200 Big Blind\n"
                    "POINTS\t200\tPair\nACK\t1\nACK\t2\nACK\t3\n")
            for remove,expected in (("",5),("ACK\t3\n",1),("ACK\t2\n",2),("two hands",4)):
                path.write_text(text.replace(remove,""))
                rounds,_,_ = replay(path,dict(status="target",actions=3))
                counts = coverage(rounds)
                self.assertEqual(len(counts),expected)
                self.assertEqual(counts["plays"],2)
                if not remove:
                    self.assertEqual(rounds[0]["two_left"]["need"],500)
                    self.assertEqual(counts["search"],1)
                    rounds[0]["blind"]="The Eye"
                    self.assertEqual(coverage(rounds)["normal"],0)

    def test_candidate_scope(self):
        root = Path(__file__).resolve().parents[1]/"src"
        source = "\n".join((root/f"{name}.lua").read_text(encoding="utf8") for name in ("future","tactics"))
        basic = candidate(source)
        protected = candidate(source,protect=True)
        for variant in (basic,protected):
            self.assertIn("refresh.score==play.score",variant)
            self.assertIn("round.hands_left==2",variant)
            self.assertEqual(variant.count("add(play)"),1)
            with self.assertRaises(ValueError):
                candidate(variant)
        self.assertNotIn("keep.score==play.score",basic)
        self.assertIn("keep.score==play.score",protected)
        with self.assertRaises(ValueError):
            candidate(source+source)

    def test_shop_forecast(self):
        with tempfile.TemporaryDirectory() as directory:
            folder = Path(directory)
            path = folder/"0.tsv"
            data = batch(1)
            data["evidence"] = True
            data["runs"][0].update(blind="The Eye",actions=3,cashouts=0,score=540)
            text = ("PUBLIC\t1\tforecast\t6\t600\t720\tPair\t0\n"
                    "ACTION\t1\tleave\t7\t0\t0\t-\t-\tleave\n"
                    "ACTION\t2\tblind\t7\t0\t0\t-\t-\tblind  Boss\n"
                    "ROUND\t3\t6\tThe Eye\t600\t7\t4\t4\t\n"
                    "ACTION\t3\tplay\t7\t0\t0\t-\tPair\tplay\nPOINTS\t540\tPair\n"
                    "ACK\t1\nACK\t2\nACK\t3\n")
            path.write_text(text)
            result = report(data,folder)
            self.assertIn("诊断批次",result)
            self.assertIn("预测 120.0% · 实得 90.0% · 未预警",result)
            self.assertIn("| 未预警 | 0 | 1 |",result)
            early = ("ROUND\t1\t6\tBig Blind\t450\t4\t1\t0\t\n"
                     "ACTION\t1\tplay\t4\t0\t0\t-\tPair\tplay\nPOINTS\t460\tPair\n"
                     "ACTION\t2\tcash\t4\t0\t460\t-\t-\tcash\nACK\t1\nACK\t2\n")
            later = []
            for line in text.splitlines():
                fields = line.split("\t")
                if fields[0]!="POINTS":
                    fields[1] = str(int(fields[1])+2)
                later.append("\t".join(fields))
            path.write_text(early+"\n".join(later)+"\n")
            data["runs"][0].update(actions=5,cashouts=1)
            self.assertIn("| 未预警 | 1/1 | — |",report(data,folder))
            counts = "PUBLIC\t3\tbig\t6\t1\t1\ttrue\n"
            path.write_text(early+counts+"\n".join(later)+"\n")
            self.assertIn("相符 1/1 关",report(data,folder))
            path.write_text(early+counts.replace("true","false")+"\n".join(later)+"\n")
            with self.assertRaises(ValueError):
                report(data,folder)
            data["runs"][0].update(actions=3,cashouts=0)
            for original,replacement in (("ACK\t1\n",""),("ACK\t2\n",""),("blind","skip"),
                                         ("blind","reroll_boss"),("600","900"),("forecast\t6","forecast\t5")):
                path.write_text(text.replace(original,replacement,1))
                self.assertIn("匹配 0 关",report(data,folder))

    def test_elapsed(self):
        for result in ({"status":"ended"},RuntimeError("aborted")):
            with patch("core_runs.run",side_effect=[result]), patch("core_runs.time.perf_counter",side_effect=[1,3.5]):
                row = timed_run(("X",None))
                self.assertEqual(row["elapsed_s"],2.5)
                self.assertEqual(row["status"],"ended" if isinstance(result,dict) else "error")

    def test_complete_comparison(self):
        with tempfile.TemporaryDirectory() as directory:
            old,new = Path(directory)/"old",Path(directory)/"new"
            before,after = batch(1),batch(1)
            text = ("ROUND\t1\t1\tBig Blind\t450\t4\t1\t4\t\n"
                    "ACTION\t1\tplay\t4\t0\t0\t-\tPair\tplay 1,2\nPOINTS\t460\tPair\n"
                    "ACTION\t2\tcash\t4\t0\t460\t-\t-\tcash\n"
                    "ACTION\t3\troll\t10\t5\t0\t-\t-\troll\n"
                    "ROUND\t4\t1\tThe Eye\t600\t5\t4\t4\t\n"
                    "ACTION\t4\tplay\t5\t0\t0\t-\tPair\tplay 1,2\nPOINTS\t580\tPair\n"
                    "ACK\t1\nACK\t2\nACK\t3\nACK\t4\n")
            for folder,data in ((old,before),(new,after)):
                folder.mkdir()
                (folder/"build.txt").write_text("a")
                (folder/"0.tsv").write_text(text)
                data["runs"][0].update(blind="The Eye",actions=4,cashouts=1,score=580,elapsed_s=3)
                data.update(elapsed_s=4,jobs=1)
            def render():
                return report(after,new,before,old)
            self.assertIn("任一字段不同 0 局",render())
            self.assertIn("P95 3.00",render())
            after["runs"][0].update(loop_s=2,advisor_update_s=0.25,fast_planning_s=0.5)
            self.assertIn("主循环外 1.00 秒，助手更新 0.25 秒，快速模式追加推演 0.50 秒，循环其余部分 1.25 秒",render())
            path = old/"report.json"
            path.write_text(json.dumps(before))
            result = review([(path,old)])
            self.assertIn("1/1 (100.0%)",result)
            self.assertIn("| 5 / 5 |",result)
            late = text.replace("\t1\tBig Blind","\t7\tBig Blind").replace("\t1\tThe Eye","\t7\tThe Eye")
            (old/"0.tsv").write_text(late)
            self.assertIn("| 7 | 1/1 (100.0%) | — |",review([(path,old)]).split("## 后期 Boss")[1])
            (old/"0.tsv").write_text(late.replace("\t4\t1\t4\t","\t4\t2\t4\t"))
            self.assertIn("| 7 | — | 1/1 (100.0%) |",review([(path,old)]).split("## 后期 Boss")[1])
            (old/"0.tsv").write_text(text)
            with self.assertRaises(ValueError):
                review([(path,old),(path,old)])
            (new/"0.tsv").write_text(text.replace("play 1,2","play 2,3"))
            self.assertIn("第 1 步",render())
            (new/"0.tsv").write_text(text.replace("ACK\t4\n",""))
            self.assertIn("ACK",render())
            with self.assertRaises(ValueError):
                review([(path,new)])
            (new/"0.tsv").write_text(text+"ACTION\t5\torder\t5\t0\t580\t-\t-\torder\n")
            after["runs"][0]["actions"]=5
            self.assertIn("第 5 步",render())
            (old/"build.txt").write_text("other")
            with self.assertRaises(ValueError):
                render()

    def test_acceptance(self):
        for n in (20, 100):
            data = batch(n)
            self.assertTrue(summarize(data)[1])
            self.assertFalse(summarize(dict(data,holdout=None))[1])
            self.assertTrue(summarize(dict(data,holdout="fixed.txt"))[1])
            for invalid in (dict(state=4),dict(checked=0),dict(mismatches=1),dict(stake=2)):
                changed = batch(n)
                changed["runs"][1].update(invalid)
                self.assertFalse(summarize(changed)[1])
            data["runs"].pop()
            self.assertEqual(summarize(data)[0]["missing"], 1)
            self.assertFalse(summarize(data)[1])
            data["runs"].append(data["runs"][0])
            with self.assertRaises(ValueError):
                summarize(data)

    def test_comparison(self):
        before, after = batch(), batch()
        after["runs"][0].update(status="won", state=8)
        after["runs"][1].update(status="ended", state=4)
        after["runs"][2].update(status="error", passed=False)
        after["runs"].reverse()
        changes = compare(before, after)
        self.assertEqual(changes["ended","won"], 1)
        self.assertEqual(changes["won","ended"], 1)
        self.assertEqual(changes["ended",None], 1)
        with self.assertRaises(ValueError):
            compare(before, batch(20))

    def test_trace(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)/"0.tsv"
            path.write_text("ACTION\t1\troll\t12\t5\t0\t-\t-\troll\n"
                            "ACTION\t2\tbuy\t7\t4\t0\tj_joker\t-\tbuy\n"
                            "ROUND\t3\t1\tThe Eye\t600\t3\t4\t4\tj_joker\n"
                            "ACTION\t3\tplay\t3\t0\t0\t-\tPair\tplay\n"
                            "POINTS\t580\tPair\nACK\t2\n", encoding="utf8")
            data = batch(1)
            row = data["runs"][0]
            row.update(blind="The Eye", actions=3, cashouts=0, score=580)
            rounds, hands, spend = replay(path,row)
            self.assertEqual(spend, {"buy":4})
            self.assertEqual(rounds[0]["result"],"ended")
            self.assertEqual(hands,{"Pair":1})
            self.assertIn("96.7%", report(data, Path(directory)))
            row["actions"]=4
            with self.assertRaises(ValueError):
                replay(path,row)


if __name__ == "__main__":
    unittest.main()
