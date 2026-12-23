-- Where Minimap API draws its map; line numbers: Minimap API 2.62, scripts/minimapapi/main.lua.
local Minimap = {}

local FLAG_HEIGHT = 8 -- 16x16 frames, pivot (8, 8) (minimapapi_mapitemicons.anm2)

-- Whether Minimap API's render callback returns before drawing anything this frame (2262-2354).
-- shortcut: a failed animation load is a local we cannot see, so a bounded map that never draws moves the list until the restart; check `api:IsBadLoad()` once if reported.
local function minimapSkipped(api)
	if api:GetConfig("Disable") or api.Disable then return true end
	local room = Game():GetRoom()
	local boss, clear = room:GetType() == RoomType.ROOM_BOSS, room:IsClear()
	if boss and not clear and room:GetFrameCount() == 0 then return true end -- boss intro
	if boss and room:GetBossID() == 55 then return true end -- Mega Satan
	if api.isRepentance and room:GetType() == RoomType.ROOM_DUNGEON and Game():GetLevel():GetAbsoluteStage() == LevelStage.STAGE8 then return true end -- Beast
	local hideInCombat = api:GetConfig("HideInCombat")
	if not clear and (hideInCombat == 3 or hideInCombat == 2 and boss) then return true end
	-- An open settings menu hides the HUD; the list stays where it is in play, so Items X / Items Y and Custom keep that spot.
	if not (api:IsHUDVisible() or api.ForceMapRender or ModConfigMenu and ModConfigMenu.IsVisible) then return true end
	return api:GetConfig("HideInInvalidRoom") and not api:GetCurrentRoom() -- off the map (2352-2354)
end

-- Whether Minimap API draws any level flag now (1852-1853).
local function anyLevelFlag(api)
	for _, flag in ipairs(api.MapFlags) do
		if flag.condition() then return true end
	end
	return false
end

-- Left, right and bottom edges of the map Minimap API draws now, the way its own render picks a mode (2426-2489); nil when it draws none or is absent.
function Minimap.drawnBox()
	local api = MinimapAPI
	if not (api and api.GetConfig and api.GetScreenTopRight and api.GetLevel and api.GetRoomShapeGridSize) then return nil end
	if minimapSkipped(api) then return nil end
	local level = api:GetLevel()
	if not level then return nil end -- no map this frame (2426)
	local mode = api:GetConfig("DisplayMode")
	local large = api:IsLarge() -- held map key or DisplayMode 3 (504-505); followed either way (user decision)
	if not large and mode == 4 then return nil end -- hidden
	local screenTopRight, positionY = api:GetScreenTopRight(), api:GetConfig("PositionY")
	local top = screenTopRight.Y
	local left, right, bottom, flagsY
	if not large and mode == 2 and api.GlobalScaleX >= 1 then -- bounded: a fixed frame, bars at 2066-2077
		right = screenTopRight.X - api:GetConfig("PositionX")
		left = right - api:GetConfig("MapFrameWidth")
		bottom = top + positionY + 2 + api:GetConfig("MapFrameHeight") -- frame, 2 px bar, 2 px shadow
		flagsY = top + api:GetConfig("MapFrameHeight") + positionY + 8 -- 2452-2453
	else
		if not api:GetConfig("OverrideLost") and Game():GetLevel():GetCurses() & LevelCurse.CURSE_OF_THE_LOST > 0 then return nil end -- unbounded draws only a question mark (1909-1911)
		local roomSize = large and Vector(17, 15) or Vector(8, 7) -- its largeRoomSize / roomSize (201, 207)
		local reach = large and 9 or 5 -- pivot, border and outline below the last cell (measured in game 2026-12-21)
		-- shortcut: counts every room with display flags, as Minimap API's own map extent does (1538), so with its shadows or icons off the list may sit lower than needed; mirror its per-pass rules if that bites.
		for _, room in ipairs(level) do
			if room.RenderOffset and room:GetDisplayFlags() > 0 then
				local grid = api:GetRoomShapeGridSize(room.Shape)
				local x, farX = room.RenderOffset.X, room.RenderOffset.X + api.GlobalScaleX * grid.X * roomSize.X -- mirrored rooms extend left (sprite X scale, 1961, 2473)
				left = math.min(left or math.huge, x, farX)
				right = math.max(right or -math.huge, x, farX)
				bottom = math.max(bottom or 0, room.RenderOffset.Y + grid.Y * roomSize.Y + reach)
				flagsY = math.max(flagsY or 0, room.RenderOffset.Y + positionY + grid.X * roomSize.Y + roomSize.Y / 2 + 2) -- its flags row takes the room's width for its height (2475-2477, 2485-2486)
			end
		end
	end
	if bottom and api:GetConfig("DisplayLevelFlags") == 2 and anyLevelFlag(api) then bottom = math.max(bottom, flagsY + FLAG_HEIGHT) end
	return left, right, bottom
end

return Minimap
