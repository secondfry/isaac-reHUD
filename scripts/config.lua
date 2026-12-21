-- Current settings, initialised to the defaults. Persistence merges saved values over this table in place.
return {
	disable = false,
	spriteScale = 0.5,
	textScale = 0.5,
	columns = 4,
	position = 1, -- preset: 1 under the minimap, 2 along the bottom; the flow decides where the list is drawn
	flow = 1, -- index into layout.FLOWS
	transparency = 0.5,
	showPassive = true,
	showFamiliar = true,
	showTemporary = true, -- copies granted by modifiers (wisps, Zodiac, 3 Dollar Bill), each its own icon; a character's innate copies excepted
	showActive = false,
	showTimer = true,
	showItems = true,
	showFloor = true,
	showLeft = false, -- also list the items of players who left the run
	timerX = 0, timerY = 0, -- pixel offsets from the timer's preset position
	itemsX = 0, itemsY = 0, -- pixel offsets from the item list's preset position (floor names move with it)
}
