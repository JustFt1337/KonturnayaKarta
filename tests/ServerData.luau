-- The Python catalog test passes only the decoded JSON fixture and the local module.
return function(decode, data)
    local calls = 0
    local function vector(x, y, z)
        calls += 1
        return {X = x, Y = y, Z = z}
    end
    for _, version in {0, 2, "1", false} do
        local bad = table.clone(data)
        bad.schemaVersion = version
        assert(not decode(bad, vector))
    end
    assert(not decode({}, vector))
    for _, key in {"planterInfo", "locations", "Profiles", "schemaVersion"} do
        local bad = table.clone(data)
        bad[key] = nil
        assert(not decode(bad, vector))
    end
    local bad = table.clone(data)
    bad.locations = table.clone(data.locations)
    for _, point in {{1, 2}, {1, 2, 3, 4}, {1, 2, false}, {1, 2, math.huge}, {1, 2, 0/0}} do
        bad.locations.test = point
        assert(not decode(bad, vector))
    end
    bad.locations.test = nil
    bad.locations.blender = {bad = 1}
    assert(not decode(bad, vector))
    for name in pairs(data.Profiles) do
        bad = table.clone(data)
        bad.Profiles = table.clone(data.Profiles)
        bad.Profiles[name] = {"ok", 4}
        assert(not decode(bad, vector))
    end
    assert(calls == 0)

    local function sameCopy(a, b)
        assert(a ~= b)
        for k, item in pairs(a) do
            if type(item) == "table" then sameCopy(item, b[k]) else assert(item == b[k]) end
        end
    end
    local result = assert(decode(data, vector))
    assert(calls == 16)
    sameCopy(data.planterInfo, result.planterInfo)
    sameCopy(data.Profiles, result.Profiles)
    sameCopy(data.locations.blender, result.locations.blender)
    for name, pos in pairs(data.locations) do
        if name ~= "blender" then
            local v = result.locations[name]
            assert(v.X == pos[1] and v.Y == pos[2] and v.Z == pos[3])
        end
    end
    assert(data.planterInfo.timers == nil and next(result.planterInfo.timers) == nil)
    result.planterInfo.timers.example = 1
    assert(not next(decode(data, vector).planterInfo.timers))
end
