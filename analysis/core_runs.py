"""Windows offline regression runner. Use trusted local game and advisor builds only."""
import argparse
import os

from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
RUNTIME = "love lua51 mpg123 msvcp120 msvcr120 OpenAL32 SDL2".split()

def lua_string(value):
    return '"' + str(value).replace("\\", "/").replace('"', '\\"') + '"'

def run(case):
    seed, args = case
    mod=args.mod
    identity = "BHA_Trial_" + uuid.uuid4().hex
    env = dict(os.environ, ALSOFT_DRIVERS="null")
    with tempfile.TemporaryDirectory(prefix="bha-test-") as folder:
        root = Path(folder)
        for lib in RUNTIME:
            shutil.copy2(args.game.parent / (lib + ".dll"), root)
        header = "SAVE_ID,GAME_PATH,MOD_PATH,SEED,LIMIT=" + ",".join(
            lua_string(s) for s in [identity,args.game,mod,seed]) + "," + str(args.rounds)
        script = root / "case.lua"
        script.write_text(header+"\n"+(HERE/"core_case.lua").read_text("utf8"),encoding="utf8")
        proc = subprocess.run([sys.executable,"-u",str(HERE/"seed_worker.py"),folder,str(script)],
                              cwd=root,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=600)
        output=proc.stdout.decode("utf8","replace")
        print(identity,output[-1800:],flush=True)
        proc.check_returncode()
        result=next((line.split("\t") for line in output.splitlines() if line.startswith("RESULT\t")),None)
        if (not result or result[6] not in ("target","ended","won") or int(result[5])
                or "JOKERS\t150\t0" not in output or "BOSSES\t28\t0" not in output or not int(result[4])):
            raise RuntimeError("Incomplete coverage, score mismatch or unexpected stop: "+identity)

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game",type=Path)
    base=HERE.parent
    parser.add_argument("--mod",type=Path,default=base/"advisor.lua" if (base/"advisor.lua").exists()
                        else base/"dist/core/BalatroHandAdvisor/advisor.lua")
    parser.add_argument("--rounds",type=int,choices=range(1,25),default=24)
    parser.add_argument("--seeds",nargs="+",default=["CWTQ25FW","BHA20001","BHA37002"])
    args=parser.parse_args()
    args.game=args.game.resolve(strict=True)
    args.mod=args.mod.resolve(strict=True)
    print("RESULT columns: seed, cash_outs, actions, checked, mismatches, status, state, max_frame_ms")
    for seed in args.seeds:
        if not re.fullmatch("[A-Z0-9]{1,8}",seed):
            parser.error("Expected 1-8 uppercase seed characters")
        run((seed,args))
