-- Pure checks on synthetic records. No client objects, profile access or side effects.
local Policy = {}
local MAX = 9007199254740991
function Policy.integer(n, min, max)
	return type(n) == "number" and n >= min and n <= (max or MAX) and n % 1 == 0
end
function Policy.round(value)
	if type(value) == "string" then
		local digits = value:match("^Round (%d+)$") or value:match("^(%d+)$")
		value = digits and tonumber(digits)
	end
	if Policy.integer(value, 1, 25) then
		return value
	end
	return nil
end
-- Display fields must not pass arbitrary tables or booleans to UI consumers.
local function validText(value)
	return type(value) == "string" and value:find("%S") ~= nil
end
local function numberField(value, min)
	if value == nil then
		return "Missing"
	end
	if not Policy.integer(value, min) then
		return "Invalid"
	end
	return nil
end
function Policy.review(snapshot, rule, offer)
	for i = 1, 3 do
		local v = select(i, snapshot, rule, offer)
		if v == nil then
			return "Missing", "record"
		end
		if type(v) ~= "table" then
			return "Invalid", "record"
		end
	end
	if type(rule.id) ~= "string" or rule.id == "" or type(offer.id) ~= "string" or offer.id == "" then
		return "Invalid", "id"
	end
	if offer.id ~= rule.id then
		return "Unrelated", "id"
	end
	if type(rule.enabled) ~= "boolean" then
		return "Invalid", "enabled"
	end
	if not rule.enabled then
		return "Rejected", "disabled"
	end
	local round = Policy.round(snapshot.round)
	if not round then
		return if snapshot.round == nil then "Missing" else "Invalid", "round"
	end
	local excluded = rule.excluded
	if excluded ~= nil and excluded ~= false then
		if type(excluded) ~= "table" then
			return "Invalid", "excluded"
		end
		local v = excluded["Round " .. round]
		if v ~= nil and type(v) ~= "boolean" then
			return "Invalid", "excluded"
		end
		if v then
			return "Rejected", "excluded"
		end
	end
	for _, spec in ipairs({
		{ "balance", snapshot.balance, 0 },
		{ "cost", offer.cost, 0 },
		{ "level", offer.level, 0 },
		{ "cap", rule.cap, 1 },
	}) do
		local errorCode = numberField(spec[2], spec[3])
		if errorCode then
			return errorCode, spec[1]
		end
	end
	if offer.level >= rule.cap then
		return "Rejected", "cap"
	end
	if snapshot.balance < offer.cost then
		return "Rejected", "balance"
	end
	return "Eligible", "checked"
end
function Policy.inspect(snapshot, rule, offers)
	if offers == nil then
		return "Missing", "offers"
	end
	if type(offers) ~= "table" or type(rule) ~= "table" or type(rule.id) ~= "string" or rule.id == "" then
		return "Invalid", "catalogue"
	end
	local found
	for _, entry in pairs(offers) do
		if type(entry) == "table" and entry.id == rule.id then
			if found then
				return "Invalid", "duplicate"
			end
			found = entry
		end
	end
	if not found then
		return "Missing", "offer"
	end
	return Policy.review(snapshot, rule, found)
end
-- Stable display order only. Ties never depend on input iteration.
function Policy.roster(rows)
	if rows == nil then
		return nil, "Missing"
	end
	if type(rows) ~= "table" then
		return nil, "Invalid"
	end
	local out, seen = {}, {}
	for _, row in pairs(rows) do
		if type(row) ~= "table" then
			return nil, "Invalid", "record"
		end
		if row.id == nil then
			return nil, "Missing", "id"
		end
		if not validText(row.id) or seen[row.id] then
			return nil, "Invalid", "id"
		end
		if row.rank == nil then
			return nil, "Missing", "rank"
		end
		if not Policy.integer(row.rank, 1, 46) then
			return nil, "Invalid", "rank"
		end
		seen[row.id] = true
		table.insert(out, { id = row.id, rank = row.rank })
	end
	table.sort(out, function(left, right)
		return left.rank < right.rank or left.rank == right.rank and left.id < right.id
	end)
	return out
end
function Policy.remaining(limit, used)
	if not Policy.integer(limit, 0, 5) or not Policy.integer(used, 0) then
		return nil
	end
	return math.max(0, limit - used)
end
-- Independent projection for the inspector. No pair-dependent choice of ordering.
function Policy.tasks(rows)
	if rows == nil then
		return nil, "Missing"
	end
	if type(rows) ~= "table" then
		return nil, "Invalid"
	end
	local seen, out = {}, {}
	for _, row in pairs(rows) do
		if type(row) ~= "table" then
			return nil, "Invalid", "record"
		end
		if row.id == nil then
			return nil, "Missing", "id"
		end
		if not validText(row.id) or seen[row.id] then
			return nil, "Invalid", "id"
		end
		if row.name ~= nil and not validText(row.name) then
			return nil, "Invalid", "name"
		end
		for _, field in { "reward", "completed", "goal" } do
			local problem = numberField(row[field], field == "goal" and 1 or 0)
			if problem then
				return nil, problem, field
			end
		end
		seen[row.id] = true
		table.insert(
			out,
			{
				id = row.id,
				name = row.name or row.id,
				reward = row.reward,
				progress = math.min(1, row.completed / row.goal),
			}
		)
	end
	table.sort(out, function(x, y)
		if x.reward ~= y.reward then
			return x.reward > y.reward
		end
		return x.id < y.id
	end)
	return out
end
return table.freeze(Policy)
