local _, ns = ...

-- Main bar end caps, page arrows, XP and reputation bars. Atlas coordinates from
-- DragonUI's utils/atlas.lua (MIT, (c) NeticSoul); the art is Blizzard's.
local SHEET, FOREVER = "ActionBars\\uiactionbar2x_", "ActionBars\\uiactionbar2x_forever"
local BAR_WIDTH = 458

-- DragonUI's caps sit just outside the bar and 22 below it, sized to our 0.9 bar scale.
-- Both mirror each other; the page arrows sit past the right one (arrowsPast).
local function cap(texture, coords, w, h, side)
  local left = side == "left"
  return {
    texture = texture, texcoord = coords, size = { w, h }, layer = "OVERLAY",
    point = left and { "BOTTOMRIGHT", "ActionButton1", "BOTTOMLEFT", 0, -20 }
      or { "BOTTOMLEFT", "ActionButton12", "BOTTOMRIGHT", 0, -20 },
  }
end

local GRYPHON_L = cap(SHEET, { 1 / 512, 357 / 512, 209 / 1024, 543 / 1024 }, 83, 83, "left")
local GRYPHON_R = cap(SHEET, { 1 / 512, 357 / 512, 545 / 1024, 879 / 1024 }, 83, 83, "right")
local WYVERN_L = cap(FOREVER, { 1 / 1024, 481 / 1024, 283 / 1024, 563 / 1024 }, 111, 68, "left")
local WYVERN_R = cap(FOREVER, { 483 / 1024, 963 / 1024, 283 / 1024, 563 / 1024 }, 111, 68, "right")
local NO_CAPS = { capLeft = { hidden = true }, capRight = { hidden = true } }

-- Page arrows and number, centred x past ActionButton12's right edge.
local function arrowsAt(x)
  return {
    ActionBarUpButton = { point = { "CENTER", "ActionButton12", "RIGHT", x, 10 } },
    ActionBarDownButton = { point = { "CENTER", "ActionButton12", "RIGHT", x, -10 } },
    MainMenuBarPageNumber = { point = { "CENTER", "ActionButton12", "RIGHT", x, 0 } },
  }
end
local function arrowsPast(capWidth) return arrowsAt(capWidth + 9) end

local main = ns.UF.byKey.mainbar
main.defaults.options = main.defaults.options or {}
main.defaults.options.endCaps = "gryphon"
ns.Settings:Register("mainbar", {
  { key = "options.endCaps", kind = "select", label = "End caps", group = "visibility", scope = "look",
    choices = { { value = "gryphon", label = "Gryphons" }, { value = "wyvern", label = "Wyverns" },
      { value = "none", label = "None" } } },
})

-- Caps only frame one row of twelve; beside any other layout they would float.
local function capState()
  if ns.UF:Get("mainbar", "layout.columns") ~= 12 then return "off" end
  return ns.UF:Get("mainbar", "options.endCaps")
end

