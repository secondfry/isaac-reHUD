-- Current settings, initialised to the defaults. Persistence merges saved values over this table in place.
return {
	disable = false,
	spriteScale = 0.5,
	textScale = 0.5,
	columns = 4,
	position = 1, -- preset: 1 top right (under the minimap), 2 bottom left; 3 Custom, anchored at itemsX/itemsY
	flow = 1, -- index into layout.FLOWS
	transparency = 0.5,
	showPassive = true,
	showFamiliar = true,
	showTemporary = true, -- copies granted by modifiers (wisps, Zodiac, 3 Dollar Bill), each its own icon; a character's innate copies excepted
	showActive = false,
	showTimer = true,
	showItems = true,
	showFloor = true,
	minimapOffset = true, -- Top right: move below MinimapAPI's map when it overlaps the list
	showLeft = false, -- also list the items of players who left the run
	timerX = 0, timerY = 0, -- pixel offsets from the timer's preset position
	itemsX = 0, itemsY = 0, -- Custom only: where the item list starts, in screen pixels (floor names move with it)
}
