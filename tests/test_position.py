# Timer and item list offsets: preset rows, and where the renderer draws with and without offsets.
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))  # -I leaves the script's folder off sys.path
from stubs import *
lua.execute(r'''
local V = {}
V.__index = V
V.__add = function(a, b) return Vector(a.X + b.X, a.Y + b.Y) end
V.__mul = function(a, k) return Vector(a.X * k, a.Y * k) end
V.__sub = function(a, b) return Vector(a.X - b.X, a.Y - b.Y) end
Vector = function(x, y) return setmetatable({ X = x, Y = y }, V) end
drawn = {}
Font = function() return { Load = function() end, GetStringWidth = function() return 40 end, GetStringWidthUTF8 = function() return 40 end,
  DrawStringScaled = function(_, s, x, y) drawn[#drawn + 1] = { "text", x, y } end,
  DrawStringScaledUTF8 = function(_, s, x, y) drawn[#drawn + 1] = { "floor", x, y } end } end
Sprite = function() return { Load = function() end, Play = function() end, ReplaceSpritesheet = function() end,
  LoadGraphics = function() end, Update = function() end, Render = function(_, p) drawn[#drawn + 1] = { "item", p.X, p.Y } end } end
KColor = function() return {} end; Color = KColor
Options = { HUDOffset = 0 }
Isaac.GetScreenWidth = function() return 480 end; Isaac.GetScreenHeight = function() return 270 end
local g = Game; Game = function() local t = g(); t.IsPaused = function() return false end; t.TimeCounter = 0; return t end
rows = {}
MCM = { OptionType = { BOOLEAN = 4, NUMBER = 3 }, AddSetting = function(_, tab, s) s.tab = tab; rows[#rows + 1] = s end, AddSpace = function(_, tab) rows[#rows + 1] = { tab = tab, Display = function() return "--" end } end }
''')
Render = lua.execute('return include("scripts.render")')
import subprocess  # the renderer before offsets existed, as the reference for "today's positions"
Before = lua.execute(subprocess.run(['git', '-C', str(repo), 'show', '5e74163:scripts/render.lua'], capture_output=True, text=True, check=True).stdout)
Mcm = lua.execute('return include("scripts.mcm")')
config = lua.execute('return include("scripts.config")')
Mcm.register(config)
row = lambda prefix: next(r for r in g.rows.values() if r.Display().startswith(prefix))
entries = lua.table_from([lua.table_from({'id': 1, 'type': 1, 'floor': 'B1', 'number': 0}), lua.table_from({'id': 2, 'type': 1, 'floor': 'B2', 'number': 0})])
def draw(R=None):
    g.drawn = lua.table_from([]); (R or Render).draw(config, entries, 1, 0)
    return [tuple(d.values()) for d in g.drawn.values()]

size = 32 * config.spriteScale
full = lua.table_from([lua.table_from({'id': 1, 'type': 1, 'floor': 'B1', 'number': 0}) for _ in range(40)])
def drawAll(es): g.drawn = lua.table_from([]); Render.draw(config, es, 1, 0); return [tuple(d.values()) for d in g.drawn.values()]
def anchorRows(): return row('Items X: ').Display(), row('Items Y: ').Display()