local STOCK = {}
for i = 0, 3 do
  STOCK[#STOCK + 1] = "MainMenuBarTexture" .. i
  STOCK[#STOCK + 1] = "MainMenuMaxLevelBar" .. i
end
STOCK[#STOCK + 1] = "MainMenuBarLeftEndCap"
STOCK[#STOCK + 1] = "MainMenuBarRightEndCap"

ns.UF:RegisterSkin({
  key = "mainbarart",
  module = "ActionBars",
  frame = "MainMenuBarArtFrame",
  select = capState,
  hide = STOCK,
  defaults = {
    pieces = { capLeft = GRYPHON_L, capRight = GRYPHON_R },
    variants = {
      gryphon = { pieces = {}, regions = arrowsPast(83) },
      wyvern = { pieces = { capLeft = WYVERN_L, capRight = WYVERN_R }, regions = arrowsPast(111) },
      none = { pieces = NO_CAPS, regions = arrowsAt(12) },
      off = { pieces = NO_CAPS, regions = arrowsAt(12) },
    },
    regions = {
      ActionBarUpButton = { size = { 14, 12 }, point = { "CENTER", "ActionButton12", "RIGHT", 12, 10 } },
      ActionBarDownButton = { size = { 14, 12 }, point = { "CENTER", "ActionButton12", "RIGHT", 12, -10 } },
      MainMenuBarPageNumber = { point = { "CENTER", "ActionButton12", "RIGHT", 12, 0 } },
    },
  },
})

-- The caps read the main bar's settings, so its changes repaint them.
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key)
    if key == "mainbar" and ns.UF.enabled then ns.UF:Restyle("mainbarart") end
  end)
end

-- Retail page arrows: one 14x12 cell per state on uiactionbar2x_.
local ARROWS = {
  ActionBarUpButton = { Normal = { 359, 393, 833, 861 }, Pushed = { 453, 487, 679, 707 },
    Highlight = { 453, 487, 709, 737 } },
  ActionBarDownButton = { Normal = { 463, 497, 605, 633 }, Pushed = { 463, 497, 545, 573 },
    Highlight = { 463, 497, 575, 603 } },
}

local function styleArrows()
  for name, states in pairs(ARROWS) do
    local button = _G[name]
    if button then button:SetHitRectInsets(0, 0, 0, 0) end
    for state, c in pairs(button and states or {}) do
      button["Set" .. state .. "Texture"](button, ns.UF.Media(SHEET))
      button["Get" .. state .. "Texture"](button):SetTexCoord(c[1] / 512, c[2] / 512, c[3] / 1024, c[4] / 1024)
    end
  end
end

-- 5.4.8 names its XP dividers and caps unlike 3.3.5, so every texture but the fill goes,
-- and DragonUI's retail track and frame (XP\uiexperiencebar) go behind and over it.
local TRACK_SHEET = "XP\\uiexperiencebar"
local KEEP = { ExhaustionLevelFillBar = true }
local tracked = {}

local function restyleTrack(bar)
  if not bar or tracked[bar] then return end
  local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
  for _, region in ipairs({ bar:GetRegions() }) do
    if region:GetObjectType() == "Texture" and region ~= fill and not KEEP[region:GetName() or ""] then
      region:SetAlpha(0)
    end
  end
  if not fill then return end
  local track = bar:CreateTexture(nil, "BACKGROUND")
  track:SetTexture(ns.UF.Media(TRACK_SHEET))
  track:SetTexCoord(0, 570 / 1024, 20 / 256, 29 / 256)
  track:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 0)
  track:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, 0)
  local frame = bar:CreateTexture(nil, "OVERLAY")
  frame:SetTexture(ns.UF.Media(TRACK_SHEET))
  frame:SetTexCoord(1 / 1024, 572 / 1024, 1 / 256, 18 / 256)
  frame:SetPoint("TOPLEFT", bar, "TOPLEFT", -3, 3)
  frame:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 3, -6)
  tracked[bar] = true
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if not ns.ActionBars:Active() then return end
  styleArrows()
  restyleTrack(_G.MainMenuExpBar)
  restyleTrack(_G.ReputationWatchBar)
  restyleTrack(_G.ReputationWatchStatusBar)
end)

