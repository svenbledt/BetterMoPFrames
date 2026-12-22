local T = {}

local CLOSE_UP = "Interface\\Buttons\\UI-Panel-MinimizeButton-Up"
local BIGGER_UP = "Interface\\Buttons\\UI-Panel-BiggerButton-Up"

local function button(a, name, parent, normal)
  local b = a.G.CreateFrame("Button", name, parent)
  b:SetSize(32, 32)
  b:SetNormalTexture(normal)
  b:SetPushedTexture(normal)
  b:SetDisabledTexture(normal)
  b:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
  return b
end

-- WorldMapFrame as WorldMapFrame.xml / .lua (build 18414) build it; the size toggles do what theirs do.
local function worldMap(a)
  local w, G = a.world, a.G
  G.WORLDMAP_WINDOWED_SIZE, G.WORLDMAP_QUESTLIST_SIZE, G.WORLDMAP_FULLMAP_SIZE = 0.573, 0.691, 1.0
  G.WORLDMAP_POI_FRAMELEVEL, G.WORLDMAP_WORLD_ID, G.WORLDMAP_COSMIC_ID = 100, 0, -1
  G.WORLDMAP_SETTINGS = { opacity = 0, locked = true, size = 0.691 }
  G.WORLDMAP_FULLMAP_SIZE = 1.0
  G.WORLD_MAP = "World Map"
  local f = w:MakeFrame("WorldMapFrame")
  f:SetFrameLevel(87)
  f:Hide()
  local guide = w:MakeFrame("WorldMapPositioningGuide")
  local left = f:CreateTexture("WorldMapFrameMiniBorderLeft", "ARTWORK")
  local right = f:CreateTexture("WorldMapFrameMiniBorderRight", "ARTWORK")
  local title = f:CreateFontString("WorldMapFrameTitle")
  title:SetText("World Map")
  local detail = w:MakeFrame("WorldMapDetailFrame")
  detail:SetSize(1002, 668)
  detail.rect = { 100, 300, 1002, 668 }
  detail.parent = f
  local mapButton = G.CreateFrame("Button", "WorldMapButton", f)
  mapButton:SetSize(1002, 668)
  mapButton:SetPoint("TOPLEFT", detail, "TOPLEFT", 0, 0)
  -- The canvas layers WorldMapFrame.xml anchors to the detail frame, and the units on the map button.
  for _, name in ipairs({ "WorldMapBlobFrame", "ScenarioPOIFrame", "WorldMapPOIFrame", "WorldMapArchaeologyDigSites",
    "WorldMapBossButtonFrame", "WorldMapQuestScrollFrame" }) do
    local layer = G.CreateFrame("Frame", name, f)
    layer:SetPoint("TOPLEFT", detail, "TOPLEFT", 0, 0)
  end
  G.WorldMapQuestScrollFrame:SetSize(283, 670)
  G.WorldMapQuestScrollFrame:Hide()
  G.CreateFrame("Frame", "WorldMapFrameAreaFrame", mapButton):SetPoint("TOP", mapButton, "TOP", 0, -10)
  local function unit(name)
    local u = G.CreateFrame("Frame", name, mapButton)
    u:SetSize(16, 16)
    u.icon = u:CreateTexture(name .. "Icon", "ARTWORK")
    u.icon:SetTexture("Interface\\Minimap\\PartyRaidBlips")
    u:Hide()
    return u
  end
  for _, name in ipairs({ "WorldMapPlayerLower", "WorldMapPlayerUpper" }) do
    unit(name).icon:SetTexture("Interface\\WorldMap\\WorldMapArrow")
    G[name].unit = "player"
  end
  G.MAX_PARTY_MEMBERS, G.MAX_RAID_MEMBERS = 4, 40
  for i = 1, 4 do unit("WorldMapParty" .. i).unit = "party" .. i end
  for i = 1, 40 do unit("WorldMapRaid" .. i) end
  G.WorldMapUnit_Update = function(self)
    if G.PlayerIsPVPInactive(self.unit or self.name) then self.icon:SetVertexColor(0.5, 0.2, 0.8)
    else self.icon:SetVertexColor(1, 1, 1) end
  end
  G.WorldMapTooltip = G.CreateFrame("GameTooltip", "WorldMapTooltip")
  local tipLine = w:MakeFontString("WorldMapTooltipTextLeft1")
  G.WorldMapTooltipTextLeft1 = tipLine
  G.WorldMapTooltip.SetText = function(_, text) tipLine:SetText(text) end
  G.WorldMapUnit_OnEnter = function(self) G.WorldMapTooltip:SetText(G.UnitName(self.unit)) end
  G.PlayerIsPVPInactive = function(who) return w.afk == who end
  G.UnitInParty = function(u) return w.subgroup and w.subgroup[u] or false end
  G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
  G.CLASS_ICON_TCOORDS = { MAGE = { 0.25, 0.5, 0, 0.25 }, WARRIOR = { 0, 0.25, 0, 0.25 } }
  G.GetPlayerFacing = function() return w.facing or 0 end
  G.GetCurrentMapAreaID = function() return w.map.area or 4 end
  G.WorldMapFrame_SetQuestMapView = function() end
  G.WorldMapFrame_SetFullMapView = function() end
  local close = button(a, "WorldMapFrameCloseButton", f, CLOSE_UP)
  close:SetPoint("TOPRIGHT", guide, "TOPRIGHT", 4, 4)
  local down = button(a, "WorldMapFrameSizeDownButton", f, "Interface\\Buttons\\UI-Panel-SmallerButton-Up")
  local up = button(a, "WorldMapFrameSizeUpButton", f, BIGGER_UP)
  up:SetPoint("TOPLEFT", down, "TOPLEFT", 0, 0)
  up:Hide()
  local show = w:MakeFrame("WorldMapShowDropDown")
  show:SetPoint("BOTTOMRIGHT", guide, "BOTTOMRIGHT", 10, -2)
  local titleButton = a.G.CreateFrame("Button", "WorldMapTitleButton", f)
  titleButton:SetPoint("TOPLEFT", left, "TOPLEFT", 0, 0)
  G.WorldMapFrame_SetOpacity = function(opacity)
    local alpha = 0.5 + (1 - opacity) * 0.5
    left:SetAlpha(alpha)
    right:SetAlpha(alpha)
    up:SetAlpha(alpha)
    close:SetAlpha(alpha)
  end
  local function scaleCanvas(size)
    for _, name in ipairs({ "WorldMapDetailFrame", "WorldMapButton", "WorldMapBlobFrame", "ScenarioPOIFrame",
      "WorldMapFrameAreaFrame" }) do G[name]:SetScale(size) end
  end
  G.WorldMap_ToggleSizeUp = function()
    G.WORLDMAP_SETTINGS.size = G.WORLDMAP_QUESTLIST_SIZE
    scaleCanvas(G.WORLDMAP_QUESTLIST_SIZE)
    G.WorldMapQuestScrollFrame:Show()
    down:Show()
    up:Hide()
    left:Hide()
    right:Hide()
    titleButton:Hide()
    close:SetPoint("TOPRIGHT", guide, 4, 4)
    title:ClearAllPoints()
    title:SetPoint("CENTER", 0, 372)
    G.WorldMapFrame_SetOpacity(0)
  end
  G.WorldMap_ToggleSizeDown = function()
    G.WORLDMAP_SETTINGS.size = G.WORLDMAP_WINDOWED_SIZE
    scaleCanvas(G.WORLDMAP_WINDOWED_SIZE)
    G.WorldMapQuestScrollFrame:Hide()
    down:Hide()
    up:Show()
    left:Show()
    right:Show()
    titleButton:Show()
    close:SetPoint("TOPRIGHT", right, "TOPRIGHT", -44, 5)
    title:ClearAllPoints()
    title:SetPoint("TOP", detail, 0, 20)
    G.WorldMapFrame_SetOpacity(G.WORLDMAP_SETTINGS.opacity)
  end
  G.WorldMapFrame_Update = function() end
  -- Map model: continent 1 "Kalimdor" with zones, a three-floor dungeon when asked.
  w.map = { continent = 1, zone = 2, floors = 0, floor = 0 }
  G.GetMapContinents = function() return "Kalimdor", "Eastern Kingdoms" end
  G.GetMapZones = function(c) if c == 1 then return "Ashenvale", "Durotar" end return "Elwynn Forest" end
  G.GetCurrentMapContinent = function() return w.map.continent end
  G.GetCurrentMapZone = function() return w.map.zone end
  G.GetNumDungeonMapLevels = function() return w.map.floors end
  G.GetCurrentMapDungeonLevel = function() return w.map.floor end
  G.GetMapInfo = function() return "Durotar" end
  G.SetMapZoom = function(c, z) w.map.continent, w.map.zone = c, z or 0 end
  G.SetDungeonMapLevel = function(l) w.map.floor = l end
  G.DungeonUsesTerrainMap = function() return false end
  G.IsInInstance = function() return false end
  G.GetRealZoneText = function() return "Ragefire Chasm" end
  G.FLOOR_NUMBER = "Floor %d"
  G.WORLD = "World"
  G.PLAYER = "Player"
  G.GetPlayerMapPosition = function() return w.px or 0, w.py or 0 end
  G.GetCursorPosition = function() return w.cx or 0, w.cy or 0 end
  G.GetUnitSpeed = function() return w.speed or 0 end
  return f
