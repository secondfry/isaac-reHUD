-- Mod save file: { config = {...}, items = { ids }, floor = { names }, owner = { character keys }, temporary = { booleans, 0 for unknown }, roster = { { key, number, group, swapped, left, innate = { { type, ids } }, type, partner, esauJr, summoned, twin } } };
-- earlier versions wrote neither owner nor roster, older saves have no innate, saves before 2.8 no temporary, type, partner, esauJr or summoned, and saves before twin letters no twin.
local json = require("json")
local layout = include("scripts.layout")

local Save = {}

-- Match the MCM entries; other values break layout maths or menu labels.
local LIMITS = {
	columns = { 1, 8 }, position = { 1, layout.CUSTOM }, flow = { 1, #layout.FLOWS },
	itemsX = { 0, layout.ANCHOR_MAX.X }, itemsY = { 0, layout.ANCHOR_MAX.Y },
}
for key, axis in pairs(layout.TIMER_AXIS) do
	local most = layout.TIMER_RANGE[axis] * layout.STEP
	LIMITS[key] = { -most, most, layout.STEP }
end

-- The save file is untrusted: unknown keys, wrong types and out-of-range numbers keep the default.
local function mergeConfig(config, saved)
	if type(saved) ~= "table" then return end
	for key, value in pairs(saved) do
		local valid = type(value) == type(config[key])
		local limit = LIMITS[key]
		if valid and limit then
			valid = math.type(value) == "integer" and value >= limit[1] and value <= limit[2] and value % (limit[3] or 1) == 0
		end
		if valid then config[key] = value end
	end
	-- A preset always grows its own way; only Custom keeps a saved flow.
	if config.position ~= layout.CUSTOM then config.flow = layout.PRESET_FLOW[config.position] end
end

function Save.write(mod, config, ids, floors, owners, rows, temporaries)
	mod:SaveData(json.encode({ config = config, items = ids, floor = floors, owner = owners, roster = rows, temporary = temporaries }))
end

-- Merges saved settings into `config` and returns the saved item ids, floor names, owners, roster rows and temporary flags (nil if there is no usable save).
function Save.read(mod, config)
	if not mod:HasData() then return end

	local ok, data = pcall(json.decode, mod:LoadData())
	if not ok or type(data) ~= "table" then return end

	mergeConfig(config, data.config)
	return data.items, data.floor, data.owner, data.roster, data.temporary
end

return Save
