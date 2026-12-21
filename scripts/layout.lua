-- Item list and timer layout shared by the menu, the save check and the renderer, so their numbers cannot drift.
local Layout = {}

Layout.STEP = 10 -- pixels per press on the X/Y rows
Layout.TIMER_RANGE = { X = 50, Y = 30 } -- timer offset steps: spans a 480x270 screen from either edge in at most 50 presses
Layout.TIMER_AXIS = { timerX = "X", timerY = "Y" }
Layout.ANCHOR_MAX = { X = 1920, Y = 1080 } -- item list anchor, absolute pixels: a whole 1080p window even at scale 1
Layout.FLOWS = { "top to bottom", "bottom to top", "left to right", "right to left" } -- the direction each new line of the item list goes
Layout.PRESET_FLOW = { 1, 3 } -- by preset: top right grows down, bottom left grows right
Layout.CUSTOM = 3 -- position: anchor at itemsX/itemsY with a hand-picked flow

Layout.MAP_PADDING = 80
Layout.TRINKET_PADDING = 70

function Layout.screen() return Vector(Isaac.GetScreenWidth(), Isaac.GetScreenHeight()) end
function Layout.hudPad() return Vector(20, 12) * Options.HUDOffset end -- how far the vanilla HUD moves inward, (20, 12) at HUD offset 1.0

-- Where the item list starts: live from the screen and HUD offset for a preset, the saved pixels for Custom.
function Layout.anchor(config, screen, hudPad)
	if config.position == Layout.CUSTOM then return Vector(config.itemsX, config.itemsY) end
	if config.position == 1 then return Vector(screen.X - hudPad.X, Layout.MAP_PADDING + hudPad.Y) end
	return Vector(Layout.TRINKET_PADDING + hudPad.X, screen.Y - hudPad.Y)
end

return Layout
