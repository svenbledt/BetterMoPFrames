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
  a.ns.UF:Set("minimap", "options.zoneText", false, "look")
  assert(not a.G.MinimapZoneTextButton:IsShown(), "zone name shown with the option off (BBF hide title)")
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

-- Players 2026-12-22: the clock text was too small to read.
function T.clock_size_setting(load)
  local a = boot(load)
  local _, size = a.G.TimeManagerClockTicker:GetFont()
  assert(size == 9, "default clock size changed: " .. tostring(size))
  a.ns.UF:Set("minimap", "options.clockSize", 14, "look")
  local path, big = a.G.TimeManagerClockTicker:GetFont()
  assert(big == 14 and path == "Fonts\\FRIZQT__.TTF", "clock size not applied: " .. tostring(big))
  assert(a.G.TimeManagerClockButton:GetWidth() >= 14 * 3.5, "clock button too narrow for the bigger text")
  a.ns.UF:Reset("minimap")
  assert(select(2, a.G.TimeManagerClockTicker:GetFont()) == 9, "reset kept the big clock")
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
  c.box:GetScript("OnUpdate")(c.box, 0.2)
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

-- Retail queue eye (DragonflightUI LFG.mixin.lua flipbooks) on 5.4.8's QueueStatusMinimapButton ---------

local function fileExists(path)
  local f = io.open(path, "rb")
  if f then f:close() return true end
  return false
end

-- QueueStatusFrame.xml (18414): a 33px button on MinimapBackdrop, its Border texture and an EyeTemplate child.
local function eyeWorld(a)
  a.G.Minimap:SetSize(140, 140)
  local backdrop = a.world:MakeFrame("MinimapBackdrop")
  local button = a.G.CreateFrame("Button", "QueueStatusMinimapButton", backdrop)
  button:SetSize(33, 33)
  button:SetPoint("TOPLEFT", backdrop, "TOPLEFT", 22, -100)
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  button:CreateTexture("QueueStatusMinimapButtonBorder", "OVERLAY"):SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  local eye = a.G.CreateFrame("Frame", "QueueStatusMinimapButtonIcon", button)
  eye.texture = eye:CreateTexture("QueueStatusMinimapButtonIconTexture", "ARTWORK")
  eye.texture:SetTexture("Interface\\LFGFrame\\LFG-Eye")
  button.Eye = eye
  a.G.EyeTemplate_StartAnimating = function(e) e:SetScript("OnUpdate", function() end) end
  a.G.EyeTemplate_StopAnimating = function(e) e:SetScript("OnUpdate", nil) end
end

local function tick(a, seconds)
  local f = a.ns.MinimapEye.frame
  local run = f:GetScript("OnUpdate")
  if run then run(f, seconds) end
end

function T.queue_eye_gets_retail_flipbook(load)
  local a = boot(load, eyeWorld)
  local e, button = a.ns.MinimapEye, a.G.QueueStatusMinimapButton
  assert(e.frame and e.frame:IsShown(), "no retail eye")
  assert(a.G.QueueStatusMinimapButtonBorder:GetAlpha() == 0, "stock border still shown")
  assert(a.G.QueueStatusMinimapButtonIconTexture:GetAlpha() == 0, "stock eye still shown")
  assert(e.texture:GetTexture():find("groupfinder%-eye%-flipbook%-searching"), "eye not the retail flipbook")
  local p, rel, rp, x, y = button:GetPoint(1)
  assert(p == "CENTER" and rel == a.G.Minimap and rp == "CENTER" and x < 0 and y < 0, "eye not at the lower left")
  assert(button:GetNumPoints() == 1, "stock anchor kept")
  for _, name in ipairs({ "initial", "searching", "mouseover", "found-initial", "found-loop" }) do
    local rel2 = "Minimap/groupfinder-eye-flipbook-" .. name
    assert(fileExists("Media/" .. rel2 .. ".blp"), "missing " .. rel2)
  end
end

function T.queue_eye_follows_blizzard_start_and_stop(load)
  local a = boot(load, eyeWorld)
  local e, eye = a.ns.MinimapEye, a.G.QueueStatusMinimapButton.Eye
  assert(e.cur == "static" and not e.frame:GetScript("OnUpdate"), "eye animates before any queue")
  a.G.EyeTemplate_StartAnimating(eye)
  assert(e.cur == "searching" and e.frame:GetScript("OnUpdate"), "eye not searching when queued")
  local l0 = e.texture:GetTexCoord()
  tick(a, 0.5)
  local l1, r1, t1 = e.texture:GetTexCoord()
  assert(l1 ~= l0, "searching flipbook did not advance")
  assert(math.abs(l1 - 9 * 44 / 512) < 1e-6 and math.abs(t1 - 44 / 512) < 1e-6, "wrong flipbook cell at 0.5s")
  a.G.EyeTemplate_StopAnimating(eye)
  assert(e.cur == "static" and not e.frame:GetScript("OnUpdate"), "eye kept animating after Blizzard stopped it")
