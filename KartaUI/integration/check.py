from pathlib import Path
import collections,re,json,csv
from tree_sitter import Language,Parser,Query,QueryCursor
import tree_sitter_luau
import sys, subprocess
here=Path(__file__).resolve().parent
repo=here.parents[1]
src=subprocess.check_output(['git','show','56b2c9e:release'],cwd=repo)
updated=(repo/'release').read_bytes()
lang=Language(tree_sitter_luau.language())
root=Parser(lang).parse(src).root_node
assert not root.has_error
def txt(n):return n.text.decode('utf8') if n else ''
calls=sorted(QueryCursor(Query(lang,'(function_call name: (dot_index_expression) @name)')).captures(root)['name'],key=lambda x:x.start_byte)
tabs=['Home','Farming','Combat','Quests','Planters','Toys','Stats','RBC','Dashboard','Config','Debug']
cuts=[(63609,6),(63792,0),(64004,1),(64558,2),(64729,3),(64863,4),(65172,5),(66147,7),(66555,8),(66611,9),(66994,10)]
fixtures=[]
counts={t:collections.Counter() for t in tabs}
folders={};rows=[];other=[];by={};meta=collections.Counter()
for n in calls:
 name=txt(n.child_by_field_name('field'));obj=txt(n.child_by_field_name('table'))
 line=n.start_point.row+1
 if name in 'Set SetTitle SetValue SetVisible Toggle Refresh Add Remove IsVisible Notify'.split(): other.append((line,obj[:90],name))
 if name=='Add' or not name.startswith('Add'):continue
 if line<63609 and name!='AddTab':print(line,name,obj);continue
 args=[txt(a) for a in n.parent.child_by_field_name('arguments').named_children if a.type!='comment']
 title=args[0][:95].replace('\n',' ') if args else ''
 if name=='AddTab':tab=title.strip('"')
 else:tab=tabs[max(t for t in cuts if t[0]<=line)[1]]
 counts[tab][name]+=1
 if name=='AddFolder':
  key=src[src.rfind(b'\n',0,n.start_byte)+1:n.start_byte].decode().strip().split('=')[0].strip().split()[-1]
  folders[tab,key]=[title,line,collections.Counter(),args[-1]=='true']
 key=(tab,obj)
 if key in folders:folders[key][2][name]+=1
 elif name not in ['AddTab','AddFolder']:assert line==66959 and obj=='folder'
 options='';source='';cfgkey='';cb='';loop=''
 if name in ['AddSwitch','AddSlider','AddDropdown','AddTextBox','AddButton']:
  cbpos={'AddDropdown':3}.get(name,1)
  cb='yes' if len(args)>cbpos and args[cbpos]!='nil' else 'no'
  meta[name,cb]+=1
  if name in ['AddSwitch','AddDropdown','AddSlider']:
   idx=2 if name=='AddSwitch' else 4
   source,cfgkey=(args+['',''])[idx:idx+2]
   if source and source!='nil':meta[name,'cfg']+=1
  options=','.join(re.findall(r'\b(\w+)\s*=',args[-1])) if args[-1].startswith('{') else ''
  if name=='AddDropdown' and args[2]=='true':meta['keyed']+=1
  if name=='AddDropdown' and 'Multiple' in options:meta['multiple']+=1
  if name=='AddTextBox' and len(args)>3 and args[3]=='true':meta['skip']+=1
 p=n.parent
 while p:
  if p.type=='for_statement':loop=str(p.start_point.row+1)+' '+loop
  if p.type=='function_definition':break
  p=p.parent
 label=title.split('"')[1] if '"' in title else ('Planters' if name=='AddOverviewCards' else 'Option '+str(line))
 folder=folders[key][0].split('"')[1] if key in folders else ''
 bound=cfgkey not in ('','nil')
 location=source.strip('"') if bound else ''
 field=cfgkey.strip('"') if bound else ''
 fixtures.append([line,tabs.index(tab)+1,folder,name,label,bound,cb=='yes',options,location,field,source.startswith('"')])
 rows.append([line,tab,folders[key][0] if key in folders else '',name,title,source,cfgkey,cb,options,loop.strip()])