# Presets: drawn exactly as 5e74163, with X/Y showing the live anchor (HUD offset included).
live = {1: lambda pad: (480 - 20 * pad, 80 + 12 * pad), 2: lambda pad: (70 + 20 * pad, 270 - 12 * pad)}
for pos, name in ((1, 'Top right'), (2, 'Bottom left')):
    for pad in (0, 1):
        g.Options.HUDOffset = pad
        row('Items preset: ').OnChange(pos); base = draw()
        assert row('Items preset: ').Display() == 'Items preset: ' + name
        assert base == draw(Before) and len(base) == 5, base
        x, y = live[pos](pad); assert anchorRows() == ('Items X: %d' % x, 'Items Y: %d' % y), anchorRows()
        ok('preset %s, HUD offset %d: drawn as 5e74163, X/Y show the live anchor' % (name, pad))
    g.Options.HUDOffset = 0; base = draw()
    # Timer: offsets shift it; its preset row shows Custom and resets.
    row('Timer X offset: ').OnChange(1); row('Timer Y offset: ').OnChange(4)
    assert draw()[0] == ('text', base[0][1] + 10, base[0][2] + 40) and row('Timer preset: ').Display() == 'Timer preset: Custom'; ok('timer offsets shift it and show Custom')
    row('Timer preset: ').OnChange(1); assert (config.timerX, config.timerY) == (0, 0) and draw() == base; ok('timer preset zeroes its offsets')
    # Manual X: Custom, holding the absolute anchor one step over.
    x, y = live[pos](0)
    row('Items X: ').OnChange(x // 10 - 1)
    assert row('Items preset: ').Display() == 'Items preset: Custom' and (config.position, config.itemsX, config.itemsY) == (3, x // 10 * 10 - 10, y), (config.itemsX, config.itemsY)
    assert draw()[1:] == [(k, px + config.itemsX - x, py) for k, px, py in base[1:]]; ok('changing Items X: Custom at absolute pixels, list moved with it')
    row('Items Y: ').OnChange(y // 10 + 1); assert (config.itemsX, config.itemsY) == (x // 10 * 10 - 10, y // 10 * 10 + 10) and anchorRows() == ('Items X: %d' % config.itemsX, 'Items Y: %d' % config.itemsY); ok('changing Items Y: both absolute, shown as set')
    row('Items preset: ').OnChange(pos); assert config.position == pos and draw() == base; ok('a preset restores its live anchor and flow')
    row('Flow: ').OnChange(2); assert (config.position, config.flow, config.itemsX, config.itemsY) == (3, 2, x, y); ok('changing Flow: Custom, anchor kept where it was')
    row('Items preset: ').OnChange(pos); assert config.flow == [1, 3][pos - 1]

# Custom anchor mid-screen: it stays put in every flow, lines grow the flow's way and stop at that screen edge.
row('Items preset: ').OnChange(3); config.itemsX, config.itemsY = 240, 130; config.columns = 1; config.showFloor = False
step = {1: (0, size), 2: (0, -size), 3: (size, 0), 4: (-size, 0)}
first = {1: (240 - size / 2, 130), 2: (240 - size / 2, 130), 3: (240, 130 - size / 2), 4: (240, 130 - size / 2)}
edge = {1: lambda x, y: y + 0.25 * size <= 270, 2: lambda x, y: y - 0.75 * size >= 0, 3: lambda x, y: x + size / 2 <= 480, 4: lambda x, y: x - size / 2 >= 0}
for flow in (1, 2, 3, 4):
    row('Flow: ').OnChange(flow); ps = [(x, y) for k, x, y in drawAll(full) if k == 'item']
    assert ps[0] == first[flow] and len(ps) > 5, (flow, ps[:2])
    assert all((b[0] - a[0], b[1] - a[1]) == step[flow] for a, b in zip(ps, ps[1:])) and all(edge[flow](*p) for p in ps), (flow, ps)
    ok('%s: anchor fixed, lines grow that way, limit stops at the edge' % ['top to bottom', 'bottom to top', 'left to right', 'right to left'][flow - 1])

# Floor name sits just before its floor's first line in the flow.
config.showFloor = True
for flow in (1, 2, 3, 4):
    row('Flow: ').OnChange(flow)
    d = draw()[1:]  # floor B1, item, floor B2, item
    for label, item in ((d[0], d[1]), (d[2], d[3])):
        (_, lx, ly), (_, ix, iy) = label, item
        if flow == 1: assert ly < iy - 0.75 * size, (flow, label, item)
        if flow == 2: assert ly > iy + 0.25 * size, (flow, label, item)
        if flow == 3: assert ly < iy - 0.75 * size and lx == ix - size / 2 + 2, (flow, label, item)  # starts at the column's left edge
        if flow == 4: assert ly < iy - 0.75 * size and lx + 40 * config.textScale == ix + size / 2 - 2, (flow, label, item)  # ends at its right edge, facing the previous column
    ok('flow %d: floor label before its first line' % flow)

row('Flow: ').OnChange(2); assert row('Columns: '); row('Flow: ').OnChange(3); assert row('Rows: '); ok('the count reads Columns for vertical flows, Rows for horizontal')

# Top right + left to right: the anchor sits at the right margin, so no room and no item, floor names on or off.
for showFloor in (True, False):
    config.showFloor = showFloor; row('Items preset: ').OnChange(1); row('Flow: ').OnChange(3)
    assert [d for d in drawAll(full) if d[0] != 'text'] == [], showFloor
ok('no room toward the flow: nothing drawn')

# Items X at its minimum, pressed Left: the menu keeps it at the minimum instead of wrapping to the maximum.
x = row('Items X: '); assert x.NoLoopFromMaxMin and x.Minimum == 0; ok('Items X stops at its ends (NoLoopFromMaxMin)')

# MinimapAPI: Top right starts MAP_GAP (4) below the map it draws; option off, hidden map, other presets unchanged.
lua.execute(r'''
mapi = { mode = 1, large = false, hud = true, level = true, lost = false, flags = 0, flagShown = false, frame = 10, bossID = 0, stage = 1 }
local room = function(y, h, seen) return { RenderOffset = Vector(mapi.x or 440, y + (mapi.shift or 0)), Shape = h, GetDisplayFlags = function() return seen and 5 or y == 500 and mapi.shadow and 6 or 0 end } end
MinimapAPI = { GlobalScaleX = 1,
  GetConfig = function(_, k) return ({ DisplayMode = mapi.mode, PositionX = 4, PositionY = 2, MapFrameWidth = 60, MapFrameHeight = 90, Disable = mapi.disable, HideInCombat = mapi.hide, HideInInvalidRoom = mapi.hideInvalid, DisplayLevelFlags = mapi.flags, OverrideLost = false })[k] end,
  IsLarge = function() return mapi.large end, IsHUDVisible = function() return mapi.hud end,
  GetScreenTopRight = function() return Vector(480, 0) end,
  GetLevel = function() return mapi.level and { room(10, 1, true), room(100, mapi.wide and 3 or 2, true), room(500, 1, false) } or nil end,
  GetCurrentRoom = function() return mapi.current end,
  MapFlags = { { condition = function() return mapi.flagShown end } },
  GetRoomShapeGridSize = function(_, s) return s == 3 and Vector(2, 1) or Vector(1, s) end }
LevelCurse = LevelCurse or { CURSE_OF_THE_LOST = 1 << 7 }
RoomType = RoomType or { ROOM_BOSS = 5, ROOM_DUNGEON = 16 }
LevelStage = LevelStage or { STAGE8 = 13 }
local gm = Game; Game = function() local t = gm(); local l = t.GetLevel(); l.GetCurses = function() return mapi.lost and LevelCurse.CURSE_OF_THE_LOST or 0 end; l.GetAbsoluteStage = function() return mapi.stage end; t.GetLevel = function() return l end
  t.GetRoom = function() return { GetType = function() return mapi.roomType or mapi.boss and RoomType.ROOM_BOSS or 1 end, IsClear = function() return not mapi.combat end, GetFrameCount = function() return mapi.frame end, GetBossID = function() return mapi.bossID end } end; return t end
''')
row('Items preset: ').OnChange(1); config.showFloor = True
config.minimapOffset = False; off = draw()
assert anchorRows() == ('Items X: 480', 'Items Y: 80'); ok('MinimapAPI, option off: anchor unchanged')
config.minimapOffset = True
Layout = lua.execute('return include("scripts.layout")'); E = Layout.extentAbove(config)  # the list's reach above its anchor: sprite top or floor name
for mode, large, bottom in ((1, False, 119), (3, True, 139), (1, True, 139), (2, False, 94)):  # small unbound: room at 100 two cells of 7, reach 5; large: two of 15, reach 9; bounded: PositionY 2 + frame 90 + 2; mode 1 and large: a held map key, followed like a tap (user decision: just move the list)
    g.mapi.mode, g.mapi.large = mode, large
    assert anchorRows() == ('Items X: 480', 'Items Y: %d' % (bottom + 4 + E)), (mode, anchorRows())
    assert draw()[1:] == [(k, x, y + bottom + 4 + E - 80) for k, x, y in off[1:]], mode
    ok('MinimapAPI mode %d%s: list starts below its map, X/Y show it' % (mode, ' (large)' if large else ''))
levelReads = lua.execute('local get, n = MinimapAPI.GetLevel, 0; MinimapAPI.GetLevel = function(s) n = n + 1; return get(s) end; return function() return n end')
reads = levelReads(); draw(); assert levelReads() - reads == 1, levelReads() - reads; ok('MinimapAPI: one draw reads its map once')
# Minimap API edge cases: no level, Curse of the Lost, level flags below the map.
g.mapi.mode, g.mapi.large = 1, False
for hide, boss, moved in ((3, False, False), (2, True, False), (2, False, True)):  # HideInCombat 3: any fight; 2: boss fights only (main.lua:2290-2298)
    g.mapi.hide, g.mapi.boss, g.mapi.combat = hide, boss, True
    assert (anchorRows()[1] != 'Items Y: 80') == moved, (hide, boss); ok('MinimapAPI HideInCombat %d, %s fight: %s' % (hide, 'boss' if boss else 'normal', 'map drawn, list moved' if moved else 'map hidden, anchor unchanged'))
g.mapi.hide, g.mapi.boss, g.mapi.combat = None, False, False
g.MinimapAPI.isRepentance = True
for name, state in {'Disable': {'disable': True}, 'boss intro': {'boss': True, 'combat': True, 'frame': 0}, 'Mega Satan': {'boss': True, 'bossID': 55}, 'Beast': {'roomType': 16, 'stage': 13}}.items():
    before = {k: g.mapi[k] for k in state}
    for k, v in state.items(): g.mapi[k] = v
    assert anchorRows()[1] == 'Items Y: 80', name; ok('MinimapAPI, %s: map hidden, anchor unchanged' % name)
    for k, v in before.items(): g.mapi[k] = v
g.mapi.hideInvalid = True; assert anchorRows()[1] == 'Items Y: 80'; ok('MinimapAPI HideInInvalidRoom, no current room: map hidden, anchor unchanged')
g.mapi.current = True; assert anchorRows()[1] == 'Items Y: %d' % (123 + E); ok('MinimapAPI HideInInvalidRoom, in a known room: map drawn, list moved'); g.mapi.hideInvalid, g.mapi.current = False, None
g.mapi.hud = False; assert anchorRows()[1] == 'Items Y: 80'; ok('MinimapAPI, HUD hidden: map hidden, anchor unchanged')
lua.execute('ModConfigMenu = { IsVisible = true }'); assert anchorRows()[1] == 'Items Y: %d' % (123 + E); ok('MinimapAPI, HUD hidden by the open settings menu: the anchor in play is kept')
row('Flow: ').OnChange(2); assert (config.position, config.itemsY) == (3, int(123 + E)), config.itemsY; ok('MinimapAPI, settings menu open: Custom saves the anchor in play')
row('Items preset: ').OnChange(1); lua.execute('ModConfigMenu = nil'); g.mapi.hud = True
g.mapi.shadow = True; assert anchorRows()[1] == 'Items Y: %d' % (512 + 4 + E); ok('MinimapAPI, a room with display flags but not visible below the visible ones: list below it'); g.mapi.shadow = False
g.mapi.mode, g.mapi.large = 1, False
g.mapi.level = False; assert anchorRows()[1] == 'Items Y: 80'; ok('MinimapAPI, no level yet: anchor unchanged'); g.mapi.level = True
g.mapi.lost = True; assert anchorRows()[1] == 'Items Y: 80'; ok('MinimapAPI, Curse of the Lost: unbounded map, anchor unchanged'); g.mapi.lost = False
g.mapi.lost, g.mapi.mode = True, 2; assert anchorRows()[1] == 'Items Y: %d' % (98 + E); ok('MinimapAPI, Curse of the Lost: bounded frame still drawn, list below it')
g.mapi.flags, g.mapi.flagShown = 2, True; assert anchorRows()[1] == 'Items Y: %d' % (112 + E); ok('MinimapAPI, Curse of the Lost: bounded bottom flags still drawn, list below them')
g.mapi.lost, g.mapi.mode, g.mapi.flags, g.mapi.flagShown = False, 1, 0, False
g.mapi.flags = 2; assert anchorRows()[1] == 'Items Y: %d' % (123 + E); ok('MinimapAPI, bottom flags but none shown: below the map')
g.mapi.flagShown = True
for mode, y in ((1, 100 + 1 * 7 + 2 + 7 / 2 + 2 + 8 + 4), (2, 0 + 90 + 2 + 8 + 8 + 4)):  # unbound: room at 100, its grid width 1 (not height 2) times 7 as main.lua:2475-2477 does, PositionY 2, half a cell + 2, flag height 8; bounded: frame 90, PositionY 2, +8 then flag height 8
    g.mapi.mode = mode; assert anchorRows()[1] == 'Items Y: %d' % (y + E), (mode, anchorRows()); ok('MinimapAPI mode %d, bottom flags shown: list starts below them' % mode)
g.mapi.mode, g.mapi.wide = 1, True
for large, cell in ((False, 7), (True, 15)):  # 2x1 room at 100 is lowest: Minimap API puts the flags two cells down, one below the room itself
    g.mapi.large = large; assert anchorRows()[1] == 'Items Y: %d' % (100 + 2 * cell + 2 + cell / 2 + 2 + 8 + 4 + E), (large, anchorRows()); ok('MinimapAPI%s, 2x1 room lowest, bottom flags shown: list starts below them' % (' large' if large else ''))
g.mapi.large, g.mapi.wide = False, False
g.mapi.flags, g.mapi.flagShown = 0, False
# The list moves only when its box at the vanilla anchor overlaps the map.
g.mapi.x = 485; assert anchorRows()[1] == 'Items Y: 80'; ok('MinimapAPI, narrow map right of the list: anchor unchanged')
g.MinimapAPI.GlobalScaleX = -1; assert anchorRows()[1] == 'Items Y: %d' % (123 + E); ok('MinimapAPI, Mirror dimension: rooms drawn leftward overlap the list, list moves'); g.MinimapAPI.GlobalScaleX = 1; g.mapi.x = None
g.mapi.shift = -100; assert anchorRows()[1] == 'Items Y: 80'; ok('MinimapAPI, short map above the list: anchor unchanged'); g.mapi.shift = 0
# The topmost drawn pixel (sprite top or floor name top) sits MAP_GAP below the stub map (bottom 119) at either sprite scale.
g.mapi.mode, g.mapi.large = 1, False
scale0 = config.spriteScale
for scale in (0.5, 1):
    for showFloor in (True, False):
        config.spriteScale, config.showFloor = scale, showFloor
        top = min(y - 24 * scale if kind == 'item' else y for kind, x, y in draw() if kind in ('item', 'floor'))
        assert top >= 119 + 4 and top < 119 + 5, (scale, showFloor, top); ok('MinimapAPI, sprite scale %g, floor names %s: list top MAP_GAP below the map' % (scale, 'on' if showFloor else 'off'))
config.spriteScale, config.showFloor = scale0, True
g.mapi.mode, g.mapi.large = 4, False; assert draw() == off and anchorRows()[1] == 'Items Y: 80'; ok('MinimapAPI hidden: anchor unchanged')
g.mapi.mode = 1
row('Items preset: ').OnChange(2); assert draw() == draw(Before); ok('MinimapAPI, Bottom left: drawn as 5e74163')
row('Items preset: ').OnChange(3); config.itemsX, config.itemsY = 240, 130; assert anchorRows() == ('Items X: 240', 'Items Y: 130'); ok('MinimapAPI, Custom: its own pixels')
opt = row('Offset position by Minimap API bounds: '); assert opt.Display() == 'Offset position by Minimap API bounds: Off (Custom)'
opt.OnChange(False); assert config.minimapOffset == True and anchorRows() == ('Items X: 240', 'Items Y: 130'); ok('MinimapAPI, Custom: offset row reads Off (Custom), pressing it changes nothing')
row('Items preset: ').OnChange(1); assert opt.Display() == 'Offset position by Minimap API bounds: True'; ok('MinimapAPI, back to a preset: the saved offset option returns')
lua.execute('MinimapAPI = nil'); row('Items preset: ').OnChange(1); row('Flow: ').OnChange(3)  # back to the state before this block

# Tabs: every row lands in its group.
tabs = {'General': ['Show HUD', 'Transparency'], 'Timer': ['Show game timer', 'Timer preset', 'Timer X offset', 'Timer Y offset'],
        'Items': ['Show items', 'Items preset', 'Flow', 'Items X', 'Items Y', 'Offset position by Minimap API bounds', 'Rows', '--', 'Size', 'Text Size', '--', 'Show floorname', 'Show passive items', 'Show familiar items', 'Show active items', 'Show temporary items', 'Show items of players who left']}
assert {tab: [r.Display().split(':')[0] for r in g.rows.values() if r.tab == tab] for tab in tabs} == tabs; ok('each tab lists its rows in order, spacers included')

# Save: untrusted values keep what they replace.
lua.execute('package.loaded.json = { decode = function(t) return t end }')  # Save.read only decodes; hand it the table
Save = lua.execute('return include("scripts.save")')
saved = lua.execute('return function(c) return { HasData = function() return true end, LoadData = function() return { config = c } end } end')
load = lambda **c: Save.read(saved(lua.table_from(c)), config)
load(timerX=500, timerY=-300); assert (config.timerX, config.timerY) == (500, -300)
load(timerX=501, timerY=15); assert (config.timerX, config.timerY) == (500, -300); ok('save: timer offsets in range and on the step load, others keep the current value')
load(position=3, flow=4, itemsX=355, itemsY=1080); assert (config.position, config.flow, config.itemsX, config.itemsY) == (3, 4, 355, 1080); ok('save: Custom keeps its anchor (any whole pixel) and flow')
load(itemsX=1921, itemsY=-1); load(itemsX=1.5); assert (config.itemsX, config.itemsY) == (355, 1080); ok('save: anchor out of range or fractional rejected')
load(position=4); assert config.position == 3
load(flow=5); assert config.flow == 4; ok('save: position and flow out of range rejected')
load(position=2, flow=2); assert config.flow == 3; ok('save: a preset always gets its own flow')
