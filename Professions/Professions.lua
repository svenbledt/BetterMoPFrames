-- Professions: 5.4.8's TradeSkillFrame (Blizzard_TradeSkillUI, build 18414) in the retail look of DragonUI's
-- modules/professions (MIT, (c) NeticSoul): the retail window chrome and its profession side tabs here; the recipe
-- list, details card and favourites in Layout.lua, the rank bar in RankBar.lua. Blizzard's frame stays the host and
-- engine, as in DragonUI; what was left out: docs/2026-12-22-professions-layout.md.
local _, ns = ...

local ProfessionsUI = ns:NewModule("ProfessionsUI", { enabled = true })
ns.ProfessionsUI = ProfessionsUI

local BLOCKERS = { "ElvUI", "Tukui", "Aurora", "Skillet", "ATSW", "TradeSkillMaster_Crafting" }
function ProfessionsUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function ProfessionsUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.UF:RegisterSkin({ key = "professions", module = "ProfessionsUI", label = "Professions",
  defaults = { options = { chrome = true, tabs = true, layout = true, rankbar = true } } })
ns.Settings:Register("professions", {
  { key = "options.chrome", kind = "check", label = "Retail frame on the profession window", group = "features", scope = "look" },
  { key = "options.tabs", kind = "check", label = "Profession side tabs", group = "features", scope = "look" },
  { key = "options.layout", kind = "check", label = "Retail recipe list, details card and favourites", group = "features", scope = "look" },
  { key = "options.rankbar", kind = "check", label = "Animated rank bar", group = "features", scope = "look" },
})

local function opt(key) return ns.UF:Get("professions", "options." .. key) end
ProfessionsUI.Opt = opt

