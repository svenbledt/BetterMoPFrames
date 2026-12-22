-- Small health and power bars under the character: DragonUI's personalresource.lua (MIT, (c) NeticSoul),
-- drawn in the retail nameplate art Nameplates/Atlas.lua already cuts. Off by default, as in DragonUI.
local _, ns = ...

local PRD = ns.Extras.Module("PersonalResource", false)
local BASE_WIDTH, MIN_GAP, BG_PAD = 200, 4, { 2, 3, 6, 6 }
local FILL = "Interface\\TargetingFrame\\UI-StatusBar"
local HEALTH = { r = 0, g = 0.8, b = 0 }
local HEAL = { 0, 0.659, 0.608 }

local frame = CreateFrame("Frame", "BetterMoPFramesPersonalResource", UIParent)
frame:SetSize(BASE_WIDTH, 34)
frame:Hide()

ns.Settings:RegisterMovable({
  key = "personalResource", module = "PersonalResource", frame = "BetterMoPFramesPersonalResource",
  defaults = { point = { "CENTER", "UIParent", "CENTER", 0, -110 },
    options = { visibility = "always", hideHealth = false, hidePower = false, hideAlt = false, classColor = false,
      text = false },
    sizes = { width = 100, health = 15, power = 15, padding = 0, opacity = 100 } },
}, "screen", "Personal resource")
ns.Settings:Register("personalResource", {
  { key = "sizes.width", kind = "slider", label = "Bar width (%)", min = 50, max = 150, step = 10, group = "size",
    scope = "look" },
  { key = "sizes.health", kind = "slider", label = "Health bar height", min = 10, max = 30, step = 1, group = "size",
    scope = "look" },
  { key = "sizes.power", kind = "slider", label = "Power bar height", min = 10, max = 30, step = 1, group = "size",
    scope = "look" },
  { key = "sizes.padding", kind = "slider", label = "Gap between bars", min = 0, max = 10, step = 1, group = "size",
    scope = "look" },
  { key = "options.visibility", kind = "select", label = "Show", group = "visibility", scope = "look",
    choices = { { value = "always", label = "Always" }, { value = "combat", label = "In combat" },
      { value = "hidden", label = "Never" } } },
  { key = "options.hideHealth", kind = "check", label = "Hide the health bar", group = "visibility", scope = "look" },
  { key = "options.hidePower", kind = "check", label = "Hide the power bar", group = "visibility", scope = "look" },
  { key = "options.hideAlt", kind = "check", label = "Hide druid mana in forms", group = "visibility", scope = "look" },
  { key = "options.classColor", kind = "check", label = "Health in the class colour", group = "color", scope = "look" },
  { key = "sizes.opacity", kind = "slider", label = "Opacity (%)", min = 50, max = 100, step = 1, group = "color",
    scope = "look" },
  { key = "options.text", kind = "check", label = "Percent and value on the bars", group = "text", scope = "look" },
})
local function get(path) return ns.UF:Get("personalResource", path) end

local function short(v)
  if v >= 1e6 then return ("%.1fm"):format(v / 1e6) end
  if v >= 1e4 then return ("%.0fk"):format(v / 1e3) end
  return tostring(v)
end

local function makeBar()
  local holder = CreateFrame("Frame", nil, frame)
  local A = ns.PlateAtlas
  holder.bg = A.CreateSlice(holder, "BACKGROUND")
  A.ShowSlice(holder.bg, true)
  local bar = CreateFrame("StatusBar", nil, holder)
  bar:SetAllPoints(holder)
  ns.Media.Use(function() bar:SetStatusBarTexture(ns.Media.Bar(FILL)) end)
  bar:SetMinMaxValues(0, 1)
  holder.bar = bar
  holder.left = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  holder.left:SetPoint("LEFT", bar, "LEFT", 5, 0)
  holder.right = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  holder.right:SetPoint("RIGHT", bar, "RIGHT", -5, 0)
  return holder
end

PRD.health, PRD.power, PRD.alt = makeBar(), makeBar(), makeBar()
PRD.health.heal = PRD.health.bar:CreateTexture(nil, "ARTWORK")
PRD.health.heal:SetTexture(FILL)
PRD.health.heal:SetVertexColor(HEAL[1], HEAL[2], HEAL[3])
PRD.health.absorb = PRD.health.bar:CreateTexture(nil, "ARTWORK")
PRD.health.absorb:SetTexture(FILL)
PRD.health.absorb:SetVertexColor(1, 1, 1)
PRD.health.absorb:SetAlpha(0.5)

local function setValue(holder, value, max, both)
  holder.bar:SetMinMaxValues(0, max > 0 and max or 1)
  holder.bar:SetValue(value)
  if not get("options.text") or max <= 0 then
    holder.left:SetText("")
    holder.right:SetText("")
    return
  end
  holder.left:SetText(both and (math.ceil(value / max * 100) .. "%") or "")
  holder.right:SetText(short(value))
end

