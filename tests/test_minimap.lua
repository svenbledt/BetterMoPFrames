local T = {}

local FRAMES = { "MinimapCluster", "Minimap", "MinimapZoneTextButton", "MiniMapWorldMapButton", "GameTimeFrame",
  "MinimapZoomIn", "MinimapZoomOut", "MiniMapTracking", "MiniMapTrackingButton", "MiniMapMailFrame",
  "MiniMapInstanceDifficulty", "TimeManagerClockButton" }
local TEXTURES = { "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag", "MiniMapTrackingIcon",
  "MiniMapTrackingBackground", "MiniMapTrackingButtonBorder", "MiniMapMailBorder", "MiniMapMailIcon" }

local function boot(load, before)
  local a = load()
  for _, n in ipairs(FRAMES) do a.world:MakeFrame(n):Show() end
  for _, n in ipairs(TEXTURES) do a.world:MakeTexture(n):Show() end
  a.world:MakeFontString("MinimapZoneText")
  a.world:MakeFontString("TimeManagerClockTicker"):SetFont("Fonts\\FRIZQT__.TTF", 12, "")
  a.G.MinimapZoneText:SetFont("Fonts\\FRIZQT__.TTF", 12, "")
  local map = a.G.Minimap
  map.zoom = 0
  function map:SetZoom(z) self.zoom = z end
  function map:GetZoom() return self.zoom end
  function map:GetZoomLevels() return 6 end
  a.G.CalendarGetDate = function() return 3, 12, 22, 2026 end
  a.G.GameTimeFrame_OnClick = function() a.calendarOpened = true end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.minimap_gets_retail_border(load)
  local a = boot(load)
  local border = a.ns.MinimapUI.border
  assert(border and border:GetTexture():find("uiminimap2x", 1, true), "no retail border")
  local w, h = border:GetSize()
  assert(w == 156 and h == 162, "border not retail size")
end

function T.minimap_stock_art_hidden(load)
  local a = boot(load)
  for _, n in ipairs({ "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag", "MiniMapWorldMapButton", "GameTimeFrame" }) do
    assert(not a.G[n]:IsShown(), n .. " still shown")
  end
  a.G.MinimapNorthTag:Show()
  assert(not a.G.MinimapNorthTag:IsShown(), "north tag came back")
end

function T.minimap_info_bar_holds_zone_text(load)
  local a = boot(load)
  local bar = a.ns.MinimapUI.bar
  assert(bar, "no info bar")
  local _, rel = a.G.MinimapZoneTextButton:GetPoint(1)
  assert(rel == bar, "zone text not on the bar")
  local _, rel2 = a.G.TimeManagerClockButton:GetPoint(1)
  assert(rel2 == bar, "clock not on the bar")
  local _, rel3 = a.G.MiniMapTracking:GetPoint(1)
  assert(rel3 == bar, "tracking not beside the bar")
end

function T.minimap_calendar_shows_day_and_opens(load)
  local a = boot(load)
  local cal = a.ns.MinimapUI.calendar
  assert(cal and cal.day:GetText() == "22", "calendar day wrong: " .. tostring(cal and cal.day:GetText()))
  cal:Click()
  assert(a.calendarOpened, "calendar click did nothing")
end

function T.minimap_wheel_zooms(load)
  local a = boot(load)
  local map = a.G.Minimap
  map:GetScript("OnMouseWheel")(map, 1)
  assert(map:GetZoom() == 1, "wheel up did not zoom in")
  map:GetScript("OnMouseWheel")(map, -1)
  assert(map:GetZoom() == 0, "wheel down did not zoom out")
  a.ns.UF:Set("minimap", "options.wheel", false, "look")
  map:GetScript("OnMouseWheel")(map, 1)
  assert(map:GetZoom() == 0, "wheel zoomed with the option off")
end

function T.minimap_options_toggle_pieces(load)
  local a = boot(load)
  a.ns.UF:Set("minimap", "options.clock", false, "look")
  assert(not a.G.TimeManagerClockButton:IsShown(), "clock shown with the option off")
  a.ns.UF:Set("minimap", "options.zoom", false, "look")
  assert(not a.G.MinimapZoomIn:IsShown(), "zoom shown with the option off")
  a.ns.UF:Set("minimap", "options.calendar", false, "look")
  assert(not a.ns.MinimapUI.calendar:IsShown(), "calendar shown with the option off")
  assert(a.ns:SetProfile("B"))
  assert(a.G.TimeManagerClockButton:IsShown(), "new profile kept the clock hidden")
end

function T.minimap_untouched_when_module_off(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "SexyMap" end end)
  assert(a.G.MinimapBorder:IsShown(), "restyled with SexyMap loaded")
  assert(not a.ns.MinimapUI.border, "border built with the module off")
end

