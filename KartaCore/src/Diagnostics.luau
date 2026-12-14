local function new(capacity)
    assert(type(capacity) == "number" and capacity >= 1 and capacity % 1 == 0)
    local counts = {Completed = 0, Skipped = 0, Cancelled = 0, Timeout = 0, Failed = 0}
    local ring, sequence = {}, 0

    local function record(name, outcome, at, detail, waitTime, duration)
        assert(type(name) == "string" and counts[outcome] ~= nil)
        assert(type(at) == "number" and math.abs(at) < math.huge)
        assert(detail == nil or type(detail) == "string")
        assert(waitTime == nil or (type(waitTime) == "number" and waitTime >= 0))
        assert(duration == nil or (type(duration) == "number" and duration >= 0))
        local slot = sequence % capacity + 1
        sequence += 1
        counts[outcome] += 1
        ring[slot] = table.freeze({
            id = sequence, name = name, outcome = outcome, at = at, detail = detail,
            waitTime = waitTime, duration = duration,
        })
        return ring[slot]
    end

    local function snapshot()
        local events = {}
        for i = math.max(0, sequence - capacity), sequence - 1 do
            table.insert(events, ring[i % capacity + 1])
        end
        return {total = sequence, counts = table.clone(counts), events = events}
    end

    return table.freeze({record = record, snapshot = snapshot})
end

return table.freeze({new = new})
