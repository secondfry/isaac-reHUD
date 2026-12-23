# Isaac mods workspace

The names used for the ReHUD fork, its test harness and the other mods here: in code, tests, docs and when talking to the user.

## Characters

**Character**:
One playable person in a run, as the player sees it: the one the run starts with, each character of a duo, the one an Esau Jr. copy creates on its first use, and Strawman's Keeper.
_Avoid_: player, row, key, form, seed

**<Character> Jr.**:
The character that appears when a character uses an Esau Jr. copy for the first time, named after the character's type: Isaac Jr., Tainted Lazarus Jr., Dead Tainted Lazarus Jr. Several Isaac Jr.s in one run are told apart by character number.
_Avoid_: new form, Esau Jr. form, Esau Jr. character, new Isaac

**Character number**:
The number ReHUD shows on a character's items; a character keeps it for the whole run. The two characters of a duo share one number and add their twin letter: Jacob 1a, Esau 1b.
_Avoid_: row, key, owner

**Base character change**:
A permanent change of a character's type, such as Clicker; the character and its character number stay. A character added for a while, or switched in by using an item, is not one.
_Avoid_: transform, type swap

**Duo**:
Two characters that start together and always stay together: Jacob and Esau, Tainted Lazarus and Dead Tainted Lazarus. Each has its own body and items. The Forgotten and The Soul are one character (one body, one inventory); so are Tainted Forgotten and Tainted Soul, who holds no items.
_Avoid_: pair, partner

**Temporary character**:
A character an item adds for a while: the Esau from Soul of Jacob and Esau, the Forgotten from Soul of the Forgotten. It takes the lowest free character number and its items go when it leaves.
_Avoid_: helper, summon, guest

**Twin**:
The other character of a duo; its twin letter (a, b) follows the duo's character number.
_Avoid_: counterpart, partner, other form

**Stored character**:
A character the game has taken out of play but keeps, to bring back later: Tainted Lazarus while Dead Tainted Lazarus plays, or Isaac while the Isaac Jr. from his Esau Jr. plays.
_Avoid_: swapped, swapped-out, benched, form

**Merge**:
One character's items going to another for good, the first character gone: Clicker on Jacob and Esau leaves one character holding Esau's items too.
_Avoid_: absorb, fold

**Run**:
The game's own run, from a `restart` or a new game to its end.
_Avoid_: session (that is the harness's)

## HUD layout

**Item list**:
ReHUD's list of collected item icons, newest first, grouped by floor; each floor's group starts with its floor name.
_Avoid_: items HUD, grid

**Anchor point**:
Where the item list starts, in screen pixels from the top-left; the menu shows it as Items X / Items Y.
_Avoid_: start point, origin, position

**Flow**:
The direction the item list grows from its anchor point: top to bottom, bottom to top, left to right, right to left. It never moves the anchor point.
_Avoid_: direction, orientation

**Line**:
One row (vertical flows) or column (horizontal flows) of the item list, as many icons as Rows/Columns says; each new line goes one icon further along the flow.
_Avoid_: row (unless the flow is vertical), slot

**Preset**:
A named placement worked out live from the screen size, the HUD Offset option and, for Top right, Minimap API's map when it overlaps the item list: Top right (under the minimap, top to bottom) and Bottom left (along the bottom, left to right) for the item list, top for the timer. Changing X, Y or Flow by hand turns it to Custom, which keeps fixed pixels.
_Avoid_: position, layout, default/bottom (the names before 2.10)

**Timer offset**:
How far the timer is moved from its top-centre preset spot (Timer X offset, Timer Y offset). Unlike the item list, the timer has no anchor point of its own.
_Avoid_: timer position, timer X
