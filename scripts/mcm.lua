-- Settings page for Mod Config Menu Impure or Pure. ReHUD keeps owning its config and save; MCM only edits the table.
local Mcm = {}

local MOD_NAME = "ReHUD"
local STEPS = { 0.25, 0.3, 0.4, 0.5, 0.6, 0.75, 0.8, 0.9, 1 } -- size, text size and transparency
local ITEM_PRESETS = { "Top right", "Bottom left", "Custom" } -- by config.position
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
-- `inactive` optionally returns why the option has no effect now: the row then reads "Off (why)" and ignores presses, keeping the saved value.
local function addBoolean(config, key, label, invert, info, inactive)
	menu.AddSetting(MOD_NAME, tab, {
		Type = menu.OptionType.BOOLEAN,
		Info = info,
		CurrentSetting = function() return config[key] end,
		Display = function()
			local why = inactive and inactive()
			if why then return label .. "Off (" .. why .. ")" end
			local on = config[key]
			if invert then on = not on end
			return label .. (on and "True" or "False")
		end,
		OnChange = function(value)
			if inactive and inactive() then return end
			config[key] = value
		end,
	})
end

local function addNumber(setting)
	setting.Type = menu.OptionType.NUMBER
	setting.Minimum = setting.Minimum or 1
	menu.AddSetting(MOD_NAME, tab, setting)
end

local function timerPreset(config) return (config.timerX ~= 0 or config.timerY ~= 0) and 2 or 1 end

local function addOffset(config, key, label)
	local range = layout.TIMER_RANGE[key]
	addNumber({
		Minimum = -range,
		NoLoopFromMaxMin = true,
		CurrentSetting = function() return config[key] // layout.STEP end,
		Maximum = range,
		Display = function() return label .. config[key] end,
		OnChange = function(steps) config[key] = steps * layout.STEP end,
	})
end

-- Turns the item list to Custom, keeping it where it is: the live preset anchor becomes the saved pixels.
local function customize(config)
	if config.position == layout.CUSTOM then return end
	local anchor = layout.anchor(config, layout.screen(), layout.hudPad())
	config.itemsX, config.itemsY = math.floor(anchor.X), math.floor(anchor.Y)
	config.position = layout.CUSTOM
end

-- Shows the item list's anchor (live for a preset); changing it moves to Custom.
local function addAnchor(config, axis, label)
	local function value() return math.floor(layout.anchor(config, layout.screen(), layout.hudPad())[axis]) end
	addNumber({
		Minimum = 0,
		NoLoopFromMaxMin = true,
		CurrentSetting = function() return value() // layout.STEP end,
		Maximum = layout.ANCHOR_MAX[axis] // layout.STEP,
		Display = function() return label .. value() end,
		OnChange = function(steps)
			customize(config)
			config["items" .. axis] = steps * layout.STEP
		end,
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
	addNumber({
		CurrentSetting = function() return timerPreset(config) end,
		Maximum = #TIMER_POSITIONS,
		Display = function() return "Timer preset: " .. TIMER_POSITIONS[timerPreset(config)] end,
		OnChange = function(index)
			if index == 1 then config.timerX, config.timerY = 0, 0 end
		end,
	})
	addOffset(config, "timerX", "Timer X offset: ")
	addOffset(config, "timerY", "Timer Y offset: ")

	tab = "Items"
	addBoolean(config, "showItems", "Show items: ")
	addNumber({
		CurrentSetting = function() return config.position end,
		Maximum = #ITEM_PRESETS,
		Display = function() return "Items preset: " .. ITEM_PRESETS[config.position] end,
		OnChange = function(position)
			if position == layout.CUSTOM then return customize(config) end
			config.position = position
			config.flow = layout.PRESET_FLOW[position]
			config.columns = position == 1 and 4 or 1
		end,
	})
	addNumber({
		CurrentSetting = function() return config.flow end,
		Maximum = #layout.FLOWS,
		Display = function() return "Flow: " .. layout.FLOWS[config.flow].name end,
		OnChange = function(flow) customize(config); config.flow = flow end,
	})
	addAnchor(config, "X", "Items X: ")
	addAnchor(config, "Y", "Items Y: ")
	addBoolean(config, "minimapOffset", "Offset position by Minimap API bounds: ", false,
		"Top right only: moves the item list below Minimap API's map when it would cover it.",
		function() return config.position == layout.CUSTOM and "Custom" or nil end)
	addNumber({
		CurrentSetting = function() return config.columns end,
		Maximum = 8,
		Display = function() return (layout.FLOWS[config.flow].direction.X == 0 and "Columns: " or "Rows: ") .. config.columns end,
		OnChange = function(columns) config.columns = columns end,
	})
	menu.AddSpace(MOD_NAME, tab)
	addStep(config, "spriteScale", "Size: ")
	addStep(config, "textScale", "Text Size: ")
	menu.AddSpace(MOD_NAME, tab)
	addBoolean(config, "showFloor", "Show floorname: ")
	addBoolean(config, "showPassive", "Show passive items: ")
	addBoolean(config, "showFamiliar", "Show familiar items: ")
	addBoolean(config, "showActive", "Show active items: ")
	addBoolean(config, "showTemporary", "Show temporary items: ", false,
		"Optional: also list items you only hold temporarily, e.g. from Lemegeton wisps, Zodiac or 3 Dollar Bill.")
	addBoolean(config, "showLeft", "Show items of players who left: ", false,
		"Optional: keep listing the items of co-op players who left the run.")
end

return Mcm
