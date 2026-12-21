# Timer and item list offsets: preset rows, and where the renderer draws with and without offsets.
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))  # -I leaves the script's folder off sys.path
from stubs import *
lua.execute(r'''
local V = {}
V.__index = V
V.__add = function(a, b) return Vector(a.X + b.X, a.Y + b.Y) end
V.__mul = function(a, k) return Vector(a.X * k, a.Y * k) end
Vector = function(x, y) return setmetatable({ X = x, Y = y }, V) end
drawn = {}
Font = function() return { Load = function() end, GetStringWidth = function() return 40 end,
  DrawStringScaled = function(_, s, x, y) drawn[#drawn + 1] = { "text", x, y } end,
  DrawStringScaledUTF8 = function(_, s, x, y) drawn[#drawn + 1] = { "floor", x, y } end } end
Sprite = function() return { Load = function() end, Play = function() end, ReplaceSpritesheet = function() end,
  LoadGraphics = function() end, Update = function() end, Render = function(_, p) drawn[#drawn + 1] = { "item", p.X, p.Y } end } end
KColor = function() return {} end; Color = KColor
Options = { HUDOffset = 0 }
Isaac.GetScreenWidth = function() return 480 end; Isaac.GetScreenHeight = function() return 270 end
local g = Game; Game = function() local t = g(); t.IsPaused = function() return false end; t.TimeCounter = 0; return t end
rows = {}
MCM = { OptionType = { BOOLEAN = 4, NUMBER = 3 }, AddSetting = function(_, _, s) rows[#rows + 1] = s end, AddSpace = function() end }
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

for pos in (1, 2):
    row('Position: ').OnChange(pos); base = draw()
    assert row('Position: ').Display() == 'Position: ' + ['default', 'bottom'][pos - 1]
    assert base == draw(Before) and len(base) == 5, base
    ok('all-zero offsets: today\'s positions, position %d' % pos)
    row('Items X: ').OnChange(-3); row('Items Y: ').OnChange(2); row('Timer X: ').OnChange(1); row('Timer Y: ').OnChange(4)
    assert config.itemsX == -30 and config.itemsY == 20 and config.timerX == 10 and config.timerY == 40
    assert draw() == [(k, x + (10 if k == 'text' else -30), y + (40 if k == 'text' else 20)) for k, x, y in base]; ok('offsets shift every draw position')
    assert row('Position: ').Display() == 'Position: Custom' and row('Position: ').CurrentSetting() == 3; ok('item preset row shows Custom after an offset change')
    assert row('Timer position: ').Display() == 'Timer position: Custom'; ok('timer preset row shows Custom after an offset change')
    row('Position: ').OnChange(pos); row('Timer position: ').OnChange(1)
    assert (config.itemsX, config.itemsY, config.timerX, config.timerY) == (0, 0, 0, 0) and draw() == base; ok('choosing a preset zeroes its offsets')

row('Position: ').OnChange(1); config.columns = 1; config.showFloor = False
full = lua.table_from([lua.table_from({'id': 1, 'type': 1, 'floor': 'B1', 'number': 0}) for _ in range(40)])
def items(): g.drawn = lua.table_from([]); Render.draw(config, full, 1, 0); return [d[3] for d in g.drawn.values() if d[1] == 'item']
config.itemsY = 100; ys = items(); assert ys and max(ys) + 8 * config.spriteScale <= 270, ys; ok('item limit keeps a moved list on screen')