-- Owner screenshot 2026-12-22: the bar sat above the screen. Stock Minimap top is 22 below the cluster
-- top; the bar's top is 14 + 18 above the Minimap, so the cluster must sit at least 10 + margin down.
function T.minimap_bar_on_screen_by_default(load)
  local a = boot(load)
  local _, _, rp, _, y = a.G.MinimapCluster:GetPoint(1)
  assert(rp == "TOPRIGHT", "minimap not placed from the top right")
  assert(y - 22 + 14 + 18 <= -4, "info bar above the screen top: y=" .. tostring(y))
end

-- Owner 2026-12-22: wants a gap between the calendar and the screen edge. The calendar ends about 2px
-- right of the cluster (map centre +9, bar half 70, gap 1, button 18 against the cluster's half width 96).
function T.calendar_keeps_gap_to_screen_edge(load)
  local a = boot(load)
  local _, _, _, x = a.G.MinimapCluster:GetPoint(1)
  assert(x + 2 <= -6, "calendar too close to the screen edge: x=" .. tostring(x))
end

-- Owner 2026-12-22: clock text sat off the bar's vertical centre.
function T.clock_text_centred_on_bar(load)
  local a = boot(load)
  local p, rel, rp, _, y = a.G.TimeManagerClockTicker:GetPoint(1)
  assert(rel == a.G.TimeManagerClockButton and p == "CENTER" and rp == "CENTER" and y == 0, "clock text not centred")
  local cp, _, crp, _, cy = a.G.TimeManagerClockButton:GetPoint(1)
  assert(cp == "RIGHT" and crp == "RIGHT" and cy == 0, "clock not centred on the bar")
end

-- Review 2026-12-22: Blizzard re-anchoring MinimapCluster must not win in the default spot.
function T.minimap_pieces_survive_updates(load)
  local a = boot(load)
  local cluster = a.G.MinimapCluster
  cluster:SetPoint("TOPRIGHT", a.G.UIParent, "TOPRIGHT", 0, 0)
  local _, _, _, x, y = cluster:GetPoint(1)
  assert(cluster:GetNumPoints() == 1 and x == -10 and y == -16, "Blizzard's anchor won: " .. tostring(x) .. "," .. tostring(y))
end

-- DragonUI minimap_ping.lua: the pinger's name in class colour; 5.4.8 sends MINIMAP_PING unit, x, y.
local function pingWorld(a)
  a.G.RAID_CLASS_COLORS = { MAGE = { r = 0.41, g = 0.8, b = 0.94 } }
  a.G.UnitIsUnit = function(u1, u2) return u1 == u2 end
  a.G.UnitName = function(unit) return unit == "party1" and "Jaina" or "Tester" end
  a.G.UnitClass = function(unit) if unit == "party1" then return "Mage", "MAGE" end return "Warrior", "WARRIOR" end
  a.G.Minimap:SetSize(140, 140)
end

function T.ping_shows_pinger_name_in_class_colour(load)
  local a = boot(load, pingWorld)
  a.world:Fire("MINIMAP_PING", "party1", 0.5, -0.25)
  local label = a.ns.MinimapPing.label
  assert(label and label:IsShown() and label:GetText() == "Jaina", "no pinger name")
  local r, g, b = label:GetTextColor()
  assert(r == 0.41 and g == 0.8 and b == 0.94, "name not class coloured")
  local p, rel, rp, x, y = label:GetPoint(1)
  assert(p == "TOP" and rel == a.G.Minimap and rp == "CENTER" and x == 70 and y == -35 - 12, "label not at the ping")
end

function T.ping_by_self_or_option_off_shows_nothing(load)
  local a = boot(load, pingWorld)
  a.world:Fire("MINIMAP_PING", "party1", 0, 0)
  a.world:Fire("MINIMAP_PING", "player", 0, 0)
  assert(not a.ns.MinimapPing.label:IsShown(), "own ping kept the old name")
  a.ns.UF:Set("minimap", "options.ping", false, "look")
  a.world:Fire("MINIMAP_PING", "party1", 0, 0)
  assert(not a.ns.MinimapPing.label:IsShown(), "name shown with the option off")
end

function T.ping_name_fades_after_the_ping(load)
  local a = boot(load, pingWorld)
  a.world.time = 10
  a.world:Fire("MINIMAP_PING", "party1", 0, 0)
  local timer = a.ns.MinimapPing.timer
  a.world.time = 14
  timer:GetScript("OnUpdate")(timer, 4)
  assert(a.ns.MinimapPing.label:IsShown(), "name gone before the ping")
  a.world.time = 16
  timer:GetScript("OnUpdate")(timer, 2)
  assert(not a.ns.MinimapPing.label:IsShown(), "name outlived the ping")
end

-- DragonUI minimap_collector.lua: named addon buttons on the minimap move into a pop-out box.
local function addonButton(a, name, parent)
  local b = a.G.CreateFrame("Button", name, parent or a.G.Minimap)
  b:SetScript("OnClick", function() end)
  b:SetPoint("CENTER", a.G.Minimap, "CENTER", 50, 50)
  b:SetSize(31, 31)
  return b
end

local function collectorWorld(a)
  a.G.Minimap:SetSize(140, 140)
  addonButton(a, "LibDBIcon10_Foo")
  addonButton(a, "QueueStatusMinimapButton")
  a.pin = addonButton(a, nil)
  a.gather = addonButton(a, "GatherMatePin12")
end

function T.collector_gathers_named_addon_buttons(load)
  local a = boot(load, collectorWorld)
  local c, b = a.ns.MinimapCollector, a.G.LibDBIcon10_Foo
  assert(c.box and b:GetParent() == c.box, "addon button not collected")
  assert(not c.box:IsShown(), "box open at login")
  for _, other in ipairs({ a.G.QueueStatusMinimapButton, a.pin, a.gather }) do
    assert(other:GetParent() == a.G.Minimap, "collected a Blizzard button or a map pin")
  end
  c.toggle:Click()
  assert(c.box:IsShown() and b:IsShown(), "left-click did not open the box")
  c.toggle:Click()
  assert(not c.box:IsShown(), "second click did not close the box")
end

function T.collector_keeps_buttons_when_their_addon_moves_them(load)
  local a = boot(load, collectorWorld)
  local c, b = a.ns.MinimapCollector, a.G.LibDBIcon10_Foo
  b:ClearAllPoints()
  b:SetPoint("CENTER", a.G.Minimap, "CENTER", -40, 10)
  local _, rel = b:GetPoint(1)
  assert(rel == c.box and b:GetNumPoints() == 1, "the addon pulled its button out of the box")
end

function T.collector_off_gives_buttons_back(load)
  local a = boot(load, collectorWorld)
  local c, b = a.ns.MinimapCollector, a.G.LibDBIcon10_Foo
  a.ns.UF:Set("minimap", "options.collector", false, "look")
  assert(b:GetParent() == a.G.Minimap, "button not handed back")
  local _, rel, _, x, y = b:GetPoint(1)
  assert(rel == a.G.Minimap and x == 50 and y == 50, "button not back at its spot")
  assert(not c.toggle:IsShown(), "toggle shown with the option off")
  a.ns.UF:Set("minimap", "options.collector", true, "look")
  assert(b:GetParent() == c.box and c.toggle:IsShown(), "not collected again")
end

function T.collector_toggle_sits_on_the_rim(load)
  local a = boot(load, collectorWorld)
  local t = a.ns.MinimapCollector.toggle
  local p, rel, rp, x, y = t:GetPoint(1)
  assert(p == "CENTER" and rel == a.G.Minimap and rp == "CENTER", "toggle not on the minimap")
  local r = math.sqrt(x * x + y * y)
  assert(r > 50 and r < 80 and x < 0 and y < 0, "toggle not at 203 degrees on the rim")
end

function T.collector_skips_hidden_buttons_until_shown(load)
  local a = boot(load, function(a)
    collectorWorld(a)
    addonButton(a, "LibDBIcon10_Off"):Hide()
  end)
  local c, off = a.ns.MinimapCollector, a.G.LibDBIcon10_Off
  assert(off:GetParent() == a.G.Minimap, "hidden button collected")
  off:Show()
  assert(off:GetParent() == c.box and not off:IsShown(), "shown button not collected")
end

-- BetterBlizzFrames minimap options (package E) --------------------------------------------------

local function enterArena(a, on)
  a.G.IsInInstance = function() return on and 1 or nil, on and "arena" or "none" end
  a.world:Fire("PLAYER_ENTERING_WORLD")
end

function T.minimap_hides_always_or_in_arena(load)
  local a = boot(load)
  local cluster = a.G.MinimapCluster
  a.ns.UF:Set("minimap", "options.hideInArena", true, "look")
  assert(cluster:IsShown(), "hidden outside arena")
  enterArena(a, true)
  assert(not cluster:IsShown(), "shown in arena")
  enterArena(a, false)
  assert(cluster:IsShown(), "not back after arena")
  a.ns.UF:Set("minimap", "options.hide", true, "look")
  assert(not cluster:IsShown(), "shown with hide on")
  a.ns.UF:Set("minimap", "options.hide", false, "look")
  assert(cluster:IsShown(), "not back with hide off")
end

function T.minimap_unclamp(load)
  local a = boot(load, function(a)
    a.G.MinimapCluster:SetClampedToScreen(true)
    a.G.Minimap:SetClampedToScreen(true)
  end)
  a.ns.UF:Set("minimap", "options.unclamp", true, "look")
  assert(not a.G.MinimapCluster:IsClampedToScreen() and not a.G.Minimap:IsClampedToScreen(), "still clamped")
  a.ns.UF:Set("minimap", "options.unclamp", false, "look")
  assert(a.G.MinimapCluster:IsClampedToScreen(), "clamp not handed back")
end

return T
