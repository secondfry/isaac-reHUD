local Render = {}

local game = Game()
local itemConfig = Isaac.GetItemConfig()
local sprites = {} -- by collectible id, built on first draw
local clock -- temporary-item badge, built on first draw

local fontTimer = Font()
fontTimer:Load("font/pftempestasevencondensed.fnt")
local fontFloorName = Font()
fontFloorName:Load("font/terminus8.fnt")
local fontFloorNameIntl = Font() -- terminus8 lacks Cyrillic and CJK; lanapixel covers every game language at a similar size
fontFloorNameIntl:Load("font/cjk/lanapixel.fnt")

local MAP_PADDING = 80
local CARD_PADDING_LEFT = 120
local CARD_PADDING_TOP = 30
local TRINKET_PADDING = 70
local HUD_OFFSET_MAX = Vector(20, 12) -- how far the vanilla HUD moves inward at HUD offset 1.0
-- ShopIdle draws the 32x32 item frame with pivot (16, 32) at (0, 8), so it spans (-16, -24) to (16, 8) around the render position.
local ITEM_BOTTOM_RIGHT = Vector(16, 8)
local ITEM_TOP_LEFT = Vector(-16, -24)

-- Which config flag shows each item type; types not listed are never shown.
local TYPE_FILTER = {
	[ItemType.ITEM_PASSIVE] = "showPassive",
	[ItemType.ITEM_FAMILIAR] = "showFamiliar",
	[ItemType.ITEM_ACTIVE] = "showActive",
}

