local _, ns = ...

-- Quest marks, combo points, totem icons and a larger click area (DragonUI's quest, combo, totem and
-- clickbox features, MIT), drawn in the same 0.1 s pass as the target border.
local Extras = {}
ns.PlateExtras = Extras

ns.UF:RegisterSkin({ key = "plateExtras", module = "Nameplates", label = "Marks and click area",
  defaults = { options = { quest = true, combo = true, totems = true, click = true },
    size = { clickWidth = 160, clickHeight = 45 } } })
ns.Settings:Register("plateExtras", {
  { key = "options.quest", kind = "check", label = "Quest marks on quest mobs (off with Questie)", group = "features",
    scope = "look" },
  { key = "options.combo", kind = "check", label = "Combo points on the target", group = "features", scope = "look" },
  { key = "options.totems", kind = "check", label = "Totems as icons", group = "features", scope = "look" },
  { key = "options.click", kind = "check", label = "Larger click area", group = "features", scope = "look" },
  { key = "size.clickWidth", kind = "slider", label = "Click area width", min = 100, max = 250, step = 1, group = "size",
    scope = "look" },
  { key = "size.clickHeight", kind = "slider", label = "Click area height", min = 20, max = 80, step = 1, group = "size",
    scope = "look" },
})
local function get(path) return ns.UF:Get("plateExtras", path) end

local QUEST_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local COMBO = "Interface\\ComboFrame\\ComboPoint"
-- MoP totem summon spells (checked in the 5.4.8 spell data); names come localised from GetSpellInfo.
local TOTEM_SPELLS = { 2062, 2484, 2894, 3599, 5394, 8143, 8177, 8190, 16190, 51485, 98008, 108269, 108270,
  108273, 108280, 120668 }

local questNames, tipNames, totems = {}, {}, nil