local REP_TEX = {}
for i = 0, 3 do
  REP_TEX[#REP_TEX + 1] = "ReputationWatchBarTexture" .. i
  REP_TEX[#REP_TEX + 1] = "ReputationXPBarTexture" .. i
end

local UNDER_MAIN = { "TOPLEFT", "ActionButton1", "BOTTOMLEFT", 0, -4 }

ns.Settings:RegisterMovable({
  key = "xpbar",
  module = "ActionBars",
  frame = "MainMenuExpBar",
  watch = "MainMenuExpBar",
  placeHooks = { "ReputationWatchBar_Update" },
  defaults = {
    point = UNDER_MAIN, size = { BAR_WIDTH, 10 },
  },
}, "attached", "XP bar")

ns.Settings:RegisterMovable({
  key = "repbar",
  module = "ActionBars",
  frame = "ReputationWatchBar",
  stack = { on = { "xpbar" }, point = { "TOPLEFT", "BOTTOMLEFT", 0, -2 } },
  hide = REP_TEX,
  placeHooks = { "ReputationWatchBar_Update" },
  defaults = {
    point = UNDER_MAIN, size = { BAR_WIDTH, 10 },
    bars = { ReputationWatchStatusBar = { size = { BAR_WIDTH, 10 } } },
  },
}, "attached", "Reputation bar")

-- BetterBlizzFrames' quest XP bar and XP/rep bar texture, written fresh for 5.4.8. GetQuestLogRewardXP
-- reads the selected log entry, so each completed quest is selected in turn and the selection handed back.
local QuestXP = {}
ns.QuestXP = QuestXP
local TEXTURES = { smooth = "Interface\\TargetingFrame\\UI-StatusBar",
  raid = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill", flat = "Interface\\Buttons\\WHITE8X8" }
local QUEST_COLOR = { 0.85, 0.5, 0.12, 0.8 }
local xpSkin = ns.UF.byKey.xpbar
xpSkin.defaults.options = xpSkin.defaults.options or {}
xpSkin.defaults.options.questXP, xpSkin.defaults.options.texture = false, "default"
ns.Settings:Register("xpbar", {
  { key = "options.questXP", kind = "check", label = "Show XP from completed quests", group = "features",
    scope = "look" },
  { key = "options.texture", kind = "select", label = "Bar texture", group = "features", scope = "look",
    choices = function()
      local out = { { value = "default", label = "Blizzard" }, { value = "smooth", label = "Smooth" },
        { value = "raid", label = "Raid frame" }, { value = "flat", label = "Flat" } }
      for _, c in ipairs(ns.Media.Choices("statusbar", "")()) do
        if c.value ~= "" then out[#out + 1] = c end
      end
      return out
    end },
})
local function xpOpt(key) return ns.UF:Get("xpbar", "options." .. key) end

function QuestXP.Total()
  local total, selected = 0, GetQuestLogSelection()
  for i = 1, GetNumQuestLogEntries() do
    local _, _, _, _, isHeader, _, isComplete = GetQuestLogTitle(i)
    if not isHeader and isComplete == 1 then
      SelectQuestLogEntry(i)
      total = total + (GetQuestLogRewardXP() or 0)
    end
  end
  SelectQuestLogEntry(selected or 0)
  return total
end

function QuestXP:Update()
  local bar = _G.MainMenuExpBar
  if not bar then return end
  local on = ns.ActionBars:Active() and xpOpt("questXP")
  local max = on and UnitXPMax("player") or 0
  if max <= 0 then
    if self.texture then self.texture:Hide() end
    return
  end
  if not self.texture then
    self.texture = bar:CreateTexture(nil, "BORDER", nil, 2)
    self.texture:SetTexture(QUEST_COLOR[1], QUEST_COLOR[2], QUEST_COLOR[3], QUEST_COLOR[4])
  end
  local fill = math.min(1, (UnitXP("player") + self.Total()) / max)
  local tex = self.texture
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
  tex:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0)
  tex:SetWidth(math.max(1, bar:GetWidth() * fill))
  tex:Show()
end

local originalTex = {}
local function applyTexture()
  local choice = TEXTURES[xpOpt("texture")] or ns.Media.Path("statusbar", xpOpt("texture"))
  for _, name in ipairs({ "MainMenuExpBar", "ReputationWatchStatusBar" }) do
    local bar = _G[name]
    if bar and choice and ns.ActionBars:Active() then
      if originalTex[bar] == nil then originalTex[bar] = bar:GetStatusBarTexture():GetTexture() or false end
      bar:SetStatusBarTexture(choice)
    elseif bar and originalTex[bar] ~= nil then
      if originalTex[bar] then bar:SetStatusBarTexture(originalTex[bar]) end
      originalTex[bar] = nil
    end
  end
end

-- Quest log updates come in bursts; the sum runs once they settle.
local pending = CreateFrame("Frame")
QuestXP.pending = pending
pending:Hide()
pending:SetScript("OnUpdate", function(self, dt)
  self.wait = (self.wait or 0) - dt
  if self.wait > 0 then return end
  self:Hide()
  self.ran = GetTime()
  QuestXP:Update()
  self.ran = GetTime()
end)
-- Selecting entries may raise QUEST_LOG_UPDATE itself; updates within a second of our own pass are ours.
local function later()
  if not xpOpt("questXP") or GetTime() - (pending.ran or -10) < 1 then return end
  pending.wait = 0.5
  pending:Show()
end
for _, event in ipairs({ "QUEST_LOG_UPDATE", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP" }) do
  ns:RegisterEvent(event, later)
end
local function refresh()
  QuestXP:Update()
  applyTexture()
end
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key) if key == "xpbar" then refresh() end end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", refresh)
ns:RegisterEvent("PLAYER_LOGIN", refresh)
