// Runs inside AtlasImport after a real import, export and profile switch.
// No game startup. Supply world data and a clock, keep production dispatch.
export function farmingRuntime(section) {
return `
do
 local cfg=mc
 local now=10
 local os={clock=function() return now end,time=function() return now end}
 local state={ability={},farmEpoch=1,checkFarmPass=function() end,boostsgrid={Parent=true}}
 local localPlayer={Character={},CoreStats={Pollen={Value=0},Capacity={Value=100}}}
 function localPlayer:FindFirstChild(name) return self[name] end
 localPlayer.CoreStats.FindFirstChild=localPlayer.FindFirstChild
 local currentField=true
 local function getFieldAt() return true end
 local function distanceTo(p) return p.X end
 local function getHumanoid() return {WalkSpeed=20} end
 local Vector3={}
 local mt={__sub=function(a,b) return Vector3.new(a.X-b.X,0,a.Z-b.Z) end}
 function Vector3.new(x,y,z) return setmetatable({X=x,Y=y,Z=z,magnitude=math.sqrt(x*x+z*z)},mt) end
 local position, vector=Vector3.new(0,0,0),Vector3.new(6,0,6)
 local function tile(id,value)
  local bg={Visible=true,Icon={Image=id,ImageTransparency=0,Visible=true},Text={Text=value,Visible=true}}
  local function child(self,key) return self[key] end
  bg.FindFirstChild=child
  return {Visible=true,FindFirstChild=child,BG=bg}
 end
 local x,scorch=tile("2594637519","22/25"),tile("5101327864","23/30")
 state.passivesgrid={Parent=true,GetChildren=function() return {x,scorch} end}
 local buffs={Graph={redboost={Text="x8"}}}
 local views={tokens={},bear={},smiley={}}
 local marks={}
 local tracked={tokenCollected={},precisionStations=function() return {} end,dupeViews=function() return views end,fieldTokens=function() return {} end,
  particles=function(group) return group=="precise" and marks or {} end,
  cooling=function() return false end,world=function() return {} end,
  fireView=function() return {sample={Position=position,Size=2}} end,
  showers={},showerClock={},combococonuts={},coconuts={},puppyball={},leaves={}}
 local tokenPriority={autofarm={},sprout={},duped={}}
 local touchedMarks={}
 local gameApi={BuffTile=true}
 local reads,remaining=0,0
 local function secureCall(_,name)
  assert(name=="Focus")
  reads+=1
  if remaining=="failed" then error("timer unavailable") end
  if remaining then return {TimerDur=20,TimerStart=now-20+remaining} end
 end
 ${section("local buffNames = {","-- BEGIN FARM TRACE")}
 local threads={Get=function() return nil end}
 local pickTarget,collectTarget,farmStep,collectObject
 ${section("-- BEGIN FARM TRACE","-- BEGIN TOKEN INDEX")}
 ${section("-- BEGIN FARM ENGINE","collectObject = function(")}
 local walked
 local function walkTo(point) walked=point end
 function state.withFieldMotion(fn)
  return fn({humanoid={MoveTo=function(_,point) walkTo(point) end}},state.checkFarmPass)
 end
 local heartbeat
 local RunService={Heartbeat={Wait=function() now+=0.1 if heartbeat then heartbeat() end return true end}}
 ${section("local function walkOnto(targetObject", "local function collectToken(token,options)")}
 ${section("local function dispatchTarget(options,measurement)", "walkPattern = function()")}
 local function expect(kind,opts)
  state.targetFailure=nil
  local actual=pickTarget(opts or {})
  assert(not state.targetFailure,state.targetFailure)
  assert(actual==kind,"expected "..tostring(kind)..", got "..tostring(actual))
 end
 local smile={Name=true,Position=position,Start=0,ID=12}
 views.smiley[12]=smile
 af.farmdupedtokens=false
 scorch.BG.Text.Text="22/30"
 expect("Duped Smiley")
 scorch.BG.Text.Text="23/30"
 expect("Duped Smiley")
 smile.Position=Vector3.new(35,0,0)
 expect(nil)
 smile.Position=position
 buffs.Graph.redboost.Text="x7"
 expect(nil)
 buffs.Graph.redboost.Text="x8"
 local disk={Name=true,Position=position}
 tracked.showers[disk],tracked.showerClock[disk]=true,now
 expect("Shower")
 now+=2
 expect("Duped Smiley")
 expect(nil,{loot=true})
 local aura={Parent=state.boostsgrid,Text="49",IsDescendantOf=function() return true end,IsA=function() return false end}
 buffs["Scorching Star Aura"]=aura
 af.scorchingscore=50
 state.observeLocalFX("X-Flame",{Action="Use"})
 expect("X-Flame")
 -- Enter through the actual Farm Near Position branch and drive a complete pass.
 local function positionPass(side)
  local autofarm,options=af,{ignoreflower=true}
  local function getRootPart() return {Position=position} end
  af.farmposenabled,af.farmposition=true,side
  walked=nil
  ${section("if not autofarm.farmposenabled then","\n\t\t\t\telse\n\t\t\t\t\twalkPattern()")}
  return options
 end
 tracked.dupedsmiley=views.smiley
 local centered=positionPass("Center")
 assert(walked and state.targetStage=="X-Flame","Center suppressed the active X-Flame window")
 assert(centered.range==40 and not centered.xflame,"pass mutated caller")
 expect("Duped Smiley",{range=40,origin=position})
 expect(nil,{loot=true,fieldPosition="Center",range=40,origin=position})
 for _,side in ipairs({"Left","Right"}) do
  local options=positionPass(side)
  assert(walked and (options.origin-walked).magnitude<=40)
 end
 state.clearAbilityWindows()
 heartbeat=function() views.smiley[12]=nil end
 centered=positionPass("Center")
 heartbeat=nil
 views.smiley[12]=smile
 centered.stepOwned=true
 expect("Duped Smiley",centered)
 assert(centered.xflame and centered.range==30,"no center line-up")
 af.farmposenabled=false
 state.observeLocalFX("X-Flame",{Action="Use"})
 aura.Text="50"
 expect("X-Flame")
 aura.Text="51"
 expect("Duped Smiley")
 af.scorchingscore=0
 expect("X-Flame")
 local cross={Name="Crosshair",Position=position,BrickColor={Name="Red"}}
 marks[cross]=true
 buffs.Precision={Text={Text="x10"},Percent={Size={Y={Scale=0.32}}}}
 expect("Precise")
 buffs.Precision.Percent.Size.Y.Scale=0.35
 expect("X-Flame")
 state.precise=true
 tracked.precise2,tracked.precisegroup={},{}
 af.trackprecise=false
 buffs.Precision=nil
 expect("Precise")
 af.trackprecise=true
 expect("Precise")
 local event={Name=true,Position=position,ID=1}
 tracked.precise2[1]=event
 expect("Precise2")
 tracked.precise2[1]=nil
 marks[cross]=nil
 now+=12
 expect("Duped Smiley")
 state.observeLocalFX("X-Flame",{Action="Use"})
 state.farmEpoch+=1
 expect("Duped Smiley")
 -- Complete one cached charge, then replace an operation while it waits.
 tracked.dupedsmiley=views.smiley
 assert(not state.farmTrace and state.toggleFarmTrace())
 smile.ChargeStart=now-2
 farmStep({ignoreflower=true})
 assert(views.smiley[12]==nil,"charge left the same ID selectable")
 views.smiley[12]=smile
 smile.ChargeStart=nil
 local replacement=table.clone(smile)
 local start=now
 heartbeat=function() views.smiley[12]=replacement end
 farmStep({ignoreflower=true})
 assert(views.smiley[12]==replacement and now-start<0.2,"reused ID blocked the pass")
 buffs["Scorching Star Aura"]=nil
 assert(state.farmTrace.times["Duped Smiley"].calls==2)
 assert(state.farmTrace.times.Selection.calls==2)
 local report=state.farmReport()
 assert(report[3][2]:find("Duped Smiley") and report[2][2]:find("Smiley on"))
 heartbeat=function() error("return",0) end
 local ok,err=pcall(farmStep,{ignoreflower=true})
 assert(not ok and err=="return" and state.farmTrace.counts["Duped Smiley cancelled"]==1)
 assert(not state.toggleFarmTrace() and state.farmTrace==nil)
 local expiry={}
 local threads={Launch=function(_,_,_,f) table.insert(expiry,f) end}
 local workspace={ServerTime={Value=0}}
 local threadCount=0
 local events={dupedmap={},${section("DupedTokenSpawn = function(owner", "DupedTokenDestroy = function(")}}
 views.smiley[12]=nil
 local data={ID="abc",Pos=position,Icon="rbxassetid://5877939956",EndTime=20}
 events:DupedTokenSpawn(data)
 events:DupedTokenSpawn(data)
 expiry[1]()
 assert(views.smiley.abc,"old expiry removed replacement")
 assert(af.smileytime==0)
 expect("Duped Smiley")
 af.smileytime=4
 expect(nil)
 now+=af.smileytime+0.1
 expect("Duped Smiley")
 expiry[2]()
 expect(nil)
 -- Link and selected abilities must also respect the horizontal line-up radius.
 local drops={}
 tracked.tokenlink={}
 tracked.fieldTokens=function() return drops end
 local function drop(id,x)
  local item={Name=true,Icon="rbxassetid://"..id}
  drops[item]={position=Vector3.new(x,0,0)}
  return item
 end
 local link=drop("1629547638",31)
 tokenPriority.autofarm["1629547638"]=true
 tokenPriority.autofarm["4519549299"]=true
 drop("4519549299",32)
 expect(nil)
 drops[link].position=Vector3.new(30,0,0)
 expect("Token")
 drops[link]=nil
 local ordinary=drop("999",1)
 local focus=drop("1629649299",6)
 drop("1629649299",9)
 for _,sample in ipairs({{false,focus},{4,focus},{5,ordinary},{"failed",ordinary}}) do
  reads,remaining=0,sample[1]
  local kind,item=pickTarget({})
  assert(kind=="Token" and item==sample[2] and reads==1,"buff timer arbitration")
 end
end
`;
}
