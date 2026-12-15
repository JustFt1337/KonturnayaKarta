// Runs inside AtlasImport after a real import, export and profile switch.
// No game startup. Supply world data and a clock, keep production dispatch.
export function farmingRuntime(section) {
return `
do
 local cfg=mc
 local now=10
 local os={clock=function() return now end}
 local state={ability={},farmEpoch=1,checkFarmPass=function() end,boostsgrid={Parent=true}}
 local localPlayer={Character={},CoreStats={Pollen={Value=0},Capacity={Value=100}}}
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
 local tracked={precisionStations=function() return {} end,dupeViews=function() return views end,fieldTokens=function() return {} end,
  particles=function(group) return group=="precise" and marks or {} end,
  cooling=function() return false end,world=function() return {} end,
  fireView=function() return {sample={Position=position,Size=2}} end,
  showers={},showerClock={},combococonuts={},coconuts={},puppyball={},leaves={}}
 local tokenPriority={autofarm={},sprout={},duped={}}
 local touchedMarks={}
 local pickTarget
 ${section("-- BEGIN FARM PRECISION","-- BEGIN TOKEN INDEX")}
 ${section("-- BEGIN FARM ENGINE","collectObject = function(")}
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
 marks[cross]=nil
 now+=12
 expect("Duped Smiley")
 state.observeLocalFX("X-Flame",{Action="Use"})
 state.farmEpoch+=1
 expect("Duped Smiley")
end
`;
}
