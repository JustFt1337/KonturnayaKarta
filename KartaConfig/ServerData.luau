-- Decode versioned catalog data without sharing mutable state with the input.
local listNames = {"lobNames", "speedMethods", "rbcMasks", "rbcTools", "rbcComboBeeModes"}

local function finite(n)
    return type(n) == "number" and n > -math.huge and n < math.huge
end

local function arrayOf(list, test, length)
    if type(list) ~= "table" or #list == 0 or (length and #list ~= length) then return false end
    local count = 0
    for i, value in pairs(list) do
        if type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > #list or not test(value) then
            return false
        end
        count += 1
    end
    return count == #list
end

local function label(s)
    return type(s) == "string" and #s > 0
end

local function copyCatalog(value, depth)
    if type(value) ~= "table" then
        if type(value) == "string" or type(value) == "boolean" or finite(value) then return value end
        return nil
    end
    if depth > 32 then return nil end
    local copy = {}
    for key, item in pairs(value) do
        local child = copyCatalog(item, depth + 1)
        if child == nil then return nil end
        copy[key] = child
    end
    return copy
end

return function(data, newVector)
    if type(data) ~= "table" or data.schemaVersion ~= 1 then return nil end
    local info, locations, lists = data.planterInfo, data.locations, data.Profiles
    if type(info) ~= "table" or type(info.planters) ~= "table" or not next(info.planters)
        or type(locations) ~= "table" or type(locations.blender) ~= "table"
        or type(lists) ~= "table" then return nil end

    local profiles = {}
    for _, name in ipairs(listNames) do
        if not arrayOf(lists[name], label) then return nil end
        profiles[name] = table.clone(lists[name])
    end
    local result = {blender = {}}
    for item, enabled in pairs(locations.blender) do
        if not label(item) or type(enabled) ~= "boolean" then return nil end
        result.blender[item] = enabled
    end
    local count = 0
    for name, point in pairs(locations) do
        if name ~= "blender" then
            if not label(name) or not arrayOf(point, finite, 3) then return nil end
            count += 1
        end
    end
    if count == 0 then return nil end
    local planters = copyCatalog(info, 0)
    if not planters then return nil end
    planters.timers = {}
    newVector = newVector or Vector3.new
    for name, point in pairs(locations) do
        if name ~= "blender" then
            result[name] = newVector(point[1], point[2], point[3])
        end
    end
    return {planterInfo = planters, locations = result, Profiles = profiles}
end
