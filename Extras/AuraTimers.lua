-- Time left on target and focus aura icons: DragonUI's auracooldowns.lua (MIT, (c) NeticSoul).
-- TargetFrame_UpdateAuras (18414) times each aura through CooldownFrame_SetTimer, post-hooked here.
local _, ns = ...

local AuraTimers = ns.Extras.Module("AuraTimers", false)
local UPDATE_EVERY = 0.1

ns.UF:RegisterSkin({ key = "auraTimers", module = "AuraTimers", label = "Aura timers",
  defaults = { options = { target = true, focus = true, minDuration = 0, maxMinutes = 0 }, size = { font = 11 } } })
ns.Settings:Register("auraTimers", {
  { key = "options.target", kind = "check", label = "On target auras", group = "features", scope = "look" },
  { key = "options.focus", kind = "check", label = "On focus auras", group = "features", scope = "look" },
  { key = "options.minDuration", kind = "slider", label = "Hide under (seconds)", min = 0, max = 60, step = 1,
    group = "features", scope = "look" },
  { key = "options.maxMinutes", kind = "slider", label = "Hide over (minutes)", min = 0, max = 60, step = 1,
    group = "features", scope = "look", zeroLabel = "Never" },
  { key = "size.font", kind = "slider", label = "Text size", min = 6, max = 24, step = 1, group = "size",
    scope = "look" },
})
local function get(path) return ns.UF:Get("auraTimers", path) end

local tracked = {}
local UNITS = { TargetFrame = "target", FocusFrame = "focus" }

local function unitOf(cd)
  local name = cd:GetName() or ""
  local frame = name:match("^(%a-Frame)Buff%d+Cooldown$") or name:match("^(%a-Frame)Debuff%d+Cooldown$")
  return frame and UNITS[frame]
end

local function label(remaining)
  if remaining <= 5 then return ("%.1f"):format(remaining), 1, 0.2, 0.2 end
  if remaining < 60 then return tostring(math.ceil(remaining)), 1, 0.85, 0 end
  if remaining < 3600 then return math.ceil(remaining / 60) .. "m", 1, 1, 1 end
  return math.ceil(remaining / 3600) .. "h", 0.8, 0.8, 0.8
end

-- On a holder above the cooldown swirl, which draws over the icon.
local function textFor(cd)
  if cd.bmfTimer then return cd.bmfTimer end
  local button = cd:GetParent()
  local holder = CreateFrame("Frame", nil, button)
  holder:SetAllPoints(button)
  holder:SetFrameLevel(button:GetFrameLevel() + 15)
  local text = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  text:SetPoint("CENTER", button, "CENTER", 0, 0)
  cd.bmfTimer = text
  return text
end

local function update(cd)
  local text, unit = cd.bmfTimer, tracked[cd]
  if not text then return end
  local remaining = (cd.bmfStart or 0) + (cd.bmfDuration or 0) - GetTime()
  local maxSeconds = get("options.maxMinutes") * 60
  if not (AuraTimers:Active() and get("options." .. unit)) or (cd.bmfDuration or 0) <= 0 or remaining <= 0
    or remaining <= get("options.minDuration") or (maxSeconds > 0 and remaining > maxSeconds) or not cd:IsShown() then
    return text:Hide()
  end
  local value, r, g, b = label(remaining)
  text:SetFont(ns.Media.Font("Fonts\\FRIZQT__.TTF"), get("size.font"), "THINOUTLINE")
  text:SetText(value)
  text:SetTextColor(r, g, b)
  text:Show()
end

local driver = CreateFrame("Frame")
AuraTimers.driver = driver
local since = 0
driver:SetScript("OnUpdate", function(_, elapsed)
  since = since + elapsed
  if since < UPDATE_EVERY then return end
  since = 0
  for cd in pairs(tracked) do update(cd) end
end)

local function onTimer(cd, start, duration, enable)
  if not AuraTimers:Active() then return end
  local unit = unitOf(cd)
  if not unit then return end
  tracked[cd] = unit
  textFor(cd)
  cd.bmfStart = (enable and enable ~= 0) and start or 0
  cd.bmfDuration = (enable and enable ~= 0) and duration or 0
  update(cd)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if AuraTimers:Active() and type(_G["CooldownFrame_SetTimer"]) == "function" then
    hooksecurefunc("CooldownFrame_SetTimer", onTimer)
  end
end)
ns.Extras.OnChange("auraTimers", function()
  for cd in pairs(tracked) do update(cd) end
end)
