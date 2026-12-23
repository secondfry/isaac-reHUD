-- Item list and timer layout shared by the menu, the save check and the renderer, so their numbers cannot drift.
local Layout = {}

Layout.STEP = 10 -- pixels per press on the X/Y rows
Layout.TIMER_RANGE = { timerX = 50, timerY = 30 } -- timer offset steps: spans a 480x270 screen from either edge in at most 50 presses
Layout.ANCHOR_MAX = { X = 1920, Y = 1080 } -- item list anchor, absolute pixels: a whole 1080p window even at scale 1
Layout.FLOWS = { { name = "top to bottom", direction = Vector(0, 1) }, { name = "bottom to top", direction = Vector(0, -1) }, { name = "left to right", direction = Vector(1, 0) }, { name = "right to left", direction = Vector(-1, 0) } } -- the direction each new line of the item list goes
Layout.PRESET_FLOW = { 1, 3 } -- by preset: top right grows down, bottom left grows right
Layout.CUSTOM = 3 -- position: anchor at itemsX/itemsY with a hand-picked flow

Layout.MAP_PADDING = 80
Layout.TRINKET_PADDING = 70
Layout.MAP_GAP = 4 -- pixels between MinimapAPI's map and the item list

function Layout.screen() return Vector(Isaac.GetScreenWidth(), Isaac.GetScreenHeight()) end
function Layout.hudPad() return Vector(20, 12) * Options.HUDOffset end -- how far the vanilla HUD moves inward, (20, 12) at HUD offset 1.0

-- Where the item list starts: live from the screen and HUD offset for a preset, the saved pixels for Custom.
function Layout.anchor(config, screen, hudPad)
	if config.position == Layout.CUSTOM then return Vector(config.itemsX, config.itemsY) end
	if config.position == 1 then
		local x, y = screen.X - hudPad.X, Layout.MAP_PADDING + hudPad.Y
		local mapBottom = config.minimapOffset and Layout.minimapBottomOver(config, x, y)
		return Vector(x, mapBottom and mapBottom + Layout.MAP_GAP + Layout.extentAbove(config) or y)
	end
	return Vector(Layout.TRINKET_PADDING + hudPad.X, screen.Y - hudPad.Y)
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

Layout.FLAG_HEIGHT = 8 -- shortcut: level flag icons assumed as tall as a room cell (main.lua:202 roomPixelSize.Y); measure the sprite if the list overlaps them

-- Bottom of MinimapAPI's map when it overlaps the item list's box at the anchor (x, y), else nil: the list moves only out of the map's way.
-- shortcut: the box is the first line (columns x size wide, from the floor name or sprite top down); widen it if later lines reach the map.
function Layout.minimapBottomOver(config, x, y)
	local left, right, bottom = Layout.drawnMinimapBox()
	if not bottom then return nil end
	local listLeft = x - config.columns * Layout.cellSize(config)
	if bottom <= y - Layout.extentAbove(config) or left >= x or right <= listLeft then return nil end
	return bottom
end

