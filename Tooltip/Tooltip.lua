local _, ns = ...

-- Retail-style tooltip on Blizzard's own GameTooltip; feature list from DragonUI's tooltip.lua (MIT).
local TooltipUI = ns:NewModule("TooltipUI", { enabled = true })
ns.TooltipUI = TooltipUI

local BLOCKERS = { "TipTac", "TinyTooltip", "ElvUI" }
function TooltipUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function TooltipUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

-- The editor moves this; Blizzard's default tooltip spot is re-pointed onto it.
local anchor = CreateFrame("Frame", "BetterMoPFramesTooltipAnchor", UIParent)
anchor:SetSize(200, 60)

ns.Settings:RegisterMovable({
  key = "tooltip", module = "TooltipUI", frame = "BetterMoPFramesTooltipAnchor",
  defaults = { point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -100, 140 },
    options = { skin = true, classColors = true, health = true, target = true, cursor = false, ids = true,
      caster = true, reaction = false, levelColor = false, guildColor = false, hideFaction = false, hidePvp = false,
      hideHealth = false, hideInCombat = false, hideInArena = false } },
}, "screen", "Tooltip")
ns.Settings:Register("tooltip", {
  { key = "options.skin", kind = "check", label = "Retail look (needs /reload)", group = "features", scope = "look" },
  { key = "options.classColors", kind = "check", label = "Class-coloured name and border", group = "features",
    scope = "look" },
  { key = "options.health", kind = "check", label = "Class-coloured health bar", group = "features", scope = "look" },
  { key = "options.target", kind = "check", label = "Show the unit's target", group = "features", scope = "look" },
  { key = "options.cursor", kind = "check", label = "Tooltip at the mouse", group = "features", scope = "look" },
  { key = "options.ids", kind = "check", label = "Spell IDs", group = "features", scope = "look" },
  { key = "options.caster", kind = "check", label = "Who cast a buff", group = "features", scope = "look" },
  { key = "options.reaction", kind = "check", label = "NPC names in their reaction colour", group = "color",
    scope = "look" },
  { key = "options.levelColor", kind = "check", label = "Level in its difficulty colour", group = "color",
    scope = "look" },
  { key = "options.guildColor", kind = "check", label = "Green guild name", group = "color", scope = "look" },
  { key = "options.hideFaction", kind = "check", label = "Hide the faction line", group = "visibility",
    scope = "look" },
  { key = "options.hidePvp", kind = "check", label = "Hide the PvP line", group = "visibility", scope = "look" },
  { key = "options.hideHealth", kind = "check", label = "Hide the health bar", group = "visibility", scope = "look" },
  { key = "options.hideInCombat", kind = "check", label = "Hide tooltips in combat", group = "visibility",
    scope = "look" },
  { key = "options.hideInArena", kind = "check", label = "Hide tooltips in arena", group = "visibility",
    scope = "look" },
})

local function opt(key) return ns.UF:Get("tooltip", "options." .. key) end
local SKINNED = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2" }
local BACKDROP = { bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
  edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 } }
local BG = { 0.06, 0.06, 0.08, 0.92 }
local EDGE = { 0.6, 0.6, 0.6 }

local function classColor(unit)
  if not UnitIsPlayer(unit) then return nil end
  local _, class = UnitClass(unit)
  return class and _G["RAID_CLASS_COLORS"][class]
end

local function hex(c) return ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) end

local function tipUnit(tt)
  local _, unit = tt:GetUnit()
  if not unit and UnitExists("mouseover") then unit = "mouseover" end
  if unit and UnitExists(unit) then return unit end
end

local GUILD = { 0.25, 1, 0.25 }

local function hideLine(line)
  line:SetText("")
  line:Hide()
end

-- The client writes unit lines itself, so each is recognised by the 5.4.8 strings it is built from.
local function tweakLines(tt, unit)
  local guild, level = GetGuildInfo(unit), UnitLevel(unit)
  local levelWord, pvp = _G["LEVEL"], _G["PVP"]
  local factions = { [_G["FACTION_ALLIANCE"] or ""] = true, [_G["FACTION_HORDE"] or ""] = true }
  local name = tt:GetName()
  for i = 2, tt:NumLines() do
    local line = _G[name .. "TextLeft" .. i]
    local text = line and line:GetText()
    if text and text ~= "" then
      if guild and opt("guildColor") and (text == guild or text == "<" .. guild .. ">") then
        line:SetTextColor(GUILD[1], GUILD[2], GUILD[3])
      elseif levelWord and opt("levelColor") and text:find("^" .. levelWord .. " ") then
        local c = _G["GetQuestDifficultyColor"]((level and level > 0) and level or 999)
        line:SetText((text:gsub("^(" .. levelWord .. " %S+)", hex(c) .. "%1|r", 1)))
      elseif opt("hideFaction") and factions[text] then
        hideLine(line)
      elseif pvp and opt("hidePvp") and text == pvp then
        hideLine(line)
      end
    end
  end
end

local function reactionColor(unit)
  if UnitIsPlayer(unit) or not opt("reaction") then return nil end
  if UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) then return { r = 0.6, g = 0.6, b = 0.6 } end
  local reaction = UnitReaction(unit, "player")
  return reaction and _G["FACTION_BAR_COLORS"][reaction]
end