-- Layout.lua and RankBar.lua: each part has Refresh() (options, install) and Update() (after Blizzard redraws).
local parts = {}
function ProfessionsUI.AddPart(part) parts[#parts + 1] = part end
local function each(method)
  for _, part in ipairs(parts) do
    if part[method] then part[method]() end
  end
end
local ADDON = "Blizzard_TradeSkillUI"

-- Skill lines whose spell opens TradeSkillFrame; Mining opens it through Smelting (spell 2656).
local CRAFTING = { [171] = true, [164] = true, [333] = true, [202] = true, [773] = true, [755] = true, [165] = true,
  [197] = true, [186] = true, [185] = true, [129] = true }
local MINING, SMELTING = 186, 2656

-- The profession's own spell in the spellbook's professions book, as SpellBookFrame.lua reads it.
local function craftSpell(skillLine, numSpells, offset)
  local want = skillLine == MINING and GetSpellInfo(SMELTING)
  for slot = offset + 1, offset + numSpells do
    local name = GetSpellBookItemName(slot, BOOKTYPE_PROFESSION)
    if name and (want and name == want or not want and not IsPassiveSpell(slot, BOOKTYPE_PROFESSION)) then
      return name
    end
  end
end

function ProfessionsUI.List()
  local out = {}
  local prof1, prof2, _, _, cook, firstAid = GetProfessions()
  for _, index in ipairs({ prof1 or false, prof2 or false, cook or false, firstAid or false }) do
    if index then
      local name, icon, _, _, numSpells, offset, skillLine = GetProfessionInfo(index)
      local spell = CRAFTING[skillLine] and craftSpell(skillLine, numSpells or 0, offset or 0)
      if spell then out[#out + 1] = { label = name, icon = icon, spell = spell } end
    end
  end
  return out
end

local Tabs = { buttons = {} }
ProfessionsUI.tabs = Tabs

-- DragonUI prof_atlas cells (WoW Forever's side tab, Blizzard art): 55 x 60 each.
local SHEET = ns.UF.Media("Professions\\ProfessionsUI")
local CELLS = { base = 76, border = 140, hover = 204, selected = 268 }
local TAB_SIZE, TAB_GAP, FIRST_Y, TAB_SCALE = 55, 2, -60, 0.9
local ICON = { x = 2, y = -5.5, w = 45, h = 44, l = 0.096875, r = 0.940625, t = 0.0875, b = 0.9125 }

local function cell(tex, key)
  local left = CELLS[key]
  tex:SetTexture(SHEET)
  tex:SetTexCoord(left / 1024, (left + 55) / 1024, 226 / 512, 286 / 512)
  tex:SetSize(55, 60)
end

local function centred(tab, layer, key)
  local t = tab:CreateTexture(nil, layer)
  cell(t, key)
  t:SetPoint("CENTER", tab, "CENTER", 0, 0)
  return t
end

-- Casting a profession is protected, so a secure button parented to UIParent (a secure child would protect
-- TradeSkillFrame and stop it opening in combat) sits over the hovered tab, out of combat only (DragonUI's catchers).
local function catcher()
  if Tabs.catcher then return Tabs.catcher end
  local c = CreateFrame("Button", "BetterMoPFramesProfessionCatcher", UIParent, "SecureActionButtonTemplate")
  c:SetAttribute("type", "spell")
  c:RegisterForClicks("LeftButtonUp")
  c:Hide()
  c:SetScript("OnEnter", function(self)
    if self.owner then self.owner.hoverLock:Show() end
  end)
  c:SetScript("OnLeave", function(self)
    if self.owner then self.owner.hoverLock:Hide() end
    self.owner = nil
    if not InCombatLockdown() then self:Hide() end
  end)
  Tabs.catcher = c
  return c
end

local function isCurrent(tab)
  return tab.label == GetTradeSkillLine()
end

local function arm(tab)
  if InCombatLockdown() or isCurrent(tab) or not tab.spell then return end
  local x, y = tab:GetCenter()
  if not x then return end
  local c = catcher()
  local ratio = tab:GetEffectiveScale() / UIParent:GetEffectiveScale()
  c:SetAttribute("spell", tab.spell)
  c.owner = tab
  c:ClearAllPoints()
  c:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * ratio, y * ratio)
  c:SetSize(tab:GetWidth() * ratio, tab:GetHeight() * ratio)
  c:SetFrameStrata("HIGH")
  c:Show()
end

function Tabs.Disarm()
  local c = Tabs.catcher
  if c and not InCombatLockdown() then
    c.owner = nil
    c:Hide()
  end
end

local function newTab(i)
  local tab = CreateFrame("Button", nil, TradeSkillFrame)
  tab:SetSize(TAB_SIZE, TAB_SIZE)
  tab:SetScale(TAB_SCALE)
  if i == 1 then
    tab:SetPoint("TOPLEFT", TradeSkillFrame, "TOPRIGHT", 0, FIRST_Y / TAB_SCALE)
  else
    tab:SetPoint("TOPLEFT", Tabs.buttons[i - 1], "BOTTOMLEFT", 0, -TAB_GAP)
  end
  centred(tab, "BACKGROUND", "base")
  tab.icon = tab:CreateTexture(nil, "BORDER")
  tab.icon:SetSize(ICON.w, ICON.h)
  tab.icon:SetPoint("TOPLEFT", tab, "TOPLEFT", ICON.x, ICON.y)
  tab.icon:SetTexCoord(ICON.l, ICON.r, ICON.t, ICON.b)
  centred(tab, "ARTWORK", "border")
  tab.selected = centred(tab, "OVERLAY", "selected")
  tab.selected:Hide()
  centred(tab, "HIGHLIGHT", "hover")
  tab.hoverLock = centred(tab, "OVERLAY", "hover")
  tab.hoverLock:Hide()
  tab:SetScript("OnEnter", function(self) arm(self) end)
  Tabs.buttons[i] = tab
  return tab
end

function Tabs.Refresh()
  local show = ProfessionsUI:Active() and opt("tabs") and not IsTradeSkillLinked()
  local list = show and ProfessionsUI.List() or {}
  for i, p in ipairs(list) do
    local tab = Tabs.buttons[i] or newTab(i)
    tab.label, tab.spell = p.label, p.spell
    tab.icon:SetTexture(p.icon)
    tab:SetFrameLevel(TradeSkillFrame:GetFrameLevel() + 5)
    if isCurrent(tab) then tab.selected:Show() else tab.selected:Hide() end
    tab:Show()
  end
  for i = #list + 1, #Tabs.buttons do Tabs.buttons[i]:Hide() end
  local c = Tabs.catcher
  if c and c.owner and (not c.owner:IsShown() or isCurrent(c.owner)) then Tabs.Disarm() end
end

function ProfessionsUI:Refresh()
  if not self.installed then return end
  if self:Active() and opt("chrome") then
    ns.Chrome.Apply(TradeSkillFrame, "PortraitFrameTemplate")
  else
    ns.Chrome.Restore(TradeSkillFrame)
  end
  Tabs.Refresh()
  each("Refresh")
end

function ProfessionsUI:Install()
  if self.installed or not _G.TradeSkillFrame then return end
  self.installed = true
  TradeSkillFrame:HookScript("OnShow", function() Tabs.Refresh() end)
  TradeSkillFrame:HookScript("OnHide", Tabs.Disarm)
  hooksecurefunc("TradeSkillFrame_Update", function()
    Tabs.Refresh()
    each("Update")
  end)
  hooksecurefunc("TradeSkillFrame_SetSelection", function() each("Update") end)
  self:Refresh()
end

local function tryInstall()
  if ProfessionsUI.ready and ProfessionsUI:Active() and IsAddOnLoaded(ADDON) then ProfessionsUI:Install() end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  ProfessionsUI.ready = true
  tryInstall()
end)
ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if addon == ADDON then tryInstall() end
end)
-- The lock is not on yet during PLAYER_REGEN_DISABLED, so the catcher can still be hidden then.
ns:RegisterEvent("PLAYER_REGEN_DISABLED", function()
  local c = Tabs.catcher
  if c then
    c.owner = nil
    c:Hide()
  end
end)

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "professions" then ProfessionsUI:Refresh() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() ProfessionsUI:Refresh() end)
