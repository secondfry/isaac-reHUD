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
		local mapBottom = config.minimapOffset and Layout.minimapBottom()
		return Vector(screen.X - hudPad.X, mapBottom and mapBottom + Layout.MAP_GAP or Layout.MAP_PADDING + hudPad.Y)
	end
	return Vector(Layout.TRINKET_PADDING + hudPad.X, screen.Y - hudPad.Y)
end

Layout.HELD_MAP_FADE = 0.5 -- item list alpha factor while MinimapAPI's large map is held open

-- Whether MinimapAPI shows its large map only because the map key is held (main.lua:504-505).
function Layout.minimapHeld()
	local api = MinimapAPI
	return api and api.IsLarge and api.GetConfig and api:IsLarge() and api:GetConfig("DisplayMode") ~= 3 or false
end

Layout.FLAG_HEIGHT = 8 -- shortcut: level flag icons assumed as tall as a room cell (main.lua:202 roomPixelSize.Y); measure the sprite if the list overlaps them

-- Bottom edge of the map MinimapAPI draws now, the way its own render picks a mode (minimapapi/main.lua 2426-2489); nil when it draws none or is absent.
function Layout.minimapBottom()
	local api = MinimapAPI
	if not (api and api.GetConfig and api.GetScreenTopRight and api.GetLevel and api.GetRoomShapeGridSize) then return nil end
	local level = api:GetLevel()
	if not level then return nil end -- no map this frame (main.lua:2426)
	local mode = api:GetConfig("DisplayMode")
	local large = mode == 3 -- always large; the large map shown while the map key is held is not followed (user decision)
	if mode == 4 then return nil end -- hidden
	local top, positionY = api:GetScreenTopRight().Y, api:GetConfig("PositionY")
	local bottom, flagsY
	if mode == 2 and (api.GlobalScaleX or 1) >= 1 then -- bounded: a fixed frame, bottom bar at main.lua:2068, 2077
		bottom = top + positionY - 2 + api:GetConfig("MapFrameHeight")
		flagsY = top + api:GetConfig("MapFrameHeight") + positionY + 8 -- main.lua:2452-2453
	else
		if not api:GetConfig("OverrideLost") and Game():GetLevel():GetCurses() & LevelCurse.CURSE_OF_THE_LOST > 0 then return nil end -- unbounded draws only a question mark (main.lua:1909-1911)
		local roomHeight = large and 15 or 7 -- its largeRoomSize.Y / roomSize.Y (main.lua:201, 207)
		local flagsMaxY = 0
		for _, room in ipairs(level) do
			if room.RenderOffset and room:IsVisible() then
				local grid = api:GetRoomShapeGridSize(room.Shape)
				bottom = math.max(bottom or 0, room.RenderOffset.Y + grid.Y * roomHeight)
				flagsMaxY = math.max(flagsMaxY, room.RenderOffset.Y + positionY + grid.X * roomHeight) -- its own formula, grid X included (main.lua:2475-2477)
			end
		end
		flagsY = flagsMaxY + roomHeight / 2 + 2 -- main.lua:2485-2486
	end
	if bottom and api:GetConfig("DisplayLevelFlags") == 2 and Layout.anyLevelFlag(api) then return math.max(bottom, flagsY + Layout.FLAG_HEIGHT) end
	return bottom
end

-- Whether MinimapAPI draws any level flag now (main.lua:1852-1853).
function Layout.anyLevelFlag(api)
	for _, flag in ipairs(api.MapFlags or {}) do
		if flag.condition() then return true end
	end
	return false
end

return Layout
