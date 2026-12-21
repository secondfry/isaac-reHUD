-- Settings page for Mod Config Menu Impure or Pure. ReHUD keeps owning its config and save; MCM only edits the table.
local Mcm = {}

local MOD_NAME = "ReHUD"
local STEPS = { 0.25, 0.3, 0.4, 0.5, 0.6, 0.75, 0.8, 0.9, 1 } -- size, text size and transparency
local POSITIONS = { "default", "bottom", "Custom" } -- the item list's presets; the last entry shows while an offset or a non-preset flow is set
local TIMER_POSITIONS = { "top", "Custom" }
local layout = include("scripts.layout")

local registered = false
local menu -- Impure sets both MCM and ModConfigMenu; Pure only ModConfigMenu
local tab -- the category (tab) rows are added to, set by register before each group

local function indexOf(list, value)
	for i, v in ipairs(list) do
		if v == value then return i end
	end
	return 1
end

-- `invert` is for "disable", which the menu shows as "Show HUD". `info` is the optional help text.
local function addBoolean(config, key, label, invert, info)
	menu.AddSetting(MOD_NAME, tab, {
		Type = menu.OptionType.BOOLEAN,
		Info = info,
		CurrentSetting = function() return config[key] end,
		Display = function()
			local on = config[key]
			if invert then on = not on end
			return label .. (on and "True" or "False")
		end,
		OnChange = function(value) config[key] = value end,
	})
end

local function addNumber(setting)
	setting.Type = menu.OptionType.NUMBER
	setting.Minimum = setting.Minimum or 1
	menu.AddSetting(MOD_NAME, tab, setting)
end

local function moved(config, prefix) return config[prefix .. "X"] ~= 0 or config[prefix .. "Y"] ~= 0 end

-- Preset row: shows "Custom" (the last entry) while `isCustom`; picking a preset zeroes the element's offsets and calls `apply`; `current` and `apply` are optional for a single preset.
local function addPreset(config, label, presets, prefix, isCustom, current, apply)
	addNumber({
		CurrentSetting = function() return isCustom() and #presets or (current and current() or 1) end,
		Maximum = #presets,
		Display = function() return label .. presets[isCustom() and #presets or (current and current() or 1)] end,
		OnChange = function(index)
			if index == #presets then return end
			config[prefix .. "X"], config[prefix .. "Y"] = 0, 0
			if apply then apply(index) end
		end,
	})
end

local function addOffset(config, key, label)
	local range = layout.RANGE[layout.AXIS[key]]
	addNumber({
		Minimum = -range,
		CurrentSetting = function() return config[key] // layout.STEP end,
		Maximum = range,
		Display = function() return label .. config[key] end,
		OnChange = function(steps) config[key] = steps * layout.STEP end,
	})
end

local function addStep(config, key, label)
	addNumber({
		CurrentSetting = function() return indexOf(STEPS, config[key]) end,
		Maximum = #STEPS,
		Display = function() return label .. config[key] end,
		OnChange = function(index) config[key] = STEPS[index] end,
	})
end

-- Safe to call repeatedly: registers once, as soon as MCM is loaded (load order between mods is not guaranteed).
function Mcm.register(config)
	if registered then return end
	-- Impure sets MCM and ModConfigMenu, Pure only ModConfigMenu; skip an unrelated MCM global.
	menu = (MCM and MCM.AddSetting and MCM) or ModConfigMenu
	if not (menu and menu.AddSetting) then return end
	registered = true

	tab = "General"
	addBoolean(config, "disable", "Show HUD: ", true)
	addStep(config, "transparency", "Transparency: ")

	tab = "Timer"
	addBoolean(config, "showTimer", "Show game timer: ")
	addPreset(config, "Timer position: ", TIMER_POSITIONS, "timer", function() return moved(config, "timer") end)
	addOffset(config, "timerX", "Timer X: ")
	addOffset(config, "timerY", "Timer Y: ")

	tab = "Items"
	addStep(config, "spriteScale", "Size: ")
	addBoolean(config, "showItems", "Show items: ")
	addBoolean(config, "showFloor", "Show floorname: ")
	addStep(config, "textScale", "Text Size: ")
	addPreset(config, "Position: ", POSITIONS, "items",
		function() return moved(config, "items") or config.flow ~= layout.PRESET_FLOW[config.position] end,
		function() return config.position end,
		function(position)
			config.position = position
			config.flow = layout.PRESET_FLOW[position]
			config.columns = position == 1 and 4 or 1
		end)
	addNumber({
		CurrentSetting = function() return config.flow end,
		Maximum = #layout.FLOWS,
		Display = function() return "Flow: " .. layout.FLOWS[config.flow] end,
		OnChange = function(flow) config.flow = flow end,
	})
	addOffset(config, "itemsX", "Items X: ")
	addOffset(config, "itemsY", "Items Y: ")
	addNumber({
		CurrentSetting = function() return config.columns end,
		Maximum = 8,
		Display = function() return (config.flow <= 2 and "Columns: " or "Rows: ") .. config.columns end,
		OnChange = function(columns) config.columns = columns end,
	})
	menu.AddSpace(MOD_NAME, tab)
	addBoolean(config, "showPassive", "Show passive items: ")
	addBoolean(config, "showFamiliar", "Show familiar items: ")
	addBoolean(config, "showActive", "Show active items: ")
	addBoolean(config, "showTemporary", "Show temporary items: ", false,
		"Optional: also list items you only hold temporarily, e.g. from Lemegeton wisps, Zodiac or 3 Dollar Bill.")
	addBoolean(config, "showLeft", "Show items of players who left: ", false,
		"Optional: keep listing the items of co-op players who left the run.")
end

return Mcm
