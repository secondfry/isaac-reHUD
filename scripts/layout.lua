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

-- Bottom edge of the map MinimapAPI draws now, the way its own render picks a mode (minimapapi/main.lua 2428-2478); nil when it draws none or is absent.
function Layout.minimapBottom()
	local api = MinimapAPI
	if not (api and api.GetConfig and api.IsLarge and api.GetScreenTopRight and api.GetLevel and api.GetRoomShapeGridSize) then return nil end
	local large, mode = api:IsLarge(), api:GetConfig("DisplayMode")
	if not large and mode == 4 then return nil end -- hidden
	if not large and mode == 2 and (api.GlobalScaleX or 1) >= 1 then -- bounded: a fixed frame
		return api:GetScreenTopRight().Y + api:GetConfig("PositionY") + api:GetConfig("MapFrameHeight")
	end
	local roomHeight = large and 15 or 7 -- its largeRoomSize.Y / roomSize.Y (main.lua:201, 207)
	local bottom
	for _, room in ipairs(api:GetLevel()) do
		if room.RenderOffset and room:IsVisible() then
			bottom = math.max(bottom or 0, room.RenderOffset.Y + api:GetRoomShapeGridSize(room.Shape).Y * roomHeight)
		end
	end
	return bottom
end

return Layout
