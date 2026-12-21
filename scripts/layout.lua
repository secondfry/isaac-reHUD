-- Item list and timer layout values shared by the menu, the save check and the renderer, so their limits cannot drift.
-- Offset rows move by STEP pixels within ±RANGE steps; the range spans a whole 480x270 screen from either edge in at most 50 presses.
return {
	STEP = 10,
	RANGE = { X = 50, Y = 30 },
	AXIS = { timerX = "X", timerY = "Y", itemsX = "X", itemsY = "Y" },
	FLOWS = { "top to bottom", "bottom to top", "left to right", "right to left" }, -- the direction each new line of the item list goes
	PRESET_FLOW = { 1, 3 }, -- by position preset: under the minimap grows down, along the bottom grows right
}