assert len(rows)==543 and sum(f[5] and not f[6] for f in fixtures)==292
newroot=Parser(lang).parse(updated).root_node
assert not newroot.has_error
def contracts(tree):
    result=[]
    start=False
    for n in sorted(QueryCursor(Query(lang,'(function_call name: (dot_index_expression) @name)')).captures(tree)['name'],key=lambda x:x.start_byte):
        field=txt(n.child_by_field_name('field'))
        if field=='AddTab' and txt(n.child_by_field_name("table"))=="ui": start=True
        if not start:continue
        if field=='AddPriorities':
            result.append('RBC table')
        elif field.startswith('Add') and field!='Add':
            call=txt(n.parent).replace('\r','').replace('ScreenGui.Button.Visible = n','ui.Mobile(n)')
            if call.startswith('rbcBeePriorityFolder.AddButton('):
                call='RBC table'
            result.append(call)
    return result
# Keep the original catalogue for Studio. Compare production calls to the
# immediate pre-P5 release, including changes introduced since the UI port.
p4 = subprocess.check_output(["git", "show", "88358db020bdcb79acd37b200ea094c2fa30b9f3:release"], cwd=repo)
before, after = contracts(Parser(lang).parse(p4).root_node), contracts(newroot)
whirligig = 'rbcQuestFolder.AddSwitch("Whirligig to Hive", nil, "rbc", "whirligig"'
reset = 'convertFolder.AddSwitch("Reset When Converting", nil, "convert", "resetWhenConverting"'
new_controls = [c for c in after if '"rbc", "whirligig"' in c]
assert len(new_controls) == 1 and new_controls[0].startswith(whirligig)
assert sum(c.startswith(reset) for c in after) == 1

combo_controls = [c for c in after if '"rbc", "combobee' in c]
combo_bindings = (
    'Dropdown("Combo Bee Mode", Profiles.rbcComboBeeModes, nil, syncComboBees, "rbc", "combobeemode"',
    'Slider("Protect Top Priority", nil, 0, 10, "rbc", "combobeeprotect"',
    'Slider("Combo Min Round", nil, 1, 25, "rbc", "combobeeminround"',
    'Switch("Only With Combo Upgrades", nil, "rbc", "combobeeupgradesonly"',
)
assert len(combo_controls) == len(combo_bindings)
for call, binding in zip(combo_controls, combo_bindings):
    assert call.startswith("rbcBeePriorityFolder.Add" + binding), binding
    assert "Tooltip" in call and "Decimal" not in call, binding

showers = 'pass.AddSwitch("Farm Showers", function(on) state.syncFlightFeed(on) end, "autofarm", "farmshowers")'
ants = 'antFolder.AddSwitch("Auto Ant Challenge", function(on) watchFlowers(on) end, "ant", "enabled")'
assert after.count(showers) == 1 and after.count(ants) == 1
auto_oil = 'stickBugFolder.AddSwitch("Auto Oil", nil, "stickbug", "oil", { Tooltip = "Use Oil when a Stick Bug Challenge starts." })'
assert after.count(auto_oil) == 1
wait_bees = [c for c in after if '"ant", "waitforbees"' in c]
assert len(wait_bees) == 1 and wait_bees[0].startswith('antFolder.AddSwitch("Wait For Bees", nil, "ant", "waitforbees",')
assert 'Tooltip = "' in wait_bees[0] and "60 seconds" in wait_bees[0]
finish_groups = 'farmFolder.AddSwitch("Finish Precise Groups", nil, "autofarm", "precisegroup"'
finish_hint = 'Tooltip = "After choosing a Precise target, finish the reachable targets of that group before collecting tokens."'
assert sum(c.startswith(finish_groups) and finish_hint in c for c in after) == 1
assert 'threads:Cancel("windyfield")' not in updated.decode("utf8")

