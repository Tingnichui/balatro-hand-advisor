"""Regression tests for full-run acceptance and paired reviews. No game needed."""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "analysis"))
from replay import compare, replay, report
from summarize import summarize


def batch(n=100):
    seeds = [str(i) for i in range(n)]
    rows = [dict(seed=s, deck="Red Deck", stake=1, checked=1, mismatches=0, passed=True,
                 status="won" if i%2 else "ended", state=8 if i%2 else 4)
            for i,s in enumerate(seeds)]
    return dict(build="a", fast=True, seeds=seeds, runs=rows)


class Reports(unittest.TestCase):
    def test_acceptance(self):
        for n in (20, 100):
            data = batch(n)
            self.assertTrue(summarize(data)[1])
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