end

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  worldMap(a)
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  local pending = opts.pending or {}
  a.G.GetAddOnInfo = function(n) if pending[n] then return n, n, "", 1, 1 end return n, nil, nil, nil, nil, "MISSING" end
  a.world.cvars.miniWorldMap = opts.cvar or "1"
  if opts.before then opts.before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.loaded_ then opts.loaded_(a) end
  -- Blizzard's VARIABLES_LOADED handler: windowed when the CVar says so.
  if a.G.GetCVarBool("miniWorldMap") then a.G.WorldMap_ToggleSizeDown() end
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function windowedChrome(a)
  local border = a.ns.WorldMapUI.border
  if not (border and border:IsShown()) then return false, "no border" end
  local pieces = a.ns.Chrome.Pieces(border) or border.pieces
  for _, key in ipairs({ "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge",
    "BottomEdge", "LeftEdge", "RightEdge" }) do
    local p = pieces and pieces[key]
    if not (p and p:IsShown() and tostring(p:GetTexture()):find("Windows\\uiframemetal", 1, true)) then
      return false, key
    end
  end
  return true
end

function T.windowed_map_gets_retail_chrome(load)
  local a = boot(load)
  local G = a.G
  local ok, why = windowedChrome(a)
  assert(ok, "no retail frame on the windowed map: " .. tostring(why))
  local border = a.ns.WorldMapUI.border
  local p, rel = border:GetPoint(1)
  local canvas = a.ns.WorldMapUI.canvas
  local _, crel = canvas:GetPoint(1)
  assert(p == "TOPLEFT" and rel == canvas and crel == G.WorldMapDetailFrame, "chrome not hung off the map canvas")
  assert(G.WorldMapFrameMiniBorderLeft:GetAlpha() == 0 and G.WorldMapFrameMiniBorderRight:GetAlpha() == 0,
    "stock windowed border still drawn")
  local close = G.WorldMapFrameCloseButton
  assert(close:GetNormalTexture():GetTexture():find("Windows\\redbutton2x", 1, true), "close button not red")
  local cp, crel = close:GetPoint(1)
  assert(close:GetNumPoints() == 1 and cp == "TOPRIGHT" and crel == border, "close not in the chrome corner")
  local up = G.WorldMapFrameSizeUpButton
  assert(up:GetNormalTexture():GetTexture():find("Windows\\redbutton2x", 1, true), "size button not retail")
  assert(up:GetWidth() == 24, "size button not retail size")
  assert(G.WorldMapFrameTitle:GetAlpha() == 0, "stock title drawn under the chrome")
  assert(a.ns.WorldMapUI.title:GetText() == "World Map", "retail title missing")
  assert(not G.WorldMapShowDropDown:IsShown(), "map options box still takes the nav bar's room")
  local tp, trel = G.WorldMapTitleButton:GetPoint(1)
  assert(trel == border, "drag/options strip not over the title band")
