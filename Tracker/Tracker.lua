local _, ns = ...

-- Blizzard's WatchFrame in DragonUI's tracker look (modules/objectivetracker.lua, MIT, (c) NeticSoul),
-- placed the way DragonflightUI places it on MoP (why not replaced: docs/superpowers/specs/2026-12-22-buffs-tracker-design.md).
local TrackerUI = ns:NewModule("TrackerUI", { enabled = true })
ns.TrackerUI = TrackerUI

local BLOCKERS = { "ElvUI" }
function TrackerUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function TrackerUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.Settings:RegisterMovable({
  key = "tracker", module = "TrackerUI", frame = "WatchFrame", guardDefault = true,
  defaults = { point = { "TOPRIGHT", "UIParent", "TOPRIGHT", 0, -310 },
    options = { header = true, reverse = true, autoHeight = true, height = 400, hideInArena = false } },
}, "screen", "Quest tracker")
ns.Settings:Register("tracker", {
  { key = "options.header", kind = "check", label = "Header art", group = "visibility", scope = "look" },
  { key = "options.hideInArena", kind = "check", label = "Hide in arena", group = "visibility", scope = "look" },
  { key = "options.reverse", kind = "check", label = "Counts first (3/8 Wolf)", group = "features", scope = "look" },
  { key = "options.autoHeight", kind = "check", label = "Fill down to the bags", group = "size", scope = "look" },
  { key = "options.height", kind = "slider", label = "Height (when not filling)", min = 200, max = 1000, step = 10,
    group = "size", scope = "look" },
})

local function opt(key) return ns.UF:Get("tracker", "options." .. key) end
local SHEET = "Tracker\\QuestTracker"
local function cell(l, r, t, b) return { l / 1024, r / 1024, t / 512, b / 512 } end
-- DragonUI's QuestTracker atlas cells (utils/atlas.lua), RetailUI's cut of Blizzard's tracker art.
local HEADER = cell(11, 571, 247, 317)
local COLLAPSE, COLLAPSE_DOWN = cell(951, 987, 59, 97), cell(905, 941, 121, 159)
local EXPAND, EXPAND_DOWN = cell(905, 941, 161, 199), cell(905, 941, 201, 239)
local MARGIN, MIN_HEIGHT = 30, 140

local function wide() return (WATCHFRAME_EXPANDEDWIDTH or 204) > 204 end

-- Room down to the bag bar (10 px above it) or 30 px from the bottom, DragonUI's screenRoom.
function TrackerUI:Height()
  if not opt("autoHeight") then return opt("height") end
  local top = WatchFrame:GetTop()
  if not top then return opt("height") end
  local scale = WatchFrame:GetEffectiveScale()
  local floor = MARGIN
  local bags = _G.MainMenuBarBackpackButton
  if bags and bags:IsShown() and bags:GetTop() then
    floor = math.max(floor, (bags:GetTop() + 10) * bags:GetEffectiveScale())
  end
  return math.max(MIN_HEIGHT, top - floor / scale)
end

function TrackerUI:Size()
  if not self.installed then return end
  local h = self:Height()
  local run = function() WatchFrame:SetHeight(h) end
  if WatchFrame:IsProtected() then ns.Secure:Run("tracker:height", run) else run() end
end

local function art(tex, coords)
  tex:SetTexture(ns.UF.Media(SHEET))
  tex:SetTexCoord(unpack(coords))
end

function TrackerUI:Arrow()
  local button = WatchFrameCollapseExpandButton
  local collapsed = WatchFrame.collapsed
  local size = wide() and 18 or 13
  button:SetSize(size, size + 1)
  art(button:GetNormalTexture(), collapsed and EXPAND or COLLAPSE)
  art(button:GetPushedTexture(), collapsed and EXPAND_DOWN or COLLAPSE_DOWN)
end

function TrackerUI:Header()
  local tex = self.header
  if not tex then return end
  local w = WATCHFRAME_EXPANDEDWIDTH or 204
  tex:SetSize(w, w / 8)
  if opt("header") then tex:Show() else tex:Hide() end
end

-- DragonUI's reverseObjective: "Wolf slain: 3/8" reads "3/8 Wolf slain", as on retail.
local function reverse(line, isHeader)
  if isHeader or not opt("reverse") then return end
  local name, count = (line.text:GetText() or ""):match("^(.-):%s*(%d+/%d+)$")
  if name then line.text:SetText(count .. " " .. name) end
end

function TrackerUI:Install()
  self.installed = true
  local header = WatchFrameHeader:CreateTexture(nil, "BACKGROUND")
  art(header, HEADER)
  header:SetAlpha(0.9)
  header:SetPoint("RIGHT", WatchFrameCollapseExpandButton, "RIGHT", 4, 0)
  self.header = header
  self:Header()
  self:Arrow()
  hooksecurefunc("WatchFrame_SetLine", function(line, _, _, isHeader) reverse(line, isHeader) end)
  hooksecurefunc("WatchFrame_Collapse", function() TrackerUI:Arrow() end)
  hooksecurefunc("WatchFrame_Expand", function() TrackerUI:Arrow() end)
  hooksecurefunc("WatchFrame_Update", function() TrackerUI:Header() end)
  self:Size()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if TrackerUI:Active() and _G.WatchFrameCollapseExpandButton then TrackerUI:Install() end
end)

-- BetterBlizzFrames' hide in arena. Quest item buttons make the tracker protected, so it waits out combat.
local function arenaHidden()
  return TrackerUI.installed and opt("hideInArena") and select(2, IsInInstance()) == "arena"
end
function TrackerUI:ArenaVisibility()
  ns.Secure:Run("tracker:arena", function()
    if arenaHidden() then
      WatchFrame:Hide()
      self.arenaHidden = true
    elseif self.arenaHidden then
      self.arenaHidden = nil
      WatchFrame:Show()
    end
  end)
  if not self.showHooked and self.installed then
    self.showHooked = true
    hooksecurefunc(WatchFrame, "Show", function() if arenaHidden() then TrackerUI:ArenaVisibility() end end)
  end
end
ns:RegisterEvent("PLAYER_ENTERING_WORLD", function() TrackerUI:ArenaVisibility() end)
ns:RegisterEvent("DISPLAY_SIZE_CHANGED", function() TrackerUI:Size() end)

hooksecurefunc(ns.UF, "Place", function(_, key)
  if key == "tracker" then TrackerUI:Size() end
end)
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key ~= "tracker" or not TrackerUI.installed then return end
  TrackerUI:ArenaVisibility()
  TrackerUI:Header()
  TrackerUI:Size()
  if WatchFrame_Update then WatchFrame_Update() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function()
  if TrackerUI.installed then
    TrackerUI:Header()
    TrackerUI:Size()
  end
end)
