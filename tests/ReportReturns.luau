local s={run=1,key=1,returnCounts={0,0,0,0,0},carryReturns=0}
local state={farmReports={session=s}}
local function dispatchTarget(operation,m)
    m.reportRun,m.reportSlice,m.farmEvent=s.run,s.key,{}
    return operation()
end
local collectTarget=function(options)
-- INSERT WRAPPER

assert(collectTarget(function() return nil end)==nil)
assert(collectTarget(function() return false end)==false)
assert(collectTarget(function() s.key+=1 return 7 end)==7)
for _,message in {"return","failure"} do
    local ok,err=pcall(collectTarget,function() error(message,0) end)
    assert(not ok and err==message)
end
collectTarget(function() s.run+=1 end)
assert(s.carryReturns==1 and table.concat(s.returnCounts,",")=="1,1,1,1,1")
print("Return categories, interval rollover and session isolation passed")
