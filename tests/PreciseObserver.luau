local Observer=require("../KartaCore/studio/PreciseObserver")
local now=0
local function clock() return now end
local function group() return {{id=1},{id=2},{id=3}} end
local f=Observer.new(clock,32)
assert(not f.begin(nil,group()))
assert(not f.begin("bee",{{id=1},{id=2}}))
assert(not f.begin("bee",{{id=1},{id=1},{id=3}}))
assert(not f.begin("bee",{{id=1},{id=2},{id=3},{id=4}}))
local a,b,c=group(),group(),group()
local x,y,z=f.begin("red",a),f.begin("blue",b),f.begin("red",c)
assert(x and y and z and x~=z)
assert(not f.touch(x,b[1]) and not f.touch(x,c[1]))
a[2].id=123
assert(not f.touch(x,a[2]))
a[2].id=2
assert(f.touch(x,a[2])==2 and not f.touch(x,a[2]))
assert(f.touch(y,b[3])==3 and f.touch(z,c[1])==1)
now=1
local n,d=f.finish(x)
assert(n==1 and d==1 and not f.touch(x,a[1]))
f.stop()
f.stop()
local snap=f.diagnostics()
assert(snap.active==0 and snap.stopped and snap.counts.stop==1)
assert(snap.counts.cancelled==2 and snap.counts.unobserved==6)
assert(not f.begin(9,group()) and not f.touch(z,c[3]))
local limited=Observer.new(clock,1)
local server=Observer.new(clock)
local batch=group()
batch[3].activated=true
local h=server.begin("bee",batch)
assert(h and not server.begin("other",batch))
assert(server.sample(h)==1 and server.sample(h)==1)
batch[1],batch[2]=batch[2],batch[1]
batch[1].activated=true
assert(server.sample(h)==2)
batch[2].activated=true
assert(server.finish(h)==3)
local history=server.diagnostics()
assert(history.counts.touch==3 and history.counts.complete==1)
assert(history.events[6].slot==3 and history.events[7].slot==2)
local first=limited.begin(1,group())
assert(not limited.begin(2,group()))
limited.finish(first)
assert(limited.begin(2,group()))
local stress=Observer.new(clock,256)
local orders={{1,2,3},{1,3,2},{2,1,3},{2,3,1},{3,1,2},{3,2,1}}
for round=1,100 do
	local handles,targets={},{}
	for i=1,100 do
		targets[i]=group()
		handles[i]=assert(stress.begin(i%10,targets[i]))
	end
	for j=1,3 do
		for i=100,1,-1 do
			local slot=orders[(round+i)%6+1][j]
			assert(not stress.touch(handles[i],targets[i%100+1][slot]))
			assert(stress.touch(handles[i],targets[i][slot])==slot)
		end
	end
	for i=1,100 do assert(stress.finish(handles[i])==3) end
end
local s=stress.diagnostics()
assert(s.counts.complete==10000 and s.counts.touch==30000 and s.counts.unexpectedId==30000)
assert(s.active==0 and #s.events==256 and s.removed==s.events[1].seq-1)
print("Precise Studio: 10000 casts, 30000 correct and 30000 foreign touches checked")