-- Incoming heals, then absorbs, laid after the fill and cut at the bar's end.
local function overlay(tex, from, amount, max)
  local width = PRD.health.width or 0
  local size = math.min((amount or 0) / max * width, width - from)
  if size <= 0 then
    tex:Hide()
    return from
  end
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", PRD.health.bar, "TOPLEFT", from, 0)
  tex:SetPoint("BOTTOMLEFT", PRD.health.bar, "BOTTOMLEFT", from, 0)
  tex:SetWidth(size)
  tex:Show()
  return from + size
end

function PRD:UpdateHealth()
  local max, hp = UnitHealthMax("player"), UnitHealth("player")
  setValue(self.health, hp, max, true)
  if max <= 0 then return end
  local x = math.min(hp / max, 1) * (self.health.width or 0)
  x = overlay(self.health.heal, x, UnitGetIncomingHeals("player"), max)
  overlay(self.health.absorb, x, UnitGetTotalAbsorbs("player"), max)
end

function PRD:UpdatePower()
  local kind, token = UnitPowerType("player")
  local c = PowerBarColor[token] or PowerBarColor[kind] or { r = 0, g = 0, b = 1 }
  self.power.bar:SetStatusBarColor(c.r, c.g, c.b)
  setValue(self.power, UnitPower("player", kind), UnitPowerMax("player", kind), true)
  local _, class = UnitClass("player")
  local showAlt = class == "DRUID" and not get("options.hideAlt") and kind ~= SPELL_POWER_MANA
  self.alt.bar:SetStatusBarColor(0.1, 0.25, 1)
  setValue(self.alt, UnitPower("player", SPELL_POWER_MANA), UnitPowerMax("player", SPELL_POWER_MANA), false)
  if showAlt then self.alt:Show() else self.alt:Hide() end
end

local function place(holder, y, width, height)
  holder:ClearAllPoints()
  holder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -y)
  holder:SetSize(width, height)
  holder.width = width
  ns.PlateAtlas.LayoutSlice(holder.bg, "barBg", holder, width, height, BG_PAD[1], BG_PAD[2], BG_PAD[3], BG_PAD[4])
  holder:Show()
  return y + height
end

-- The druid slot is kept while in caster form, so the other bars hold still when shifting.
function PRD:Layout()
  local width = math.floor(BASE_WIDTH * get("sizes.width") / 100 + 0.5)
  local gap = MIN_GAP + get("sizes.padding")
  local y = 0
  local _, class = UnitClass("player")
  local stack = {
    { self.health, get("sizes.health"), not get("options.hideHealth") },
    { self.power, get("sizes.power"), not get("options.hidePower") },
    { self.alt, get("sizes.power"), class == "DRUID" and not get("options.hideAlt") },
  }
  for _, row in ipairs(stack) do
    if row[3] then y = place(row[1], y, width, row[2]) + gap else row[1]:Hide() end
  end
  frame:SetSize(width, math.max(y - gap, 15))
  frame:SetAlpha(get("sizes.opacity") / 100)
  local c = HEALTH
  if get("options.classColor") then c = RAID_CLASS_COLORS[class] or HEALTH end
  self.health.bar:SetStatusBarColor(c.r, c.g, c.b)
end

function PRD:UpdateShown()
  local mode = get("options.visibility")
  local show = self:Active() and (ns.Editor:IsOpen() or mode == "always"
    or (mode == "combat" and self.inCombat))
  if show then frame:Show() else frame:Hide() end
end

function PRD:Refresh()
  if not self:Active() then return frame:Hide() end
  self:Layout()
  self:UpdateHealth()
  self:UpdatePower()
  self:UpdateShown()
end

local HEALTH_EVENTS = { UNIT_HEALTH = true, UNIT_MAXHEALTH = true, UNIT_HEAL_PREDICTION = true,
  UNIT_ABSORB_AMOUNT_CHANGED = true }
local events = CreateFrame("Frame")
function PRD:Watch()
  for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED",
    "UNIT_POWER", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_ENTERING_WORLD" }) do
    events:RegisterEvent(event)
  end
end
events:SetScript("OnEvent", function(_, event, unit)
  if not PRD:Active() then return end
  if event:find("^UNIT_") and unit ~= "player" then return end
  if HEALTH_EVENTS[event] then return PRD:UpdateHealth() end
  if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
    PRD.inCombat = event == "PLAYER_REGEN_DISABLED"
    return PRD:UpdateShown()
  end
  if event == "PLAYER_ENTERING_WORLD" then return PRD:Refresh() end
  PRD:UpdatePower()
end)

ns:RegisterEvent("PLAYER_LOGIN", function()
  hooksecurefunc(ns.Editor, "OnOpen", function() PRD:UpdateShown() end)
  hooksecurefunc(ns.Editor, "OnClose", function() PRD:UpdateShown() end)
  if PRD:Active() then PRD:Watch() end
  PRD.inCombat = UnitAffectingCombat("player") and true or false
  PRD:Refresh()
end)
ns.Extras.OnChange("personalResource", function() PRD:Refresh() end)