local function onUnit(tt)
  local unit = tipUnit(tt)
  if not unit then return end
  tweakLines(tt, unit)
  local npc = reactionColor(unit)
  if npc then
    _G["GameTooltipTextLeft1"]:SetTextColor(npc.r, npc.g, npc.b)
    if TooltipUI.skinned then tt:SetBackdropBorderColor(npc.r, npc.g, npc.b) end
  end
  local c = classColor(unit)
  if c and opt("classColors") then
    _G["GameTooltipTextLeft1"]:SetTextColor(c.r, c.g, c.b)
    if TooltipUI.skinned then tt:SetBackdropBorderColor(c.r, c.g, c.b) end
  end
  TooltipUI.barColor = c and opt("health") and c or nil
  if TooltipUI.barColor then _G["GameTooltipStatusBar"]:SetStatusBarColor(c.r, c.g, c.b) end
  local target = unit .. "target"
  if opt("target") and UnitExists(target) then
    local tc = classColor(target)
    tt:AddLine("Target: " .. (tc and hex(tc) or "|cffffffff") .. tostring(UnitName(target)) .. "|r", 0.7, 0.7, 0.7)
    tt:Show()
  end
end

-- Other ID addons may have put the number on the tooltip already.
local function alreadyShown(tt, id)
  local name, needle = tt:GetName(), tostring(id)
  for i = 1, tt:NumLines() do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
      local line = _G[name .. side .. i]
      local text = line and line:GetText()
      if text and (" " .. text .. " "):find("%D" .. needle .. "%D") then return true end
    end
  end
end

local function addId(tt, id)
  if opt("ids") and id and not alreadyShown(tt, id) then
    tt:AddLine("Spell ID: |cffffffff" .. id .. "|r", 0.7, 0.7, 0.7)
    tt:Show()
  end
end

local function onAura(tt, unit, index, filter)
  local _, _, _, _, _, _, _, caster, _, _, id = UnitAura(unit, index, filter)
  if opt("caster") and caster and UnitExists(caster) then
    local c = classColor(caster)
    tt:AddLine("Cast by " .. (c and hex(c) or "|cffffffff") .. tostring(UnitName(caster)) .. "|r", 0.7, 0.7, 0.7)
    tt:Show()
  end
  addId(tt, id)
end

-- Dark mode (DarkMode/) supplies a dark edge while it is on; class and reaction colours still win.
local function edge()
  return ns.DarkMode and ns.DarkMode:TooltipEdge() or EDGE
end

local function skin(tt)
  tt:SetBackdrop(BACKDROP)
  tt:SetBackdropColor(BG[1], BG[2], BG[3], BG[4])
  local e = edge()
  tt:SetBackdropBorderColor(e[1], e[2], e[3])
  tt:HookScript("OnShow", function(self) self:SetBackdropColor(BG[1], BG[2], BG[3], BG[4]) end)
  tt:HookScript("OnTooltipCleared", function(self)
    local c = edge()
    self:SetBackdropBorderColor(c[1], c[2], c[3])
  end)
end

local function styleBar()
  local bar = _G["GameTooltipStatusBar"]
  if not bar then return end
  bar:SetHeight(6)
  ns.Media.Use(function() bar:SetStatusBarTexture(ns.Media.Bar("Interface\\TargetingFrame\\UI-StatusBar")) end)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(bar)
  bg:SetTexture(0, 0, 0, 0.6)
  -- Blizzard recolours the bar green-to-red on every value change; the class colour goes back on top.
  bar:HookScript("OnValueChanged", function(self)
    local c = TooltipUI.barColor
    if c then self:SetStatusBarColor(c.r, c.g, c.b) end
  end)
  bar:HookScript("OnShow", function(self) if opt("hideHealth") then self:Hide() end end)
end

function TooltipUI.Suppressed()
  if opt("hideInCombat") and InCombatLockdown() then return true end
  return opt("hideInArena") and select(2, IsInInstance()) == "arena"
end

local function place(tooltip, parent)
  if opt("cursor") then
    tooltip:SetOwner(parent, "ANCHOR_CURSOR")
  else
    tooltip:ClearAllPoints()
    tooltip:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0)
  end
end

function TooltipUI:Build()
  local tt = _G["GameTooltip"]
  if self.built or not tt then return end
  self.built = true
  if opt("skin") then
    for _, name in ipairs(SKINNED) do
      if _G[name] then skin(_G[name]) end
    end
    self.skinned = true
  end
  styleBar()
  tt:HookScript("OnShow", function(self) if TooltipUI.Suppressed() then self:Hide() end end)
  ns:RegisterEvent("PLAYER_REGEN_DISABLED", function() if opt("hideInCombat") then tt:Hide() end end)
  tt:HookScript("OnTooltipSetUnit", onUnit)
  tt:HookScript("OnTooltipSetSpell", function(self) addId(self, select(3, self:GetSpell())) end)
  hooksecurefunc(tt, "SetUnitBuff", function(self, unit, index, filter)
    onAura(self, unit, index, filter or "HELPFUL")
  end)
  hooksecurefunc(tt, "SetUnitDebuff", function(self, unit, index, filter)
    onAura(self, unit, index, filter or "HARMFUL")
  end)
  hooksecurefunc(tt, "SetUnitAura", onAura)
  hooksecurefunc("GameTooltip_SetDefaultAnchor", place)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if TooltipUI:Active() then TooltipUI:Build() end
end)
