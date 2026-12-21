-- Offset rows move by STEP pixels within ±RANGE steps; the range spans a whole 480x270 screen from either edge in at most 50 presses.
-- Shared by the menu and the save check so the two limits cannot drift.
return { STEP = 10, RANGE = { X = 50, Y = 30 }, AXIS = { timerX = "X", timerY = "Y", itemsX = "X", itemsY = "Y" } }
