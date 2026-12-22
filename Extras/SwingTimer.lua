-- Main hand, off hand and ranged swing bars: DragonUI's swingtimer.lua (MIT, (c) NeticSoul), in the
-- castbar art. DragonUI reads LibSwingTimer; here melee comes from the combat log, ranged from Auto Shot.
local _, ns = ...

local SwingTimer = ns.Extras.Module("SwingTimer", false)
local ART = "Castbar\\uicastingbar2x"
-- Auto Shot and the wand's Shoot (5.4.8 spell data).
local RANGED_SPELLS = { [75] = true, [5019] = true }

local BARS = {
  { key = "swingMain", hand = "main", frame = "BetterMoPFramesSwingMainHand", y = 285, label = "Swing: main hand",
    title = INVTYPE_WEAPONMAINHAND },
  { key = "swingOff", hand = "off", frame = "BetterMoPFramesSwingOffHand", y = 260, label = "Swing: off hand",
    title = INVTYPE_WEAPONOFFHAND },
  { key = "swingRanged", hand = "ranged", frame = "BetterMoPFramesSwingRanged", y = 235, label = "Swing: ranged",
    title = INVTYPE_RANGED },
}
local byHand = {}

local function get(def, path) return ns.UF:Get(def.key, path) end

local function makeBar(def)
  local bar = CreateFrame("StatusBar", def.frame, UIParent)
  bar:SetSize(307, 22)
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  bar:SetStatusBarTexture(ns.UF.Media("Castbar\\CastingBarStandard2"))
  bar:Hide()
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture(ns.UF.Media(ART))
  bg:SetTexCoord(0.0009765625, 0.4130859375, 0.3671875, 0.41796875)
  bg:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
  bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
  local border = bar:CreateTexture(nil, "OVERLAY")
  border:SetTexture(ns.UF.Media(ART))
  border:SetTexCoord(0.412109375, 0.828125, 0.001953125, 0.060546875)
  border:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 2)
  border:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, -2)
  bar.title = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.title:SetPoint("LEFT", bar, "LEFT", 10, 0)
  bar.title:SetText(def.title or "")
  bar.time = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.time:SetPoint("RIGHT", bar, "RIGHT", -10, 0)
  bar.def = def
  bar:SetScript("OnUpdate", function(self)
    if not self.start then return end
    local left = self.start + self.duration - GetTime()
    if left <= 0 then
      self.start = nil
      self:SetValue(0)
      self.time:SetText("")
      return
    end
    self:SetValue(1 - left / self.duration)
    self.time:SetText(("%.1f"):format(left))
  end)
  def.bar = bar
  byHand[def.hand] = def
end

for _, def in ipairs(BARS) do
  makeBar(def)
  ns.Settings:RegisterMovable({
    key = def.key, module = "SwingTimer", frame = def.frame,
    defaults = { size = { 307, 22 }, point = { "BOTTOM", "UIParent", "BOTTOM", 0, def.y },
      options = { showTitle = true, showTime = true, visibility = "combat", opacity = 100 } },
  }, "screen", def.label)
  ns.Settings:Register(def.key, {
    { key = "options.visibility", kind = "select", label = "Show", group = "visibility", scope = "look",
      choices = { { value = "combat", label = "In combat" }, { value = "always", label = "Always" },
        { value = "hidden", label = "Never" } } },
    { key = "options.showTitle", kind = "check", label = "Weapon name", group = "text", scope = "look" },
    { key = "options.showTime", kind = "check", label = "Time to the next swing", group = "text", scope = "look" },
    { key = "options.opacity", kind = "slider", label = "Opacity (%)", min = 50, max = 100, step = 1, group = "color",
      scope = "look" },
  })
end

-- MoP has no ranged slot: bows and wands sit in the main hand, so a ranged speed means no melee bar.
local function hasWeapon(hand)
  local ranged = (UnitRangedDamage("player") or 0) > 0
  if hand == "ranged" then return ranged end
  if ranged then return false end
  if hand == "off" then return OffhandHasWeapon() and true or false end
  return GetInventoryItemID("player", 16) ~= nil
end

function SwingTimer:UpdateShown()
  for _, def in ipairs(BARS) do
    local mode = get(def, "options.visibility")
    local editing = ns.Editor:IsOpen()
    local show = self:Active() and (editing or (hasWeapon(def.hand)
      and (mode == "always" or (mode == "combat" and self.inCombat))))
    def.bar.title:SetShown(get(def, "options.showTitle"))
    def.bar.time:SetShown(get(def, "options.showTime"))
    def.bar:SetAlpha(get(def, "options.opacity") / 100)
    if editing and not def.bar.start then def.bar:SetValue(0.6) end
    if show then def.bar:Show() else def.bar:Hide() end
  end
end

local function start(def, speed)
  if not speed or speed <= 0 then return end
  def.bar.start, def.bar.duration = GetTime(), speed
end

-- 5.4.8's combat log does not say which hand swung: the hand whose swing is due nearest now gets it.
function SwingTimer:Swing()
  local mainSpeed, offSpeed = UnitAttackSpeed("player")
  local main, off = byHand.main.bar, byHand.off.bar
  if not offSpeed or not hasWeapon("off") then return start(byHand.main, mainSpeed) end
  local now = GetTime()
  local mainDue = main.start and (main.start + main.duration) or now
  local offDue = off.start and (off.start + off.duration) or now
  if math.abs(mainDue - now) <= math.abs(offDue - now) then
    start(byHand.main, mainSpeed)
  else
    start(byHand.off, offSpeed)
  end
end

-- The combat log floods in raids: listened to only while the module is on (it needs a /reload to change).
local events = CreateFrame("Frame")
function SwingTimer:Watch()
  for _, event in ipairs({ "COMBAT_LOG_EVENT_UNFILTERED", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD" }) do
    events:RegisterEvent(event)
  end
end
events:SetScript("OnEvent", function(_, event, ...)
  if not SwingTimer:Active() then return end
  if event == "COMBAT_LOG_EVENT_UNFILTERED" then
    local _, kind, _, source = ...
    if (kind == "SWING_DAMAGE" or kind == "SWING_MISSED") and source == UnitGUID("player") then SwingTimer:Swing() end
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    local unit, _, _, _, spell = ...
    if unit == "player" and RANGED_SPELLS[spell] then start(byHand.ranged, UnitRangedDamage("player")) end
  else
    if event ~= "PLAYER_EQUIPMENT_CHANGED" then SwingTimer.inCombat = event == "PLAYER_REGEN_DISABLED" end
    SwingTimer:UpdateShown()
  end
end)

ns:RegisterEvent("PLAYER_LOGIN", function()
  hooksecurefunc(ns.Editor, "OnOpen", function() SwingTimer:UpdateShown() end)
  hooksecurefunc(ns.Editor, "OnClose", function() SwingTimer:UpdateShown() end)
  if SwingTimer:Active() then SwingTimer:Watch() end
  SwingTimer.inCombat = UnitAffectingCombat("player") and true or false
  SwingTimer:UpdateShown()
end)
for _, def in ipairs(BARS) do
  ns.Extras.OnChange(def.key, function() SwingTimer:UpdateShown() end)
end
