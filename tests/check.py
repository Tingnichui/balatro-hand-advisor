"""Optional local integration check. No game files are copied to the project."""
from pathlib import Path
import sys, zipfile, tomllib
from lupa.luajit21 import LuaRuntime, LuaSyntaxError
root=Path(__file__).resolve().parents[1]
z=zipfile.ZipFile(sys.argv[1])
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
base=root/'dist/BalatroHandAdvisor'
spec=tomllib.loads((base/'lovely.toml').read_text())['patches'][0]['copy']
assert spec['target']=='main.lua' and spec['position']=='append'
mod=(base/spec['sources'][0]).read_text(encoding='utf8')
import re
boss_keys={line.strip().split(' =')[0].strip() for line in read('game').splitlines() if re.match(r'\s*bl_\w+\s*=\s*\{',line) and 'boss' in line}
assert len(boss_keys)==28 and all(k+'={' in mod for k in boss_keys)
lua.compile(read('main')+mod)
targets={}
for rule in tomllib.loads((base/'lovely.toml').read_text())['patches'][1:]:
    pat=rule['pattern']
    path=pat['target'][:-4]
    events=targets.get(path,read(path))
    key=pat['pattern']
    assert sum(line.strip()==key for line in events.splitlines())==1
    pair=[key,pat['payload']]
    if pat['position']=='before':pair.reverse()
    events=events.replace(key,'\n'.join(pair))
    targets[path]=events
for code in targets.values(): lua.compile(code)
lua.execute(mod.replace('\nend\ninstallAdvisor()', '\nTEST={project=project,paths=runPaths,sim=DV.SIM,discard=discard,market=market,budget=budget,A=A,pilot=pilot,slot=slot,profile=profile,S=S,H=H,UI=UI,loadHistory=loadHistory,loadUI=loadUI,calc=preview,combos=combos}\nend\ninstallAdvisor()'))
lua.execute("CardArea={}")
for fn in ['align_cards','unhighlight_all','add_to_highlighted']:
    lua.execute(function('cardarea','function CardArea:'+fn+'('))
lua.execute((root/'tests/spec.lua').read_text(encoding='utf8'))

lua.execute((root/'tests/controls.lua').read_text(encoding='utf8'))

lua.execute((root/'tests/versions.lua').read_text(encoding='utf8'))

lua.execute((root/'tests/negative.lua').read_text(encoding='utf8'))

buttons=read('functions/button_callbacks')
for name in ['can_redeem','can_sell_card','can_skip_booster','can_buy','can_discard','can_play','can_select_card','can_open','can_reroll','can_use_consumeable']:
    i=buttons.index('G.FUNCS.'+name+' = function')
    for end in re.finditer(r'(?m)^ *end *$',buttons[i:]):
        try:
            callback=lua.compile(buttons[i:i+end.end()])
        except LuaSyntaxError:
            continue
        callback()
        break
    assert lua.globals().G.FUNCS[name],name
lua.execute((root/'tests/pilot.lua').read_text(encoding='utf8'))
lua.execute((root/'tests/market.lua').read_text(encoding='utf8'))
lua.execute((root/'tests/adaptive.lua').read_text(encoding='utf8'))
