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

# Every flow, floor names on and off: each sprite and label stays on screen; a full count of slots never overrides that.
row('Items preset: ').OnChange(3); config.columns = 4
half = size / 32
# The edge the list grows toward (across the flow, an anchor placed near the edge may still hang over it).
def onScreen(d, flow):
    for k, x, y in d:
        box = {'item': (x - 16 * half, y - 24 * half, x + 16 * half, y + 8 * half), 'floor': (x, y, x + 40 * config.textScale, y)}.get(k)
        if box: assert [box[3] <= 270, box[1] >= 0, box[2] <= 480, box[0] >= 0][flow - 1], (flow, k, x, y)
floors = lua.table_from([lua.table_from({'id': 1, 'type': 1, 'floor': 'B%d' % (i // 3), 'number': 0}) for i in range(40)])
for flow in (1, 2, 3, 4):
    row('Flow: ').OnChange(flow)
    for floor in (False, True):
        config.showFloor = floor
        for x, y in ((10, 10), (240, 130), (470, 260), (100, 70)):
            config.itemsX, config.itemsY = x, y; onScreen(drawAll(floors), flow)
    ok('flow %d: every sprite and floor label on screen, floor names on and off' % flow)
config.showFloor = False
row('Flow: ').OnChange(2); config.itemsX, config.itemsY = 240, 70
ys = [y for k, x, y in drawAll(full) if k == 'item']; assert ys and min(ys) - 24 * half >= 0, ys; ok('bottom to top: a partial line that would leave the screen is not drawn')
config.columns = 1; row('Flow: ').OnChange(1); config.itemsY = 270 - 30 - size + 1  # room one pixel short of a line: the slot count is 0
assert [d for d in drawAll(full) if d[0] != 'text'] == []; ok('top to bottom: zero room draws nothing, not even the first item')
config.showFloor = True

row('Flow: ').OnChange(2); assert row('Columns: '); row('Flow: ').OnChange(3); assert row('Rows: '); ok('the count reads Columns for vertical flows, Rows for horizontal')

# Tabs: every row lands in its group.
tabs = {'General': ['Show HUD', 'Transparency'], 'Timer': ['Show game timer', 'Timer preset', 'Timer X offset', 'Timer Y offset'],
        'Items': ['Show items', 'Items preset', 'Flow', 'Items X', 'Items Y', 'Rows', '--', 'Size', 'Text Size', '--', 'Show floorname', 'Show passive items', 'Show familiar items', 'Show active items', 'Show temporary items', 'Show items of players who left']}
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