end

-- Owner 2026-12-23: the 200 px "Map Options" box folded the breadcrumb one zone deep; retail/DragonUI use a
-- round filter button there, which opens the same stock menu.
function T.map_options_is_a_filter_button(load)
  local a = boot(load)
  local G = a.G
  local opened
  G.ToggleDropDownMenu = function(level, _, frame, anchor) opened = { frame, anchor } end
  local filter = G.BetterMoPFramesWorldMapFilter
  assert(filter and filter:IsShown(), "no filter button")
  assert(filter:GetWidth() <= 32, "filter button wider than retail")
  filter.scripts.OnClick(filter, "LeftButton")
  assert(opened and opened[1] == G.WorldMapShowDropDown and opened[2] == filter, "filter does not open map options")
  local _, _, _, x = G.BetterMoPFramesWorldMapNavBar:GetPoint(2)
  assert(x >= -60, "nav bar still leaves room for the options box: " .. tostring(x))
  G.WorldMap_ToggleSizeUp()
  assert(G.WorldMapShowDropDown:IsShown() and not filter:IsShown(), "fullscreen map lost its stock options box")
  G.WorldMap_ToggleSizeDown()
  assert(filter:IsShown() and not G.WorldMapShowDropDown:IsShown(), "filter not back on the windowed map")