end

function T.queue_eye_ignores_other_eyes(load)
  local a = boot(load, eyeWorld)
  a.G.EyeTemplate_StartAnimating(a.G.CreateFrame("Frame"))
  assert(a.ns.MinimapEye.cur == "static", "another eye drove the minimap eye")
end

function T.queue_eye_found_on_proposal(load)
  local a = boot(load, eyeWorld)
  local e, eye = a.ns.MinimapEye, a.G.QueueStatusMinimapButton.Eye
  a.G.EyeTemplate_StartAnimating(eye)
  a.G.EyeTemplate_StopAnimating(eye)
  a.world:Fire("LFG_PROPOSAL_SHOW")
  assert(e.cur == "foundInit" and e.texture:GetTexture():find("found%-initial"), "no found animation")
  tick(a, 2.1)
  assert(e.cur == "found" and e.texture:GetTexture():find("found%-loop"), "found did not settle into its loop")
  a.G.EyeTemplate_StartAnimating(eye)
  a.world:Fire("LFG_PROPOSAL_FAILED")
  assert(e.cur == "searching", "eye not back to searching after a failed proposal")
end

function T.queue_eye_plays_intro_and_mouseover(load)
  local a = boot(load, eyeWorld)
  local e, button = a.ns.MinimapEye, a.G.QueueStatusMinimapButton
  button:Hide()
  button:Show()
  assert(e.cur == "initial", "no intro when the eye appears")
  a.G.EyeTemplate_StartAnimating(button.Eye)
  assert(e.cur == "initial", "intro cut short")
  tick(a, 1.6)
  assert(e.cur == "searching", "intro did not hand over to searching")
  button:GetScript("OnEnter")(button)
  assert(e.cur == "hover" and e.texture:GetTexture():find("mouseover"), "no mouseover eye")
  button:GetScript("OnLeave")(button)
  assert(e.cur == "searching", "mouseover did not end")
end

function T.queue_eye_option_off_restores_blizzard(load)
  local a = boot(load, eyeWorld)
  local e, button = a.ns.MinimapEye, a.G.QueueStatusMinimapButton
  a.ns.UF:Set("minimap", "options.queueEye", false, "look")
  assert(not e.frame:IsShown(), "retail eye still shown")
  assert(a.G.QueueStatusMinimapButtonBorder:GetAlpha() == 1, "stock border not back")
  assert(a.G.QueueStatusMinimapButtonIconTexture:GetAlpha() == 1, "stock eye not back")
  assert(button:GetHighlightTexture():GetAlpha() == 1, "stock highlight not back")
  local p, rel, _, x, y = button:GetPoint(1)
  assert(p == "TOPLEFT" and rel == a.G.MinimapBackdrop and x == 22 and y == -100, "stock spot not back")
  a.ns.UF:Set("minimap", "options.queueEye", true, "look")
  assert(e.frame:IsShown() and a.G.QueueStatusMinimapButtonBorder:GetAlpha() == 0, "retail eye not back")
end

function T.queue_eye_untouched_when_module_off(load)
  local a = boot(load, function(a)
    eyeWorld(a)
    a.G.IsAddOnLoaded = function(n) return n == "SexyMap" end
  end)
  assert(not a.ns.MinimapEye.frame, "retail eye built with the module off")
  assert(a.G.QueueStatusMinimapButtonBorder:GetAlpha() == 1, "stock border hidden with the module off")
  a.G.EyeTemplate_StartAnimating(a.G.QueueStatusMinimapButton.Eye)
end

-- DragonUI's addon button skin (minimap.lua ApplyAddonIconSkin) with DragonflightUI's gold ring ----------

-- LibDBIcon-1.0 r34 createButton: 31px button, 53px tracking border, background, 17px icon.
local function dbIcon(a, name, parent)
  local b = addonButton(a, name, parent)
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  local overlay = b:CreateTexture(nil, "OVERLAY")
  overlay:SetSize(53, 53)
  overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  overlay:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  local background = b:CreateTexture(nil, "BACKGROUND")
  background:SetSize(20, 20)
  background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  background:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -5)
  local icon = b:CreateTexture(nil, "ARTWORK")
  icon:SetSize(17, 17)
  icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
  icon:SetPoint("TOPLEFT", b, "TOPLEFT", 7, -6)
  icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
  b.icon, b.overlay, b.background = icon, overlay, background
  return b
