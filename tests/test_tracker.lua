local T = {}

-- WatchFrame as WatchFrame.xml (build 18414) builds it.
local function boot(load, before)
  local a = load()
  local w, G = a.world, a.G
  local watch = w:MakeFrame("WatchFrame")
  watch.rect = { 1500, 300, 204, 500 }
  w:MakeFrame("WatchFrameHeader")
  local button = w:MakeFrame("WatchFrameCollapseExpandButton")
  button:SetNormalTexture("Interface\\Buttons\\UI-Panel-QuestHideButton")
  button:SetPushedTexture("Interface\\Buttons\\UI-Panel-QuestHideButton")
  G.WATCHFRAME_EXPANDEDWIDTH = 204
  G.WatchFrame_SetLine = function(line, anchor, offset, isHeader, text) line.text:SetText(text) end
  G.WatchFrame_Collapse = function() watch.collapsed = true end
  G.WatchFrame_Expand = function() watch.collapsed = nil end
  G.WatchFrame_Update = function() end
  local bags = w:MakeFrame("MainMenuBarBackpackButton")
  bags.rect = { 1800, 20, 40, 40 }
  if before then before(a) end
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

local function line(a, text)
  local l = a.world:MakeFrame()
  l.text = a.world:MakeFontString()
  a.G.WatchFrame_SetLine(l, nil, 0, false, text)
  return l
end

function T.tracker_placed_after_blizzard_moves_it(load)
  local a = boot(load)
  local watch = a.G.WatchFrame
  watch:ClearAllPoints()
  watch:SetPoint("TOPRIGHT", "MinimapCluster", "BOTTOMRIGHT", -15, 0)
  watch:SetPoint("BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -15, 85)
  local p, rel, rp, x, y = watch:GetPoint(1)
  assert(watch:GetNumPoints() == 1, "Blizzard's second point kept: tracker stretched")
  assert(p == "TOPRIGHT" and rp == "TOPRIGHT" and x == 0 and y == -310, "not at DFUI's default spot")
end

function T.tracker_fills_down_to_the_bags(load)
  local a = boot(load)
  a.ns.UF:Place("tracker")
  assert(a.G.WatchFrame:GetHeight() == 800 - 70, "height " .. tostring(a.G.WatchFrame:GetHeight()))
  a.ns.UF:Set("tracker", "options.autoHeight", false, "look")
  assert(a.G.WatchFrame:GetHeight() == 400, "fixed height not used")
end

function T.objective_counts_first(load)
  local a = boot(load)
  assert(line(a, "Prowler slain: 3/8").text:GetText() == "3/8 Prowler slain", "objective not reversed")
  assert(line(a, "Speak to Marshal").text:GetText() == "Speak to Marshal", "plain line changed")
  a.ns.UF:Set("tracker", "options.reverse", false, "look")
  assert(line(a, "Prowler slain: 3/8").text:GetText() == "Prowler slain: 3/8", "reversed with the option off")
end

function T.retail_header_and_arrows(load)
  local a = boot(load)
  local header = a.ns.TrackerUI.header
  assert(header and header:IsShown() and header:GetTexture():find("QuestTracker", 1, true), "no header art")
  local button = a.G.WatchFrameCollapseExpandButton
  assert(button:GetNormalTexture():GetTexture():find("QuestTracker", 1, true), "stock arrow kept")
  local before = { button:GetNormalTexture():GetTexCoord() }
  a.G.WatchFrame_Collapse()
  local after = { button:GetNormalTexture():GetTexCoord() }
  assert(before[1] ~= after[1] or before[3] ~= after[3], "arrow did not flip on collapse")
  a.ns.UF:Set("tracker", "options.header", false, "look")
  assert(not header:IsShown(), "header art shown with the option off")
end

function T.tracker_untouched_with_elvui(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "ElvUI" end end)
  assert(a.ns.TrackerUI.header == nil, "header made with ElvUI loaded")
  assert(line(a, "Prowler slain: 3/8").text:GetText() == "Prowler slain: 3/8", "lines changed with ElvUI")
end

-- BetterBlizzFrames: hide the objective tracker in arena (package E).
function T.tracker_hidden_in_arena(load)
  local a = boot(load)
  local watch = a.G.WatchFrame
  watch:Show()
  a.ns.UF:Set("tracker", "options.hideInArena", true, "look")
  a.G.IsInInstance = function() return 1, "arena" end
  a.world:Fire("PLAYER_ENTERING_WORLD")
  assert(not watch:IsShown(), "tracker shown in arena")
  watch:Show()
  assert(not watch:IsShown(), "Blizzard showed it again in arena")
  a.G.IsInInstance = function() return nil, "none" end
  a.world:Fire("PLAYER_ENTERING_WORLD")
  assert(watch:IsShown(), "tracker not back after arena")
end

return T