-- Unfinished kill objectives read "<Name> slain: n/m" on the English client; several mobs share one.
local openItems = ""
function Extras:ReadQuests()
  questNames = {}
  local items = ""
  -- Headers have no objectives, so no header test (GetQuestLogTitle's fields differ across clients).
  for i = 1, GetNumQuestLogEntries() do
    for j = 1, GetNumQuestLeaderBoards(i) do
      local text, kind, finished = GetQuestLogLeaderBoard(j, i)
      if kind ~= "monster" and not finished and text then items = items .. "|" .. (text:match("^(.-):") or text) end
      local names = kind == "monster" and not finished and text and text:match("^(.-) slain:")
      if names then
        -- "Prowler or Forest Wolf", "Kobold, Murloc or Gnoll": one mark per mob.
        names = names:gsub(" or ", ","):gsub(", ", ",")
        for name in names:gmatch("[^,]+") do questNames[name] = true end
      end
    end
  end
  -- An item objective finished, added or dropped: what tooltips taught may be stale (counts alone don't count).
  if items ~= openItems then
    openItems = items
    wipe(tipNames)
  end
end

-- Loot objectives never name the mob; its tooltip lists them ("Torn Murloc Fin: 0/8"), so a hovered
-- mob's name is learnt (and dropped once its objectives are done).
function Extras:ReadTooltip(tip)
  local name, unit = tip:GetUnit()
  if not name or not unit or UnitIsPlayer(unit) then return end
  local open = nil
  for i = 2, tip:NumLines() do
    local line = _G["GameTooltipTextLeft" .. i]
    if line then
      local have, need = (line:GetText() or ""):match(":%s*(%d+)/(%d+)%s*$")
      if have and tonumber(have) < tonumber(need) then open = true end
    end
  end
  tipNames[name] = open
end

function Extras:Totem(p)
  if not get("options.totems") then return nil end
  if not totems then
    totems = {}
    for _, id in ipairs(TOTEM_SPELLS) do
      local name, _, icon = GetSpellInfo(id)
      if name then totems[name] = icon end
    end
  end
  return totems[p.name:GetText() or ""]
end

-- Questie draws its own (better informed) quest icons on plates.
local function quest(plate, p)
  local name = p.name:GetText() or ""
  local on = get("options.quest") and not IsAddOnLoaded("Questie") and (questNames[name] or tipNames[name])
  if on and not p.quest then
    p.quest = p.art:CreateTexture(nil, "OVERLAY")
    p.quest:SetTexture(QUEST_ICON)
    p.quest:SetSize(14, 14)
    p.quest:SetPoint("LEFT", p.health, "RIGHT", 4, 0)
  end
  if p.quest then
    if on then p.quest:Show() else p.quest:Hide() end
  end
end

local function combo(p, isTarget)
  local points = (get("options.combo") and isTarget) and GetComboPoints("player", "target") or 0
  if points > 0 and not p.comboFrame then
    p.comboFrame = CreateFrame("Frame", nil, p.bars)
    p.comboFrame:SetSize(5 * 12, 16)
    p.combo = {}
    for i = 1, 5 do
      local bg = p.comboFrame:CreateTexture(nil, "ARTWORK")
      bg:SetTexture(COMBO)
      bg:SetTexCoord(0, 0.375, 0, 1)
      bg:SetSize(12, 16)
      bg:SetPoint("LEFT", p.comboFrame, "LEFT", (i - 1) * 12, 0)
      bg.lit = p.comboFrame:CreateTexture(nil, "OVERLAY")
      bg.lit:SetTexture(COMBO)
      bg.lit:SetTexCoord(0.375, 0.5625, 0, 1)
      bg.lit:SetSize(8, 16)
      bg.lit:SetPoint("TOPLEFT", bg, "TOPLEFT", 2, 0)
      p.combo[i] = bg
      local dark = ns.DarkMode
      if dark and dark.applied and dark:Opt("nameplates") then dark.Paint(bg) end
    end
  end
  if not p.comboFrame then return end
  if points == 0 then
    p.comboFrame:Hide()
    return
  end
  p.comboFrame:ClearAllPoints()
  p.comboFrame:SetPoint("TOP", p.health, "BOTTOM", 0, -(p.cast:GetHeight() + 4))
  p.comboFrame:Show()
  for i, point in ipairs(p.combo) do
    if i <= points then point.lit:Show() else point.lit:Hide() end
  end
end

local function totem(plate, p)
  local icon = Extras:Totem(p)
  if icon and not p.totem then
    p.totem = plate:CreateTexture(nil, "OVERLAY")
    p.totem:SetSize(24, 24)
    p.totem:SetPoint("CENTER", p.health, "CENTER", 0, 0)
  end
  if p.totem then
    if icon then
      p.totem:SetTexture(icon)
      p.totem:Show()
    else
      p.totem:Hide()
    end
  end
end

-- The plate frame is the click box; plates can't be resized in combat on later clients, so not then.
local function click(plate, p)
  if InCombatLockdown() then return end
  p.nativeW = p.nativeW or plate:GetWidth()
  p.nativeH = p.nativeH or plate:GetHeight()
  local on = get("options.click")
  local w = on and get("size.clickWidth") or p.nativeW
  local h = on and get("size.clickHeight") or p.nativeH
  if math.abs(plate:GetWidth() - w) > 0.5 or math.abs(plate:GetHeight() - h) > 0.5 then plate:SetSize(w, h) end
end

function Extras:Update(plate, p, isTarget)
  if not p.art then return end
  quest(plate, p)
  combo(p, isTarget)
  totem(plate, p)
  click(plate, p)
end

function Extras:Sync()
  local target = ns.PlateStyle.target
  for plate, p in pairs(ns.Nameplates.plates) do
    if plate:IsShown() then self:Update(plate, p, plate == target) end
  end
end
hooksecurefunc(ns.PlateStyle, "Sync", function() Extras:Sync() end)

local function refresh()
  totems = nil
  Extras:Sync()
end
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "plateExtras" then
    refresh()
    ns.PlateStyle:Refresh()
  end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", refresh)
ns:RegisterEvent("QUEST_LOG_UPDATE", function()
  if ns.Nameplates.active then Extras:ReadQuests() end
end)
ns:RegisterEvent("PLAYER_LOGIN", function()
  if not ns.Nameplates.active then return end
  Extras:ReadQuests()
  GameTooltip:HookScript("OnTooltipSetUnit", function(tip) Extras:ReadTooltip(tip) end)
end)