end

function T.opacity_keeps_stock_border_hidden(load)
  local a = boot(load)
  a.G.WORLDMAP_SETTINGS.opacity = 1
  a.G.WorldMapFrame_SetOpacity(1)
  assert(a.G.WorldMapFrameMiniBorderLeft:GetAlpha() == 0, "opacity brought the stock border back")
  assert(a.ns.WorldMapUI.border:GetAlpha() == 0.5, "chrome ignores the map opacity")
end

function T.fullscreen_map_left_to_blizzard(load)
  local a = boot(load)
  local G = a.G
  G.WorldMap_ToggleSizeUp()
  assert(not a.ns.WorldMapUI.border:IsShown(), "chrome over the fullscreen map")
  local close = G.WorldMapFrameCloseButton
  assert(close:GetNormalTexture():GetTexture() == CLOSE_UP, "stock close art not back")
  local p, rel, _, x, y = close:GetPoint(1)
  assert(close:GetNumPoints() == 1 and rel == G.WorldMapPositioningGuide and x == 4 and y == 4, "close not where FrameXML puts it")
  assert(G.WorldMapFrameTitle:GetAlpha() == 1, "stock title hidden fullscreen")
  local _, srel, _, sx = G.WorldMapShowDropDown:GetPoint(1)
  assert(srel == G.WorldMapPositioningGuide and sx == 10, "map options not back at FrameXML's spot")
  G.WorldMap_ToggleSizeDown()
  assert(windowedChrome(a), "chrome not back on the windowed map")
  assert(close:GetNormalTexture():GetTexture():find("redbutton2x", 1, true), "close not red again")
end

function T.fullscreen_at_login_leaves_stock(load)
  local a = boot(load, { cvar = "0", before = function(a) a.G.GetCVarBool = function() return false end end })
  assert(not (a.ns.WorldMapUI.border and a.ns.WorldMapUI.border:IsShown()), "chrome shown on the fullscreen map")
  assert(a.G.WorldMapFrameCloseButton:GetNormalTexture():GetTexture() == CLOSE_UP, "close skinned fullscreen")
end

function T.windowed_cvar_set_before_blizzard_reads_it(load)
  local a = boot(load, { cvar = "0" })
  assert(a.world.cvars.miniWorldMap == "1", "miniWorldMap not set for Blizzard's VARIABLES_LOADED")
  assert(windowedChrome(a), "map not windowed")
end

function T.mapster_leaves_map_alone(load)
  local a = boot(load, { cvar = "0", loaded = { Mapster = true } })
  assert(a.world.cvars.miniWorldMap == "0", "CVar changed with Mapster loaded")
  assert(a.ns.WorldMapUI.border == nil, "chrome built with Mapster loaded")
end

-- Mapster loads after us (alphabetical), so at our OnInitialize it is only enabled, not loaded yet.
function T.mapster_still_loading_keeps_cvar(load)
  local a = boot(load, { cvar = "0", pending = { Mapster = true } })
  assert(a.world.cvars.miniWorldMap == "0", "CVar changed while Mapster is about to load")
end

