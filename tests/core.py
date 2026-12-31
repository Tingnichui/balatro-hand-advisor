"""Optional local integration check. No game files are copied to the project."""
from pathlib import Path
import argparse, re, sys, zipfile, tomllib
from lupa.luajit21 import LuaRuntime
root=Path(__file__).resolve().parents[1]
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument("game",type=Path)
parser.add_argument("control",type=Path,nargs="?")
parser.add_argument("--audit",choices=("samples","refresh","validation","resources"))
args=parser.parse_args()
z=zipfile.ZipFile(args.game)
def read(name):
    return z.read(name+'.lua').decode().replace('\r','')
def function(name,start):
    code=read(name)
    i=code.index(start)
    return code[i:code.index('\nend',i)+4]
lua=LuaRuntime()
lua.execute("G={FUNCS={}}; Card={};Blind={}; function find_joker() return {} end; function localize(x) return x end")
for name in ['get_flush','get_X_same','get_highest','get_straight','evaluate_poker_hand']:
    lua.execute(function('functions/misc_functions','function '+name+'('))
for name in ['is_suit','get_id']:
    lua.execute(function('card','function Card:'+name+'('))
lua.execute(function('blind','function Blind:debuff_hand('))
lua.execute(function('functions/state_events','G.FUNCS.get_poker_hand_info = function'))
lua.execute((root/'tests/fixture.lua').read_text(encoding='utf8'))
base=root if (root/'advisor.lua').exists() else root/'dist/core/BalatroHandAdvisor'
spec=tomllib.loads((base/'lovely.toml').read_text())['patches'][0]['copy']
assert spec['target']=='main.lua' and spec['position']=='append'
mod=(base/spec['sources'][0]).read_text(encoding='utf8')
lua.compile(read('main')+mod)
actual=set(re.findall(r'^\s*j_(\w+)\s*=.*?order\s*=',read("game"),re.M))
handled=set(re.findall(r'DVSJ.simulate_(\w+)\s*=\s*function',mod))
assert len(actual)==150 and actual==handled,actual.symmetric_difference(handled)
for patch in tomllib.loads((base/'lovely.toml').read_text())['patches'][1:]:
    rule=patch['pattern']
    body=read(rule['target'][:-4])
    assert sum(l.strip()==rule['pattern'] for l in body.splitlines())==1
lua.execute(mod.replace("modules['src.runtime'].install()", "core=modules"))
# Optional comparison against an earlier bundled advisor.lua, without launching the game.
if args.control:
    baseline=args.control.read_text(encoding='utf8')
    lua.execute(baseline.replace("modules['src.runtime'].install()", "baseline=modules"))
    same=lua.execute((root/'tests/performance.lua').read_text(encoding='utf8'))
    lua.execute((root/'tests/fixture.lua').read_text(encoding='utf8'))
    lua.execute((root/'tests/parity.lua').read_text(encoding='utf8'),same)
    lua.execute((root/'tests/fixture.lua').read_text(encoding='utf8'))
lua.execute((root/'tests/strategy.lua').read_text(encoding='utf8'))
# Exercise the isolated trace hook without starting the engine.
case=(root/'analysis/core_case.lua').read_text(encoding='utf8')
lua.compile(case)
clock_hook=case[case.index("local tick=love.timer.getTime"):case.index("local function step()")]
lua.execute("""
for _,variant in ipairs({{true,false,true}, {true,true,false}, {false,false,false}}) do
    local FAST,FRAME_GC,real=unpack(variant)
    local EVIDENCE=true
    local calls=0
    local love={timer={getTime=function() calls=calls+1 return calls end}}
    local G={E_MANAGER={update=function() assert(love.timer.getTime()==42) end}}
    local nuGC=function()
        local a,b=love.timer.getTime(),love.timer.getTime()
        assert((b>a)==real)
    end
""" + clock_hook + """
    clock=42
    nuGC()
    G.E_MANAGER:update()
    assert(love.timer.getTime()==42 and gcTime>0 and eventTime>0)
end
""")
hook=case[case.index("if TRACE then"):case.index('assert(loadstring(source,"advisor"))')]
lua.execute("local source,n=...; TRACE=true; EVIDENCE=true\n"+hook+"\nassert(loadstring(source))()",
            mod.replace("modules['src.runtime'].install()", "_CORE=modules"))
lua.execute((root/'tests/trace.lua').read_text(encoding='utf8'))
# Expose the local continuation scorer only in a fresh offline module copy.
lua.execute((root/'tests/fixture.lua').read_text(encoding='utf8'))
probe=mod.replace("function future.choose(", """future.testFinish=finish
function future.testSetFinish(f) finish=f end
function future.choose(""")
lua.execute(probe.replace("modules['src.runtime'].install()", "core=modules"))
trial=lua.execute((root/'analysis/shortlist.lua').read_text(encoding='utf8'))
lua.execute((root/'tests/continuation.lua').read_text(encoding='utf8'),trial)
if args.audit:
    sys.path.insert(0,str(root/'analysis'))
    from refresh import candidate
    lua.execute(candidate(probe).replace("modules['src.runtime'].install()", "refreshCore=modules"))
    if args.audit=="resources":
        lua.execute(candidate(probe,protect=True).replace("modules['src.runtime'].install()", "protectedCore=modules"))
    lua.execute((root/'tests/fixture.lua').read_text(encoding='utf8'))
    lua.execute((root/'analysis/decision_audit.lua').read_text(encoding='utf8'),trial,args.audit)
