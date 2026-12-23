-- Item list and timer layout shared by the menu, the save check and the renderer, so their numbers cannot drift.
local Layout = {}

local minimap = include("scripts.minimap")

Layout.STEP = 10 -- pixels per press on the X/Y rows
Layout.TIMER_RANGE = { timerX = 50, timerY = 30 } -- timer offset steps: spans a 480x270 screen from either edge in at most 50 presses
Layout.ANCHOR_MAX = { X = 1920, Y = 1080 } -- item list anchor, absolute pixels: a whole 1080p window even at scale 1
Layout.FLOWS = { { name = "top to bottom", direction = Vector(0, 1) }, { name = "bottom to top", direction = Vector(0, -1) }, { name = "left to right", direction = Vector(1, 0) }, { name = "right to left", direction = Vector(-1, 0) } } -- the direction each new line of the item list goes
Layout.PRESET_FLOW = { 1, 3 } -- by preset: top right grows down, bottom left grows right
Layout.CUSTOM = 3 -- position: anchor at itemsX/itemsY with a hand-picked flow

Layout.MAP_PADDING = 80
Layout.TRINKET_PADDING = 70
Layout.MAP_GAP = 4 -- pixels between Minimap API's map and the item list

function Layout.screen() return Vector(Isaac.GetScreenWidth(), Isaac.GetScreenHeight()) end
function Layout.hudPad() return Vector(20, 12) * Options.HUDOffset end -- how far the vanilla HUD moves inward, (20, 12) at HUD offset 1.0

-- Bottom of Minimap API's map when it overlaps the item list's box at the anchor (x, y), else nil: the list moves only out of the map's way.
-- shortcut: the map is one box, so rooms beside the list still move it, and level flags on the map's left are not counted; test per room, or add the flags, if reported.
local function minimapBottomOver(config, x, y)
	local left, right, bottom = minimap.drawnBox()
	if not bottom then return nil end
	local listLeft = x - config.columns * Layout.cellSize(config)
	if bottom <= y - Layout.extentAbove(config) or left >= x or right <= listLeft then return nil end
	return bottom
end

-- Where the item list starts: live from the screen, the HUD offset and, for Top right, Minimap API's map for a preset, the saved pixels for Custom.
function Layout.anchor(config, screen, hudPad)
	if config.position == Layout.CUSTOM then return Vector(config.itemsX, config.itemsY) end
	if config.position ~= 1 then return Vector(Layout.TRINKET_PADDING + hudPad.X, screen.Y - hudPad.Y) end
	local x, y = screen.X - hudPad.X, Layout.MAP_PADDING + hudPad.Y
	local mapBottom = config.minimapOffset and minimapBottomOver(config, x, y)
	if not mapBottom then return Vector(x, y) end
	return Vector(x, mapBottom + Layout.MAP_GAP + Layout.extentAbove(config))
end

function Layout.cellSize(config) return 32 * config.spriteScale end -- one item cell, the 32x32 sprite frame at sprite scale

Layout.ITEM_TOP_LEFT = Vector(-16, -24) -- item sprite's top-left corner from its render position, at sprite scale 1

-- Floor name sits just before its first line in the flow; the following items shift by `step` to make room.
function Layout.floorNameLayout(config, size, slot)
	local direction = Layout.FLOWS[config.flow].direction
	if direction.X == 0 then
		-- Growing up, the label goes under its first line, between it and the line before.
		local y = direction.Y > 0 and -size / 2 - 2 or 2 - size / 4
		return Vector(-size / 2, y), direction * (size / 2)
	end
	-- Lines side by side: the label goes above its first column, at the edge facing the previous column (the caller right-aligns it growing left).
	local step = slot == 0 and Vector(0, 0) or direction * (size / 2)
	return Vector(step.X + direction.X * (2 - size / 2), -size), step
end

-- How far the item list reaches above its anchor: the first sprite's top or its floor name, whichever is higher.
function Layout.extentAbove(config)
	local size = Layout.cellSize(config)
	local sprite = -Layout.ITEM_TOP_LEFT.Y * config.spriteScale
	if not config.showFloor then return sprite end
	local label, step = Layout.floorNameLayout(config, size, 0)
	return math.max(sprite - step.Y, -label.Y) -- the label pushes the first sprite along the flow by step
end

return Layout