end

local function ringWorld(a)
  collectorWorld(a)
  a.bars = dbIcon(a, "LibDBIcon10_Bars")
end

local function rings(button, art)
  local n, ring = 0, nil
  for _, t in ipairs({ button:GetRegions() }) do
    if (t:GetTexture() or ""):find(art or "Minimap\\border_buttons", 1, true) then n, ring = n + 1, t end
  end
  return n, ring
end

-- Owner screenshot 2026-12-22: DragonUI's addon buttons wear its thin ring (border_buttons, 23 px), not the
-- thick tracking border the collector toggle keeps.
function T.addon_buttons_get_dragonui_ring(load)
  local a = boot(load, ringWorld)
  local b = a.bars
  local n, ring = rings(b)
  assert(n == 1 and ring:IsShown(), "no DragonUI ring")
  assert(fileExists("Media/Minimap/border_buttons.tga"), "ring art missing")
  assert(ring:GetWidth() == 23, "ring not DragonUI's 23 px: " .. tostring(ring:GetWidth()))
  local p, rel, rp = ring:GetPoint(1)
  assert(p == "CENTER" and rel == b and rp == "CENTER", "ring not centred")
  assert(b.overlay:GetAlpha() == 0, "stock border still shown")
  local bp, brel, _, bx = b.background:GetPoint(1)
  assert(b.background:GetAlpha() == 1 and bp == "TOPLEFT" and brel == b and bx == 2,
    "LibDBIcon's dark disk not laid under the icon inside the ring")
  local l, r, t, bt = b.icon:GetTexCoord()
  assert(l == 0.1 and r == 0.9 and t == 0.1 and bt == 0.9, "icon not cropped like DragonUI")
  assert(b:GetWidth() == 21 and b:GetHeight() == 21, "button not DragonUI size")
  a.ns.MinimapCollector:Refresh()
  a.ns.MinimapCollector:Refresh()
  assert(rings(b) == 1, "ring added more than once")
end

function T.ring_skips_blizzard_buttons_and_pins(load)
  local a = boot(load, function(a)
    ringWorld(a)
    a.gather2 = dbIcon(a, "GatherMatePin7")
    a.queue = dbIcon(a, "QueueStatusMinimapButton")
  end)
  assert(rings(a.gather2) == 0 and a.gather2.overlay:GetAlpha() == 1, "map pin skinned")
  assert(rings(a.queue) == 0, "Blizzard button skinned")
end

function T.ring_on_buttons_outside_the_collector(load)
  local a = boot(load, ringWorld)
  a.ns.UF:Set("minimap", "options.collector", false, "look")
  assert(a.bars:GetParent() == a.G.Minimap, "button still in the box")
  local n, ring = rings(a.bars)
  assert(n == 1 and ring:IsShown(), "ring lost outside the collector")
end

function T.ring_keeps_icon_crop_after_libdbicon_recrops(load)
  local a = boot(load, ringWorld)
  a.bars.icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
  local l = a.bars.icon:GetTexCoord()
  assert(l == 0.1, "LibDBIcon's crop won")
end

function T.ring_option_off_restores_buttons(load)
  local a = boot(load, ringWorld)
  local b = a.bars
  a.ns.UF:Set("minimap", "options.buttonRing", false, "look")
  local _, ring = rings(b)
  assert(not ring:IsShown(), "ring still shown")
  assert(b.overlay:GetAlpha() == 1 and b.background:GetAlpha() == 1, "stock border not back")
  local l, r = b.icon:GetTexCoord()
  assert(l == 0.05 and r == 0.95, "icon crop not handed back")
  local p, _, _, x, y = b.icon:GetPoint(1)
  assert(p == "TOPLEFT" and x == 7 and y == -6, "icon spot not handed back")
  assert(b:GetWidth() == 31, "size not handed back")
  b.icon:SetTexCoord(0, 1, 0, 1)
  assert(b.icon:GetTexCoord() == 0, "crop guard still active after unskin")
  a.ns.UF:Set("minimap", "options.buttonRing", true, "look")
  assert(rings(b) == 1 and select(2, rings(b)):IsShown(), "ring not back")
end

function T.ring_untouched_when_module_off(load)
  local a = boot(load, function(a)
    ringWorld(a)
    a.G.IsAddOnLoaded = function(n) return n == "SexyMap" end
  end)
  assert(rings(a.bars) == 0 and a.bars.overlay:GetAlpha() == 1, "skinned with the module off")