-- Left, right and bottom edges of the map MinimapAPI draws now, the way its own render picks a mode (minimapapi/main.lua 2426-2489); nil when it draws none or is absent.
function Layout.drawnMinimapBox()
	local api = MinimapAPI
	if not (api and api.GetConfig and api.GetScreenTopRight and api.GetLevel and api.GetRoomShapeGridSize) then return nil end
	if Layout.minimapSkipped(api) then return nil end
	local level = api:GetLevel()
	if not level then return nil end -- no map this frame (main.lua:2426)
	local mode = api:GetConfig("DisplayMode")
	local large = api.IsLarge and api:IsLarge() -- held map key or DisplayMode 3 (main.lua:504-505); followed either way (user decision)
	if not large and mode == 4 then return nil end -- hidden
	local screenTopRight, positionY = api:GetScreenTopRight(), api:GetConfig("PositionY")
	local top = screenTopRight.Y
	local left, right, bottom, flagsY
	if not large and mode == 2 and (api.GlobalScaleX or 1) >= 1 then -- bounded: a fixed frame, bars at main.lua:2066-2077
		right = screenTopRight.X - api:GetConfig("PositionX")
		left = right - api:GetConfig("MapFrameWidth")
		bottom = top + positionY + 2 + api:GetConfig("MapFrameHeight") -- frame, 2 px bar, 2 px shadow
		flagsY = top + api:GetConfig("MapFrameHeight") + positionY + 8 -- main.lua:2452-2453
	else
		if not api:GetConfig("OverrideLost") and Game():GetLevel():GetCurses() & LevelCurse.CURSE_OF_THE_LOST > 0 then return nil end -- unbounded draws only a question mark (main.lua:1909-1911)
		local roomSize = large and Vector(17, 15) or Vector(8, 7) -- its largeRoomSize / roomSize (main.lua:201, 207)
		local reach = large and 9 or 5 -- pivot, border and outline below the last cell (measured in game 2026-12-21)
		-- shortcut: counts every room with display flags, as MinimapAPI's own map extent does (main.lua:1538), so with its shadows or icons off the list may sit lower than needed, never overlapping (user-accepted); mirror its per-pass rules if that bites.
		for _, room in ipairs(level) do
			if room.RenderOffset and room:GetDisplayFlags() > 0 then
				local grid = api:GetRoomShapeGridSize(room.Shape)
				local x, farX = room.RenderOffset.X, room.RenderOffset.X + (api.GlobalScaleX or 1) * grid.X * roomSize.X -- mirrored rooms extend left (sprite X scale, main.lua:1961, 2473)
				left = math.min(left or math.huge, x, farX)
				right = math.max(right or -math.huge, x, farX)
				bottom = math.max(bottom or 0, room.RenderOffset.Y + grid.Y * roomSize.Y + reach)
				flagsY = math.max(flagsY or 0, room.RenderOffset.Y + positionY + grid.X * roomSize.Y + roomSize.Y / 2 + 2) -- its flags row takes the room's width for its height (main.lua:2475-2477, 2485-2486)
			end
		end
	end
	if bottom and api:GetConfig("DisplayLevelFlags") == 2 and Layout.anyLevelFlag(api) then bottom = math.max(bottom, flagsY + Layout.FLAG_HEIGHT) end
	return left, right, bottom
end

-- Whether MinimapAPI's render callback returns before drawing anything this frame (main.lua:2262-2354).
-- shortcut: its "animation files failed to load" return reads a local we cannot see; that frame keeps the list moved.
function Layout.minimapSkipped(api)
	if api:GetConfig("Disable") or api.Disable then return true end
	local room = Game():GetRoom()
	local boss, clear = room:GetType() == RoomType.ROOM_BOSS, room:IsClear()
	if boss and not clear and room:GetFrameCount() == 0 then return true end -- boss intro
	if boss and room:GetBossID() == 55 then return true end -- Mega Satan
	if api.isRepentance and room:GetType() == RoomType.ROOM_DUNGEON and Game():GetLevel():GetAbsoluteStage() == LevelStage.STAGE8 then return true end -- Beast
	local hideInCombat = api:GetConfig("HideInCombat")
	if not clear and (hideInCombat == 3 or hideInCombat == 2 and boss) then return true end
	if api.UsingPostHUDRender and StageAPI.TransitionAnimationData.State == 2 then return true end -- StageAPI transition
	-- An open settings menu hides the HUD; the list stays where it is in play, so Items X / Items Y and Custom keep that spot.
	if not (api:IsHUDVisible() or api.ForceMapRender or ModConfigMenu and ModConfigMenu.IsVisible) then return true end
	return api:GetConfig("HideInInvalidRoom") and api.GetCurrentRoom and not api:GetCurrentRoom() -- off the map (main.lua:2352-2354)
end

-- Whether MinimapAPI draws any level flag now (main.lua:1852-1853).
function Layout.anyLevelFlag(api)
	for _, flag in ipairs(api.MapFlags or {}) do
		if flag.condition() then return true end
	end
	return false
end

return Layout