def unchanged(calls):
    # Pin the flight and fire subscriptions and the retirement of the Windy worker.
    result = []
    for c in calls:
        if c in combo_controls or c in wait_bees or c == auto_oil:
            continue
        if c.startswith(("Movement.", "detectedFolder.", "rbcUpgradeFolder.AddModal(", whirligig)):
            continue
        if c.startswith((reset, finish_groups, 'farmFolder.AddSwitch("Track Precise"', 'rbcFolder.AddSwitch("Track Mobs"')):
            c = re.sub(r',\s*\{\s*Tooltip\s*=\s*(?:\[\[.*?\]\]|"[^"]*"),?\s*\}(?=\)$)', "", c, flags=re.S)
        if c == showers:
            c = c.replace("function(on) state.syncFlightFeed(on) end", "nil")
        if c == ants:
            c = c.replace("function(on) watchFlowers(on) end", "nil")
        if c.startswith('windyFolder.AddSwitch("Auto Kill Windy Bee"'):
            c = re.sub(r'\n\n\s*if not n then\s*threads:Cancel\("windyfield"\)\s*end', '', c)
        result.append(c)
    return result

assert unchanged(before) == unchanged(after), (len(before), len(after))
assert "RBC table" in after
upgrade_modal = next((c for c in after if c.startswith('rbcUpgradeFolder.AddModal("Configure Upgrades"')), "")
for name in ("Autocomplete", "DDoS", "Monetize", "Multi-Core"):
    assert f'"{name}"' in upgrade_modal, name
movement = [c for c in after if c.startswith("Movement.")]
for title, key, hint in (
    ("Glider Tween Cover", "glidertweencover",
     "Opens the equipped Glider accessory on tweens of 20 studs or more. Tween speed stays the same."),
    ("Smart Glider Dash", "smartgliderdash",
     "Uses your equipped Glider at its native 70 studs/s when running is slower. Targets Precise marks, priority tokens, falling objects and safe Evade positions."),
):
    matches = [c for c in after if f'"vars", "{key}"' in c]
    assert len(matches) == 1 and matches[0].startswith(f'Movement.AddSwitch("{title}", nil, "vars", "{key}",'), key
    assert f'Tooltip = "{hint}"' in matches[0], title
for key in ("walkspeed", "tween"):
    for kind, suffix in (("Dropdown", "method"), ("Slider", "adaptivebonus"), ("Slider", "")):
        name = "tweenspeed" if key == "tween" and not suffix else key + suffix
        matches = [c for c in movement if c.startswith("Movement.Add" + kind) and f'"vars", "{name}"' in c]
        assert len(matches) == 1, name
        if suffix == "adaptivebonus":
            assert "nil, 0, 50," in matches[0] and "Decimal" not in matches[0]
ui = updated.decode("utf8").split('local Movement = config.AddFolder("Movement")', 1)[1]
for label in ("Fast Tween To Rares", "Run Without Autofarm", "Dynamic Walk Speed", "Dynamic WalkSpeed",
              '"walkdynamic"', '"walkspeed2"', '"fastraretween"', '"rares"'):
    assert label not in ui, label
for title, key in (("Lob", "lob"), ("Shower", "shower"), ("Coconut", "coconut"), ("Combo Coconut", "combococonut")):
    assert ui.count(f'fastSwitch("Fast {title} Tween","fast{key}tween"') == 1, title
assert any("Farm Hub Field" in c for c in after) and any("Allowed Fast Lobs" in c for c in after)
print(f"{len(after)} production call sites checked, {len(rows)} legacy Studio fixtures")
for t in tabs:
    print(t,sum(counts[t].values()),counts[t]['AddFolder'],sum(f[1]==tabs.index(t)+1 and f[5] and not f[6] for f in fixtures))
if len(sys.argv)>1:
    output = Path(sys.argv[1])
    # The argument names an output file, unlike CLI-based test runners.
    if output.suffix.lower() in {'.exe', '.com', '.dll'}:
        raise SystemExit("Refusing to overwrite an executable with the Studio fixture")
    # Only metadata and reviewed GUI modules go to Studio.
    code=''
    for name in ['UI','Bridge','Editors','Views','Host','Contracts','Smoke']:
        file=here.parent/'dist/KartaUI.luau' if name=='UI' else here/(name+'.luau')
        code+='local '+name+'=(function()\n'+file.read_text(encoding="utf-8")+'\nend)()\n'
    meta=json.dumps([tabs,fixtures],ensure_ascii=False,separators=(',',':'))
    assert ']===]' not in meta
    code+='local data=game.HttpService:JSONDecode([===['+meta+']===])\n'
    code+='local api,timing=Contracts(UI,Bridge,Editors,Views,Host,data)\nprint(timing,Smoke(api))\n'
    output.write_bytes(code.encode())