end

-- Owner 2026-12-23 (screenshot): stray backgrounds spilled past buttons, square icons poked out of the ring,
-- the collector's own toggle looked wrong. DragonUI minimap_collector.lua is the reference for each.
function T.ring_shows_only_the_named_icon(load)
  local a = boot(load, function(a)
    ringWorld(a)
    local w = addonButton(a, "WIM3MinimapButton")
    local mask = w:CreateTexture(nil, "BACKGROUND")
    mask:SetSize(20, 20)
    mask:SetTexture("interface\\characterframe\\tempportraitalphamask")
    mask:SetPoint("TOPLEFT", w, "TOPLEFT", 6, -6)
    w:CreateTexture(nil, "OVERLAY"):SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    local icon = w:CreateTexture(nil, "BORDER")
    icon:SetTexture("Interface\\AddOns\\WIM\\Skins\\Default\\minimap")
    icon:SetPoint("TOPLEFT", w, "TOPLEFT", 6, -5)
    w.icon, a.wimMask = icon, mask
  end)
  -- WIM tints this disk and writes the unread count over it (MinimapIcon.lua): it must sit inside the ring.
  local p, rel, _, x, y = a.wimMask:GetPoint(1)
  assert(p == "TOPLEFT" and rel == a.G.WIM3MinimapButton and x == 2 and y == -2, "WIM's disk not inside the ring")
  assert(a.wimMask:GetWidth() == 17 or a.wimMask:GetNumPoints() == 2, "WIM's disk not the icon's size")
  assert(a.G.WIM3MinimapButton.icon:GetAlpha() == 1, "WIM's icon hidden")
  a.ns.UF:Set("minimap", "options.buttonRing", false, "look")
  p, _, _, x = a.wimMask:GetPoint(1)
  assert(x == 6 and a.wimMask:GetWidth() == 20, "backing disk not handed back")
end

function T.square_icons_fit_inside_the_ring(load)
  local a = boot(load, function(a)
    collectorWorld(a)
    local b = addonButton(a, "LibDBIcon10_State")
    b:SetNormalTexture("Interface\\Icons\\Spell_Nature_Rejuvenation")
    b:SetPushedTexture("Interface\\Icons\\Spell_Nature_Rejuvenation")
  end)
  local b = a.G.LibDBIcon10_State
  assert(b:GetWidth() == 21, "button not 21")
  local _, _, _, x = b:GetNormalTexture():GetPoint(1)
  assert(x == 2, "square icon drawn edge to edge: its corners stick out of the ring")
  local _, ring = rings(b)
  assert(ring:GetWidth() == 23, "ring not DragonUI's 23")
end

function T.collector_cells_like_dragonui(load)
  local a = boot(load, ringWorld)
  local c = a.ns.MinimapCollector
  local p, rel, rp, x, y = a.bars:GetPoint(1)
  assert(p == "TOPRIGHT" and rel == c.box and rp == "TOPRIGHT", "not placed from the box's right")
  assert(x == -9.5 and y == -9.5, "first button not centred in a 28px cell: " .. tostring(x))
  assert(c.box:GetWidth() == 2 * 28 + 12 and c.box:GetHeight() == 28 + 12, "box not DragonUI size")
end

function T.collector_slides_open_and_shut(load)
  local a = boot(load, ringWorld)
  local c = a.ns.MinimapCollector
  local full = c.box:GetWidth()
  c.toggle:Click()
  assert(c.box:IsShown() and c.box:GetAlpha() == 0, "box did not start faded")
  assert(math.abs(c.box:GetWidth() - full * 0.35) < 0.01, "box did not start narrow")
  c.box:GetScript("OnUpdate")(c.box, 0.2)
  assert(c.box:GetWidth() == full and c.box:GetAlpha() == 1, "box did not finish opening")
  assert(c.box:GetScript("OnUpdate") == nil, "animation left running")
  c.toggle:Click()
  assert(c.box:IsShown(), "box vanished without closing")
  c.box:GetScript("OnUpdate")(c.box, 0.2)
  assert(not c.box:IsShown() and c.box:GetWidth() == full, "box not shut, or width not put back")
end

function T.collector_toggle_wears_the_gold_ring(load)
  local a = boot(load, ringWorld)
  local t = a.ns.MinimapCollector.toggle
  local n, ring = rings(t, "minimap-trackingborder")
  assert(n == 1, "toggle has no gold ring")
  assert(ring:GetWidth() == 25 and ring:GetDrawLayer() == "OVERLAY", "ring not 25 over the icon")
end

return T