function T.module_off_leaves_map_alone(load)
  local a = boot(load, { loaded_ = function(a) a.ns.WorldMapUI.db.enabled = false end })
  assert(a.ns.WorldMapUI.border == nil, "chrome built with the module off")
  assert(a.G.WorldMapFrameMiniBorderLeft:GetAlpha() == 1, "stock border hidden with the module off")
end

function T.breadcrumb_world_continent_zone(load)
  local a = boot(load)
  local nav = a.ns.WorldMapUI.nav
  nav:Refresh()
  local names = {}
  for _, c in ipairs(nav.crumbs) do
    if c:IsShown() then names[#names + 1] = c.text:GetText() end
  end
  assert(table.concat(names, ">") == "World>Kalimdor>Durotar", "crumbs " .. table.concat(names, ">"))
  nav.crumbs[2]:Click()
  assert(a.world.map.continent == 1 and a.world.map.zone == 0, "continent crumb did not zoom out")
  nav.crumbs[1]:Click()
  assert(a.world.map.continent == 0, "World crumb did not zoom out")
end

function T.breadcrumb_floor_and_list(load)
  local a = boot(load)
  a.world.map.floors, a.world.map.floor = 3, 2
  local nav = a.ns.WorldMapUI.nav
  nav:Refresh()
  local last = nav.crumbs[4]
  assert(last and last:IsShown() and last.text:GetText() == "Floor 2", "no floor crumb")
  local entries = nav:Entries(4)
  assert(#entries == 3 and entries[3].text == "Floor 3", "floor list")
  entries[3].func()
  assert(a.world.map.floor == 3, "floor pick not applied")
  local zones = nav:Entries(2)
  assert(#zones == 2 and zones[1].text == "Ashenvale", "zone list")
end

-- Owner 2026-12-23: in the narrow (quests hidden) map the folded crumb's button showed as a sliver. Its art is a
-- 22 px body plus an end cap; the World banner's 21 px end cap hid the body, so it starts past that cap.
function T.overflow_button_clears_the_home_endcap(load)
  local a = boot(load)
  local nav = a.ns.WorldMapUI.nav
  nav.bar:SetWidth(150)
  nav:Refresh()
  local o = nav.overflow
  assert(o and o:IsShown() and not nav.crumbs[2]:IsShown(), "fixture: Kalimdor not folded")
  local p, rel, rp, x = o:GetPoint(1)
  assert(p == "LEFT" and rel == nav.crumbs[1] and rp == "RIGHT" and x == 21, "overflow body under the home end cap")
  assert(o.under and o.under:IsShown(), "no tile under the home end cap")
end

function T.breadcrumb_off_hides_bar(load)
  local a = boot(load)
  a.ns.UF:Set("worldmap", "options.navbar", false, "look")
  assert(not a.ns.WorldMapUI.nav.bar:IsShown(), "breadcrumb shown with the option off")
end

function T.coordinates_read_player_and_cursor(load)
  local a = boot(load)
  a.world.px, a.world.py = 0.4512, 0.123
  a.world.cx, a.world.cy = 100 + 501, 300 + 668 - 66.8
  local coords = a.ns.WorldMapUI.coords
  coords.since = 1
  coords.frame.scripts.OnUpdate(coords.frame, 1)
  assert(coords.player:GetText() == "Player: 45.1, 12.3", "player " .. tostring(coords.player:GetText()))
  assert(coords.cursor:GetText() == "Cursor: 50.0, 10.0", "cursor " .. tostring(coords.cursor:GetText()))
  a.ns.UF:Set("worldmap", "options.coords", false, "look")
  assert(not coords.frame:IsShown(), "coordinates shown with the option off")
end

function T.map_fades_while_moving(load)
  local a = boot(load)
  local fade = a.ns.WorldMapUI.fade
  a.world.speed = 7
  fade.frame.scripts.OnUpdate(fade.frame, 1)
  assert(a.G.WorldMapFrame:GetAlpha() == 0.5, "map not faded while moving")
  a.world.speed = 0
  fade.frame.scripts.OnUpdate(fade.frame, 1)
  assert(a.G.WorldMapFrame:GetAlpha() == 1, "map not restored when standing")
  a.ns.UF:Set("worldmap", "options.fade", false, "look")
  a.world.speed = 7
  fade.frame.scripts.OnUpdate(fade.frame, 1)
  assert(a.G.WorldMapFrame:GetAlpha() == 1, "faded with the option off")
end

function T.player_arrow_is_retail_and_turns(load)
  local a = boot(load)
  local G = a.G
  local arrow = a.ns.WorldMapUI.arrow
  assert(G.WorldMapPlayerLower.icon:GetAlpha() == 0 and G.WorldMapPlayerUpper.icon:GetAlpha() == 0,
    "stock arrow still drawn")
  local tex = arrow.textures[1]
  assert(tex:GetTexture():find("WorldMap\\poi-player", 1, true), "arrow not the retail art")
  assert(tex:IsShown() and tex:GetWidth() == 36, "arrow not shown at retail size")
  a.world.facing = 1.25
  arrow.driver.scripts.OnUpdate(arrow.driver, 0.01)
  assert(tex.rotation == 1.25 and arrow.textures[2].rotation == 1.25, "arrow not turned to the facing")
  a.ns.UF:Set("worldmap", "options.arrow", false, "look")
  assert(G.WorldMapPlayerLower.icon:GetAlpha() == 1 and not tex:IsShown(), "stock arrow not back with the option off")
  assert(not arrow.driver:IsShown(), "arrow driver still running with the option off")
end

local function classes(a, map)
  a.G.UnitClass = function(u) local c = map[u] if c then return c, c end end
end

function T.group_pins_class_coloured_circles(load)
  local a = boot(load)
  local G = a.G
  classes(a, { party1 = "MAGE", raid3 = "WARRIOR", raid4 = "MAGE" })
  local party = G.WorldMapParty1
  party:Show()
  G.WorldMapUnit_Update(party)
  local pin = party.bmfPin
  assert(pin and pin:IsShown() and pin:GetTexture():find("WorldMap\\whitecircle-raidblips", 1, true), "party pin not a circle")
  assert(party.icon:GetAlpha() == 0, "stock blip still drawn under the circle")
  local r, g, b = pin:GetVertexColor()
  assert(r == 0.25 and g == 0.78 and b == 0.92, "circle not class coloured")
  assert(party:GetWidth() == 11, "party pin not retail size")
  a.world.subgroup = { raid3 = true }
  local mine, other = G.WorldMapRaid1, G.WorldMapRaid2
  mine.unit, other.unit = "raid3", "raid4"
  mine:Show()
  other:Show()
  G.WorldMapUnit_Update(mine)
  G.WorldMapUnit_Update(other)
  assert(mine.bmfPin:GetTexture():find("whitedotcircle", 1, true) and mine:GetWidth() == 11, "own subgroup not dotted")
  assert(other.bmfPin:GetTexture():find("whitecircle", 1, true) and other:GetWidth() == 8.25, "other subgroup not small")
  -- Blizzard hands a raid pin to another unit with no fresh OnShow; the poll catches it.
  other.unit = "raid3"
  local driver = a.ns.WorldMapUI.groupPins.driver
  driver.scripts.OnUpdate(driver, 1)
  assert(other.bmfPin:GetTexture():find("whitedotcircle", 1, true), "re-owned raid pin not redressed")
end

function T.group_pins_pvp_afk_and_styles(load)
  local a = boot(load)
  local G = a.G
  classes(a, { party1 = "MAGE" })
  local party = G.WorldMapParty1
  party:Show()
  a.world.afk = "party1"
  G.WorldMapUnit_Update(party)
  local r, g, b = party.bmfPin:GetVertexColor()
  assert(r == 0.5 and g == 0.2 and b == 0.8, "PvP-inactive pin not purple")
  a.world.afk = nil
  a.ns.UF:Set("worldmap", "options.groupPins", "icon", "look")
  local pin = party.bmfPin
  assert(pin:GetTexture() == "Interface\\TargetingFrame\\UI-Classes-Circles", "icon style not the class emblem")
  local left, right = pin:GetTexCoord()
  assert(left == 0.25 and right == 0.5 and party:GetWidth() == 17, "class emblem crop or size")
  a.ns.UF:Set("worldmap", "options.groupPins", "blizzard", "look")
  assert(not pin:IsShown() and party.icon:GetAlpha() == 1 and party:GetWidth() == 16, "stock blip not back")
end

function T.group_pin_tooltip_names_in_class_colour(load)
  local a = boot(load)
  local G = a.G
  classes(a, { party1 = "MAGE" })
  G.UnitName = function(u) if u == "party1" then return "Jaina" elseif u == "player" then return "Tester" end end
  G.IsInRaid = function() return false end
  G.GetNumGroupMembers = function() return 2 end
  G.UnitHealth = function() return 50 end
  G.UnitHealthMax = function() return 200 end
  G.WorldMapUnit_OnEnter(G.WorldMapParty1)
  local text = G.WorldMapTooltipTextLeft1:GetText()
  assert(text == "|cff3fc6eaJaina|r |cffb3b3b325%|r", "tooltip " .. tostring(text))
end

-- Cursor at the canvas centre, wheel turned over the map button.
local function wheel(a, delta)
  a.world.cx, a.world.cy = 100 + 501, 300 + 334
  local b = a.G.WorldMapButton
  b.scripts.OnMouseWheel(b, delta)
end

function T.zoom_scales_canvas_inside_the_frozen_clip(load)
  local a = boot(load)
  local G, UI = a.G, a.ns.WorldMapUI
  assert(G.WorldMapButton.wheel, "map does not take the mouse wheel")
  wheel(a, 1)
  local zoom, canvas = UI.zoom, UI.canvas
  assert(zoom.zoom == 1.5, "wheel did not zoom")
  local detail = G.WorldMapDetailFrame
  assert(detail:GetParent() == zoom.content and canvas:GetScrollChild() == zoom.content, "canvas not in the clip")
  assert(math.abs(detail:GetScale() - 0.573 * 1.5) < 1e-9, "canvas not scaled")
  assert(G.WorldMapButton:GetParent() == zoom.content and G.WorldMapPOIFrame:GetScale() == 1.5, "POIs not zoomed")
  local _, rel = canvas:GetPoint(1)
  assert(rel == G.WorldMapFrame, "clip still hangs off the canvas it holds")
  local _, drel, _, dx, dy = detail:GetPoint(1)
  assert(drel == zoom.content and math.abs(dx + 1002 / 6) < 1e-6 and math.abs(dy - 668 / 6) < 1e-6,
    "zoom not centred on the cursor: " .. tostring(dx) .. "," .. tostring(dy))
  assert(G.WorldMapFrameAreaFrame:GetParent() == G.WorldMapFrame, "zone label scrolls with the map")
  wheel(a, -1)
  assert(zoom.zoom == 1 and detail:GetParent() == G.WorldMapFrame, "canvas not handed back")
  assert(detail:GetScale() == 0.573 and G.WorldMapPOIFrame:GetScale() == 1, "scales not restored")
  local _, back = canvas:GetPoint(1)
  assert(back == detail, "clip not tracking the canvas again")
  assert(G.WorldMapFrameAreaFrame:GetParent() == G.WorldMapButton, "zone label not back on the map button")
end

function T.zoom_only_on_windowed_zone_maps_out_of_combat(load)
  local a = boot(load)
  local G, zoom = a.G, a.ns.WorldMapUI.zoom
  a.world.map.zone = 0
  wheel(a, 1)
  assert(zoom.zoom == 1, "continent map zoomed")
  a.world.map.zone = 2
  a.world.inCombat = true
  wheel(a, 1)
  assert(zoom.zoom == 1, "zoomed in combat")
  a.world.inCombat = false
  a.ns.UF:Set("worldmap", "options.zoom", false, "look")
  wheel(a, 1)
  assert(zoom.zoom == 1, "zoomed with the option off")
  a.ns.UF:Set("worldmap", "options.zoom", true, "look")
  local boss = G.CreateFrame("Button", "EJMapButton1", G.WorldMapBossButtonFrame)
  wheel(a, 1)
  assert(zoom.zoom == 1, "zoomed over encounter pins")
  boss:Hide()
  G.WorldMap_ToggleSizeUp()
  wheel(a, 1)
  assert(zoom.zoom == 1, "fullscreen map zoomed")
end

function T.zoom_resets_on_map_change_combat_and_close(load)
  local a = boot(load)
  local G, zoom = a.G, a.ns.WorldMapUI.zoom
  wheel(a, 1)
  a.world:Fire("WORLD_MAP_UPDATE")
  assert(zoom.zoom == 1.5, "zoom dropped without a map change")
  a.world.map.area = 9
  a.world:Fire("WORLD_MAP_UPDATE")
  assert(zoom.zoom == 1, "zoom kept across a map change")
  wheel(a, 1)
  a.world:Fire("PLAYER_REGEN_DISABLED")
  assert(zoom.zoom == 1 and G.WorldMapDetailFrame:GetParent() == G.WorldMapFrame, "zoom kept into combat")
  wheel(a, 1)
  a.ns.WorldMapUI.canvas.scripts.OnHide(a.ns.WorldMapUI.canvas)
  assert(zoom.zoom == 1, "zoom kept after the map closed")
end

function T.drag_pans_a_zoomed_map(load)
  local a = boot(load)
  local G, UI = a.G, a.ns.WorldMapUI
  wheel(a, 1)
  wheel(a, 1)
  local zoom, b = UI.zoom, G.WorldMapButton
  assert(zoom.zoom == 2, "second notch")
  local x0 = zoom.viewX
  b.scripts.OnMouseDown(b, "LeftButton")
  G.IsMouseButtonDown = function() return true end
  a.world.cx = a.world.cx + 100
  UI.canvas.scripts.OnUpdate(UI.canvas, 0.01)
  assert(math.abs(zoom.viewX - (x0 - 100 / 1002)) < 1e-9, "drag did not pan")
  a.world.cx = a.world.cx + 5000
  UI.canvas.scripts.OnUpdate(UI.canvas, 0.01)
  assert(zoom.viewX == 0, "pan not clamped to the map edge")
  G.IsMouseButtonDown = function() return false end
  UI.canvas.scripts.OnUpdate(UI.canvas, 0.01)
  assert(not zoom.panning, "pan outlived the button")
end

function T.quest_list_beside_the_windowed_map(load)
  local a = boot(load)
  local G, UI = a.G, a.ns.WorldMapUI
  local list, qp = G.WorldMapQuestScrollFrame, UI.questPanel
  assert(list:IsShown(), "quest list hidden on the windowed map")
  local _, rel = list:GetPoint(1)
  assert(rel == qp.panel and qp.panel:IsShown(), "quest list not in the side panel")
  assert(UI.panelWidth == qp.WIDTH and qp.WIDTH > 283, "window not widened for the panel")
  assert(qp.tome:GetTexture():find("WorldMap\\questlog-background", 1, true), "no retail quest log ground")
  qp.toggle:Click()
  assert(UI.Opt("questLog") == false and not list:IsShown() and UI.panelWidth == 0, "toggle did not close the panel")
  assert(qp.toggle:GetNormalTexture():GetTexture():find("questcollapse", 1, true), "toggle not retail art")
  qp.toggle:Click()
  assert(list:IsShown() and UI.panelWidth == qp.WIDTH, "toggle did not reopen the panel")
end

function T.quest_list_handed_back_fullscreen(load)
  local a = boot(load)
  local G, UI = a.G, a.ns.WorldMapUI
  local list = G.WorldMapQuestScrollFrame
  G.WorldMap_ToggleSizeUp()
  local p, rel, rp, x, y = list:GetPoint(1)
  assert(list:GetNumPoints() == 1 and p == "TOPLEFT" and rel == G.WorldMapDetailFrame and rp == "TOPRIGHT" and x == 6
    and y == 0, "quest list not at FrameXML's fullscreen spot")
  assert(list:GetHeight() == 670 and list:IsShown(), "fullscreen quest list size or visibility")
  assert(not UI.questPanel.panel:IsShown() and not UI.questPanel.toggle:IsShown(), "side panel over the fullscreen map")
  G.WorldMap_ToggleSizeDown()
  local _, back = list:GetPoint(1)
  assert(list:IsShown() and back == UI.questPanel.panel, "quest list not back in the panel")
  a.ns.UF:Set("worldmap", "options.questLog", false, "look")
  assert(not list:IsShown() and not UI.questPanel.panel:IsShown(), "panel shown with the option off")
end

return T
