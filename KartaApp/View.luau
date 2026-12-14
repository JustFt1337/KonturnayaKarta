-- KartaUI Showcase composition: native pages, cached views, settings and cards.
local http = game:GetService("HttpService")
local model = create(UI, Lifecycle, Scheduler)
local transfer = ""
local slot = "A"
local occupied = {}

local function content(w, v, height)
    return w:Scroll(v.host, 0, 0, v.width, v.height, height), v.width - 12
end

local function home(w, v)
    local p, width = content(w, v, 332)
    local a = width / 3
    local status = w:StatCard(p, "Lifecycle", "", 4, 0, a)
    local rows = w:StatCard(p, "Matching rows", "", a+4, 0, a)
    local pending = w:StatCard(p, "Pending", "", a*2+4, 0, a)
    local summary = w:label(p, "", 4, 65, width-8, 24, "Description")
    local nextJobs = w:label(p, "", 4, 93, width-8, 32, "Body", "Accent")
    local hint = w:label(p, "", 4, 184, width-8, 54, "Body")
    hint.TextWrapped = true
    local function draw()
        local s = model.read()
        local q = s.queue
        status.Text = s.app.state
        rows.Text = q and (s.accepted .. " / " .. s.size) or "—"
        pending.Text = tostring(q and #q.active or 0)
        summary.Text = string.format("Run %d    ·    Tick %d    ·    Resources %d    ·    Settings v%d",
            s.app.run, q and q.now or 0, s.app.live, s.current)
        nextJobs.Text = if not q then "Local sample   /   0–100 scores"
            elseif #q.active == 0 then "Queue empty"
            else table.concat(q.active, "   →   ")
        hint.Text = if s.app.state == "Idle" then "Review Setup or start a new sample. Previous results stay in History until Start."
            elseif s.revision ~= s.current then "Settings changed. Stop and start to use the new values."
            elseif #q.active == 0 then "Open History to inspect results. Stop before starting a new sample."
            else "Step runs one task. Finish processes the queue. Stop cancels pending work."
    end
    v.resume = draw
    local actions = {
        {"Start",model.start}, {"Step",function() return model.advance(false) end},
        {"Finish",function() return model.advance(true) end}, {"Stop",model.stop},
    }
    for i, action in ipairs(actions) do
        w:Action(p, action[1], (i-1)*width/4, 134, width/4-5, function()
            local ok, err = action[2]()
            if not ok then w:Notify(tostring(err)) end
            draw()
        end, i == 1)
    end
    w:Action(p, "Edit setup", 0, 252, width/2-5, function() w:Show(2,1) end)
    w:Action(p, "View history", width/2, 252, width/2-5, function() w:Show(4,1) end)
end

local function profiles(w, v)
    local p, width = content(w, v, 390)
    local selected = w:StatCard(p, "Session slot", "", 4, 0, width-8)
    local function draw()
        selected.Text = slot .. (occupied[slot] and "  /  saved" or "  /  empty")
    end
    v.resume = draw
    local function report(ok, err)
        w:Notify(ok and "Settings applied to next run" or tostring(err))
        draw()
    end
    local function confirm(title, fn)
        w:Modal({Title=title, Message="This replaces current values.", Callback=function(yes)
            if yes then fn() end
        end})
    end
    local third = width/3
    w:Action(p, "Select", 0, 70, third-5, function()
        w:ProfilePicker({"A","B","C"}, function(name) slot = name draw() end, "Session slots")
    end)
    w:Action(p, "Save", third, 70, third-5, function()
        local target = slot
        local function save()
            if model.save(target) then occupied[target] = true draw() w:Notify("Saved slot "..target) end
        end
        if occupied[target] then confirm("Overwrite slot "..target.."?", save) else save() end
    end, true)
    w:Action(p, "Restore", 2*third, 70, third-5, function()
        local target = slot
        if not occupied[target] then w:Notify("Empty slot") return end
        confirm("Restore slot "..target.."?", function() report(model.restore(target)) end)
    end)
    w:Action(p, "Apply preset", 0, 122, width-5, function()
        w:ProfilePicker({"Balanced","Quick","Audit"}, function(name)
            confirm("Apply "..name.."?", function() report(model.preset(name)) end)
        end, "Presets")
    end)
    local note = w:label(p, "Slots last until close. Copy exported JSON to keep it between sessions.",
        4, 171, width-8, 52, "Description")
    note.TextWrapped = true
    local input = w:label(p, transfer, 4, 222, width-8, 42, "Body", "Accent", "Left", true)
    input.ClearTextOnFocus = false
    input.PlaceholderText = "Paste Workbench v1 JSON"
    input:GetPropertyChangedSignal("Text"):Connect(function() transfer = input.Text end)
    w:Action(p, "Export JSON", 0, 276, width/2-5, function()
        input.Text = http:JSONEncode(model.export())
        input:CaptureFocus()
        input.CursorPosition = #input.Text + 1
        input.SelectionStart = 1
    end)
    w:Action(p, "Import JSON", width/2, 276, width/2-5, function()
        if #input.Text > 4096 then w:Notify("Max 4096 bytes") return end
        local ok, data = pcall(http.JSONDecode, http, input.Text)
        if not ok then w:Notify("Invalid JSON") return end
        confirm("Import settings?", function() report(model.apply(data)) end)
    end)
end

local function history(w, v)
    local p, width = content(w, v, 340)
    local total = w:StatCard(p, "Terminal events", "", 4, 0, width/2)
    local revision = w:StatCard(p, "Run settings", "", width/2, 0, width/2)
    local counts = w:label(p, "", 4, 62, width-8, 56, "Description")
    counts.TextWrapped = true
    local lines = {}
    for i = 1, 3 do
        lines[i] = w:label(p, "", 4, 120+(i-1)*49, width-8, 48, "Body")
        lines[i].TextWrapped = true
    end
    v.resume = function()
        local s = model.read()
        local log = s.queue and s.queue.log
        total.Text = tostring(log and log.total or 0)
        revision.Text = s.revision and "v"..s.revision or "—"
        local tokens = {}
        for _, name in ipairs({"Completed","Skipped","Cancelled","Timeout","Failed"}) do
            table.insert(tokens, name.." "..(log and log.counts[name] or 0))
        end
        counts.Text = table.concat(tokens, "   ·   ")
        for i, line in ipairs(lines) do
            local event = log and log.events[i]
            line.Text = if event then string.format("%d   %s   /   %s   %s",
                event.at,event.name,event.outcome,event.detail or "")
                elseif i == 1 then "No results yet. Start and step a sample." else ""
        end
    end
    w:Action(p, "Back to run", 0, 280, width-5, function() w:Show(1,1) end)
end

local sections = {}
for i, name in ipairs({"Components","Priorities","Rules"}) do
    sections[i] = {name=name,build=function(w,v) w:RuleGroup(v,model.groups[i]) end}
end
local window = UI:CreateApp({
    Title="KARTA", Theme="Amethyst", Registry=model.registry, UseBlur=false,
    Pages={
        {name="Run", icon="Home", sections={{name="Workbench",build=home}}},
        {name="Setup", icon="Config", sections=sections},
        {name="Profiles", icon="Hive", sections={{name="Local profiles",build=profiles}}},
        {name="History", icon="Stats", sections={{name="Run history",build=history}}},
    },
    Cleanup=model.destroy,
})
print("Karta Workbench ready")
