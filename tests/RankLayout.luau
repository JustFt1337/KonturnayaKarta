-- Run the output of python tests/RankLayout.py in Studio. No live GUI is mounted.
local w={scale={Scale=1}}
local handles,clicks={},{}
function w:box(p,x,y,a,h,_,_,_,class)
	local node=Instance.new(class or "Frame")
	node.Size=UDim2.fromOffset(a,h)
	node.Position=UDim2.fromOffset(x,y)
	node.Parent=p
	return node
end
function w:glass(p,x,y,a,h) return self:box(p,x,y,a,h) end
function w:Scroll(p,x,y,a,h) return self:box(p,x,y,a,h,nil,nil,nil,"ScrollingFrame") end
function w:setTextSize(label,size) label.TextSize=size end
function w:label(p,text,x,y,a,h)
	local l=self:box(p,x,y,a,h,nil,nil,nil,"TextLabel")
	l.Text=text
	return l
end
function w:button(_,_,_,_,_,fn) table.insert(clicks,fn) end
function w:Tooltip()end
function w:RowHover() end
function w:Setting(p,id,x,y,a) return self:box(p,x,y,a,48) end
function w:animate(obj,props) for k,v in props do obj[k]=v end end
function w:dragOn(_,fn) table.insert(handles,fn) end
function w:Thumbnail(p,key,x,y,size)
	assert(manifest[key],key)
	return self:box(p,x,y,size,size,nil,nil,nil,"ImageLabel")
end
assert(tokenCatalog.Smiley.background==Color3.new(1,1,1) and not tokenCatalog["Bear Morph"].background)
function w:Choose(list,fn) fn(list[1],1) end
local view={host=Instance.new("Frame"),width=724,height=300,rows={}}
local api={window=w,env={save=function()return true end}}
local ranks,selected={},{}
local list={"Focus","Inspire","Bear Morph"}
local function inline(p,y,a)
	return E.rankList(api,p,y,a,list,ranks,tokenCatalog,function()end,{groupable=true,folders={},selected=selected})
end
local rows={{group="Sprouts",collapsed=true},{d={id="Farm Sprouts"}},{d={id="Allowed Fields"}}}
for i=1,4 do table.insert(rows,{d={id="filter"..i},hidden=true,depth=1}) end
table.insert(rows,{inline=inline})
table.insert(rows,{group="Event filters"})
table.insert(rows,{d={id="Sprout Hop"}})
table.insert(rows,{d={id="Rarity"},depth=1,hidden=true})
V.page(api,w,view,{rows=rows})
clicks[1]()
local body=view.rows["Farm Sprouts"].Parent
assert(body.Position.Y.Offset==0 and body.Parent.Size.Y.Offset==96+4+3*52)
assert(view.rows["Allowed Fields"].Position.Y.Offset==48)
assert(view.rows["Sprout Hop"].Parent.Position.Y.Offset==0)
rows[3].hidden=false
rows[4].hidden=false
view.reflow(false)
assert(body.Position.Y.Offset==0 and body.Parent.Size.Y.Offset==144+4+3*52)
local sc=body:FindFirstAncestorWhichIsA("ScrollingFrame")
handles[3](Vector3.new(20,180,0))(Vector3.new(20,76,0))
w.afterDrag()
assert(sc.ScrollingEnabled and ranks["Bear Morph"]==1)
handles[2](Vector3.new(20,180,0))(Vector3.new(body.AbsolutePosition.X+83,128,0))
w.afterDrag()
assert(ranks.Inspire==ranks.Focus and not selected.Focus and not selected.Inspire)
local buffs=require(ReplicatedStorage.Game.Progression.Buffs)
local matched=0
for name,item in pairs(tokenCatalog) do
	local data=buffs.GetType(name)
	if data then
		assert(item.background==data.Color and item.tint==data.IconColor,name)
		assert(manifest[item.image].id:match("%d+")==data.Icon:match("%d+"),name)
		matched+=1
	end
end
local petals=0
for name,hex in pairs(state.petalBackgrounds) do
	local data=buffs.GetType(name.." Petal")
	assert(data.Color:ToHex()==hex and manifest["petal/bloom"].id==data.Icon)
	petals+=1
end
assert(petals==13)
view.host:Destroy()
return string.format("Nested layout, drag and folder OK. %d buff definitions and %d petals verified.",matched,petals)