local function drawTimer(config, screen, hudPad)
	local paused = game:IsPaused() and "Paused!" or ""
	local t = game.TimeCounter -- 30 ticks per second
	local text = string.format("%s %02d:%02d:%02d.%02d", paused,
		t // 108000 % 24, t // 1800 % 60, t // 30 % 60, math.floor(t % 30 * 3.33333))
	local x = screen.X / 2 - fontTimer:GetStringWidth(paused .. " 00:00:00.00") / 2
	fontTimer:DrawStringScaled(text, x + config.timerX, 5 + hudPad.Y + config.timerY, 1, 1, KColor(1, 1, 1, config.transparency), 0, false)
end

-- By flow (layout.FLOWS): the direction each new line goes.
local FLOW_DIRECTION = { Vector(0, 1), Vector(0, -1), Vector(1, 0), Vector(-1, 0) }

-- Where lines may go along the flow axis: under the minimap to the cards (vertical) or from the trinkets to the pills (horizontal).
local function span(direction, screen, hudPad)
	if direction.X == 0 then return MAP_PADDING + hudPad.Y, screen.Y - hudPad.Y - CARD_PADDING_TOP end
	return TRINKET_PADDING + hudPad.X, screen.X - hudPad.X - CARD_PADDING_LEFT
end

-- The flow, not the position preset, places the list so every flow stays on screen: vertical flows hug the right edge, horizontal ones the bottom, and a reversed flow starts at the far end of the same span.
local function anchor(direction, screen, hudPad, size)
	local from, to = span(direction, screen, hudPad)
	local along = direction.X + direction.Y > 0 and from or to - size
	if direction.X == 0 then return Vector(screen.X - hudPad.X, along) end
	return Vector(along, screen.Y - hudPad.Y)
end

-- Slots fill "lines" of `columns` cells across the flow, ending at the anchor; each line goes one size further in the flow direction.
local function slotPosition(config, screen, hudPad, size, slot)
	local columns = config.columns
	local line, cell = math.floor(slot / columns), slot % columns
	local firstCell = size / 2 - size * columns + size * cell
	local direction = FLOW_DIRECTION[config.flow]
	local across = direction.X == 0 and Vector(firstCell, 0) or Vector(0, firstCell)
	return anchor(direction, screen, hudPad, size) + across + direction * (size * line) + Vector(config.itemsX, config.itemsY)
end

-- Floor name sits just before its first line in the flow; the following items shift by `step` to make room.
local function floorNameLayout(config, size, slot)
	local direction = FLOW_DIRECTION[config.flow]
	if direction.X == 0 then
		-- Growing up, the label goes under its first line, between it and the line before.
		local y = direction.Y > 0 and -size / 2 - 2 or 2 - size / 4
		return Vector(-size / 2, y), direction * (size / 2)
	end
	-- Lines side by side: the label goes above its first column, at the edge facing the previous column (the caller right-aligns it growing left).
	local step = slot == 0 and Vector(0, 0) or direction * (size / 2)
	return Vector(step.X + direction.X * (2 - size / 2), -size), step
end

-- The span's length; an offset toward the flow's far end takes room, one away from it gives none (those items would start off screen).
local function maxDisplay(config, screen, hudPad, size)
	local direction = FLOW_DIRECTION[config.flow]
	local from, to = span(direction, screen, hudPad)
	local room = to - from - math.max(0, config.itemsX * direction.X + config.itemsY * direction.Y)
	return math.max(0, math.floor(room / size * config.columns))
end

local function spriteFor(id)
	if sprites[id] then return sprites[id] end
	local sprite = Sprite()
	sprite:Load("gfx/005.100_collectible.anm2", false)
	sprite:Play("ShopIdle")
	sprite:ReplaceSpritesheet(1, itemConfig:GetCollectible(id).GfxFileName)
	sprite:LoadGraphics()
	sprite:Update()
	sprites[id] = sprite
	return sprite
end

local function clockSprite()
	if clock then return clock end
	clock = Sprite()
	clock:Load("gfx/rehud/clock.anm2", true)
	clock:SetFrame("Idle", 0)
	return clock
end

-- Marks a temporary item: clock on top of the item, anchored at its bottom-right corner.
local function drawClock(pos, color, scale)
	local sprite = clockSprite()
	sprite.Color = color
	sprite.Scale = scale
	sprite:Render(pos + ITEM_BOTTOM_RIGHT * scale.X)
end

-- Whether the type, temporary and left-the-run filters let the entry through.
local function shown(config, entry)
	return config[TYPE_FILTER[entry.type]] and (config.showTemporary or not entry.temporary) and (config.showLeft or not entry.left)
end

-- Newest item first, badged with the character number and twin letter (1a) once a second character is known (a solo run looks as before).
local function drawItems(config, entries, characterCount, screen, hudPad)
	local size = 32 * config.spriteScale
	local limit = maxDisplay(config, screen, hudPad, size)
	local color = Color(1, 1, 1, config.transparency)
	local textColor = KColor(1, 1, 1, config.transparency)
	local scale = Vector(config.spriteScale, config.spriteScale)
	local columns = config.columns
	local slot, lastFloor, padding = 0, "", Vector(0, 0)
	local badges = characterCount > 1

	for i = #entries, 1, -1 do
		local entry = entries[i]
		if not shown(config, entry) then goto continue end

		if config.showFloor and entry.floor ~= lastFloor then
			slot = math.ceil(slot / columns) * columns
			if slot >= limit then return end
			local offset, step = floorNameLayout(config, size, slot)
			local pos = slotPosition(config, screen, hudPad, size, slot) + padding + offset
			local font = entry.floor:find("[\128-\255]") and fontFloorNameIntl or fontFloorName
			if FLOW_DIRECTION[config.flow].X < 0 then pos = pos - Vector(font:GetStringWidthUTF8(entry.floor) * config.textScale, 0) end
			font:DrawStringScaledUTF8(entry.floor, pos.X, pos.Y, config.textScale, config.textScale, textColor, 0, false)
			lastFloor = entry.floor
			padding = padding + step
		end

		local sprite = spriteFor(entry.id)
		sprite.Color = color
		sprite.Scale = scale
		local pos = slotPosition(config, screen, hudPad, size, slot) + padding
		sprite:Render(pos)
		if entry.temporary then drawClock(pos, color, scale) end
		if badges then
			local corner = pos + ITEM_TOP_LEFT * scale.X
			fontFloorName:DrawStringScaled(tostring(entry.number + 1) .. (entry.letter or ""), corner.X, corner.Y, scale.X, scale.Y, textColor, 0, false)
		end
		slot = slot + 1
		if slot >= limit then return end
		::continue::
	end
end

-- `characterCount`: present players plus stored characters with items; `leftCount`: players who left with items (added only when shown).
function Render.draw(config, entries, characterCount, leftCount)
	if config.disable then return end
	local screen = Vector(Isaac.GetScreenWidth(), Isaac.GetScreenHeight())
	local hudPad = HUD_OFFSET_MAX * Options.HUDOffset
	if config.showTimer then drawTimer(config, screen, hudPad) end
	if config.showItems then drawItems(config, entries, characterCount + (config.showLeft and leftCount or 0), screen, hudPad) end
end

return Render
