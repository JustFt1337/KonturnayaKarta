from pathlib import Path
src=Path('release').read_text(encoding="utf8")
def block(a,b):
 i=src.index(a)
 return src[i:src.index(b,i)]
for name in ['PuffForecast','LobTracker']:
 print('local '+name+'=(function()\n'+Path('KartaCore/studio/'+name+'.luau').read_text(encoding='utf8')+'\nend)()')
print('local state,availableFields={},{}\nlocal getFieldAt')
print(block('getFieldAt = function(point)','isPathClear = function'))
print(block('function state.sporeField(point)','-- BEGIN FARM PUFF FORECAST'))
print(block('state.lobNames={','local icons={}'))
print('local function setup(workspace,RunService,TweenService,getRootPart,getHumanoid,cfg,currentField)')
print(block('local function eligible(opts,pos)','local function combo(opts)'))
print(block('local function lobTarget(opts)','local function puppy(opts)'))
print('return lobTarget end')
print('local function receiver(decoder,cfg) local loaded=true')
print(block('local function emit(name,data)','function state.observeLob(data)'))
print(block('local function receive(...)','connections:Add("flightFX"'))
print('return receive end')
print(Path('tests/Flights.luau').read_text(encoding='utf-8-sig'))
