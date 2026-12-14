-- Shared by Studio and CLI. Each run processes a fixed local sample.
return function(UI, Lifecycle, Scheduler)
    local registry = UI.SettingsRegistry.new()
    local components = {"Validate", "Index", "Summarize"}
    local groups = {{}, {}, {}}
    local defaults = {}
    local function register(section, id, name, kind, value, options)
        local d = options or {}
        d.id, d.name, d.kind, d.default = id, name, kind, value
        d.path, d.tab, d.section = "Setup / " .. name, 2, section
        if kind == "S" then
            d.step = 1
            d.validate = function(n, values)
                if n % 1 ~= 0 then return false, "Use whole numbers" end
                return values.low <= values.high, "Lower bound exceeds upper bound"
            end
        end
        registry:Register(d)
        defaults[id] = value
        table.insert(groups[section], id)
    end
    for i, name in ipairs(components) do
        register(1, name, name, "T", true)
        register(2, name .. "Weight", name .. " priority", "S", 4-i, {min=0,max=10})
    end
    local function parseScores(text)
        if #text > 512 then return nil end
        local list = {}
        for token in string.gmatch(text, "[^%s,;]+") do
            local value = tonumber(token)
            if not value or not (value >= 0 and value <= 100) or #list == 40 then return nil end
            table.insert(list, value)
        end
        if #list == 0 and text ~= "" then return nil end
        return list
    end
    register(3, "scores", "Scores (0–100)", "X", "", {
        description="Enter up to 40 scores separated by spaces or commas. Leave blank for demo data.",
        validate=function(text)
            return parseScores(text) ~= nil, "Enter 1–40 scores between 0 and 100"
        end,
    })
    register(3, "size", "Demo size", "S", 12, {min=1,max=40,depends={scores=""}})
    register(3, "rule", "Keep scores", "D", "Between", {
        items={"Between","Outside","All"}, allowed={"Between","Outside","All"},
    })
    register(3, "low", "Lower bound", "S", 30, {min=0,max=100})
    register(3, "high", "Upper bound", "S", 80, {min=0,max=100})
    register(3, "budget", "Deadline in ticks", "S", 6, {min=1,max=10})
    local profiles = {}
    local presets = {Balanced=defaults, Quick=table.clone(defaults), Audit=table.clone(defaults)}
    presets.Quick.size, presets.Quick.Summarize = 5, false
    presets.Audit.size, presets.Audit.rule, presets.Audit.ValidateWeight = 40, "Outside", 10
    local function apply(record)
        if type(record) ~= "table" or record.version ~= 1 or type(record.values) ~= "table" then
            return false, "Expected a Workbench v1 profile"
        end
        local values = record.values
        for key, value in defaults do
            if type(values[key]) ~= type(value) then return false, "Missing or invalid " .. key end
        end
        for key in values do
            if defaults[key] == nil then return false, "Unknown setting" end
        end
        return registry:Batch(values, "profile")
    end
    local function export()
        return {version=1, values=registry:Snapshot()}
    end
    local function save(slot)
        if not table.find({"A","B","C"}, slot) then return false, "Unknown slot" end
        profiles[slot] = export()
        return true
    end
    local function restore(slot)
        if not profiles[slot] then return false, "Empty slot" end
        return apply(profiles[slot])
    end
    local function preset(name)
        return apply({version=1, values=presets[name]})
    end

    local queue, revision, accepted, size
    local app = Lifecycle.new(function(add)
        local values, version = registry:Snapshot()
        if not (values.Validate or values.Index or values.Summarize) then
            error("Enable at least one component", 0)
        end
        queue = Scheduler.new(16)
        assert(add("queue", queue.close))
        local input = assert(parseScores(values.scores))
        revision, size = version, #input > 0 and #input or values.size
        local rows = {}
        for i = 1, size do
            local score = input[i] or (i * 37) % 101
            local inside = score >= values.low and score <= values.high
            if values.rule == "All" or inside == (values.rule == "Between") then
                table.insert(rows, {id=i, score=score})
            end
        end
        accepted = #rows
        local function validate()
            for _, row in ipairs(rows) do assert(row.score >= 0 and row.score <= 100) end
            return tostring(#rows) .. " valid rows"
        end
        local function index()
            local buckets = {}
            local count = 0
            for _, row in ipairs(rows) do
                local bucket = math.floor(row.score / 10)
                if not buckets[bucket] then buckets[bucket] = {} count += 1 end
                table.insert(buckets[bucket], row.id)
            end
            return tostring(count) .. " score buckets"
        end
        local function summarize()
            local total = 0
            for _, row in ipairs(rows) do total += row.score end
            return string.format("Mean %.1f", total / #rows)
        end
        local actions = {Validate=validate, Index=index, Summarize=summarize}
        for _, name in ipairs(components) do
            if values[name] then
                assert(queue.enqueue(name, values[name .. "Weight"], values.budget, function()
                    if #rows == 0 then return "Skipped", "No matching rows" end
                    return "Completed", actions[name]()
                end))
            end
        end
    end)

    local function start()
        local ok, why, _, cause = app.start()
        return ok, cause or why
    end
    local function advance(all)
        if app.snapshot().state ~= "Running" then return false, "Start a run first" end
        if #queue.snapshot().active == 0 then return false, "Finished. Stop to start again." end
        repeat
            queue.tick(queue.snapshot().now + 1)
        until not all or #queue.snapshot().active == 0
        return true
    end
    local function read()
        local _, current = registry:Snapshot()
        return {
            app=app.snapshot(), queue=queue and queue.snapshot(), revision=revision,
            current=current, accepted=accepted, size=size,
        }
    end
    return {
        registry=registry, groups=groups, start=start, stop=app.stop, advance=advance,
        read=read, export=export, apply=apply, save=save, restore=restore, preset=preset,
        destroy=function() app.destroy() registry:Destroy() end,
    }
end
