-- Screen edges pulse (and a sound repeats) while the player's health is at or under a threshold:
-- DragonUI's hp_low_alert.lua (MIT, (c) NeticSoul). UNIT_HEALTH floods, so it stays off the event bus.
local _, ns = ...

local LowHealth = ns.Extras.Module("LowHealth", true)
local PULSE_SPEED, SOUND_EVERY = 1.6, 3
local RED = { r = 1, g = 0, b = 0 }

ns.UF:RegisterSkin({ key = "lowHealth", module = "LowHealth", label = "Low health alert",
  defaults = { options = { threshold = 30, sound = false, flash = true, classColor = false, opacity = 35,
    extent = 40 } } })
ns.Settings:Register("lowHealth", {
  { key = "options.threshold", kind = "slider", label = "Health threshold (%)", min = 5, max = 80, step = 1,
    group = "features", scope = "look" },
  { key = "options.flash", kind = "check", label = "Flash the screen edges", group = "features", scope = "look" },
  { key = "options.sound", kind = "check", label = "Warning sound every 3 seconds", group = "features",
    scope = "look" },
  { key = "options.classColor", kind = "check", label = "Flash in the class colour", group = "color", scope = "look" },
  { key = "options.opacity", kind = "slider", label = "Flash opacity (%)", min = 5, max = 100, step = 5,
    group = "color", scope = "look" },
  { key = "options.extent", kind = "slider", label = "Flash width", min = 20, max = 600, step = 10, group = "size",
    scope = "look" },
})
local function opt(key) return ns.UF:Get("lowHealth", "options." .. key) end

local flash = CreateFrame("Frame", "BetterMoPFramesLowHealthFlash", UIParent)
flash:SetAllPoints(UIParent)
flash:SetFrameStrata("FULLSCREEN")
flash:Hide()
LowHealth.flash = flash

local edges = {}
for side, points in pairs({ top = { "TOPLEFT", "TOPRIGHT" }, bottom = { "BOTTOMLEFT", "BOTTOMRIGHT" },
  left = { "TOPLEFT", "BOTTOMLEFT" }, right = { "TOPRIGHT", "BOTTOMRIGHT" } }) do
  local t = flash:CreateTexture(nil, "ARTWORK")
  t:SetTexture("Interface\\ChatFrame\\ChatFrameBackground")
  t:SetPoint(points[1], flash, points[1], 0, 0)
  t:SetPoint(points[2], flash, points[2], 0, 0)
  edges[side] = t
end

function LowHealth:Style()
  local c = RED
  if opt("classColor") then
    local _, class = UnitClass("player")
    c = class and RAID_CLASS_COLORS[class] or RED
  end
  local ext = opt("extent")
  edges.top:SetHeight(ext)
  edges.bottom:SetHeight(ext)
  edges.left:SetWidth(ext)
  edges.right:SetWidth(ext)
  edges.top:SetGradientAlpha("VERTICAL", 0, 0, 0, 0, c.r, c.g, c.b, 1)
  edges.bottom:SetGradientAlpha("VERTICAL", c.r, c.g, c.b, 1, 0, 0, 0, 0)
  edges.left:SetGradientAlpha("HORIZONTAL", c.r, c.g, c.b, 1, 0, 0, 0, 0)
  edges.right:SetGradientAlpha("HORIZONTAL", 0, 0, 0, 0, c.r, c.g, c.b, 1)
end

local pulse, dir, sinceSound = 0, 1, 0
flash:SetScript("OnUpdate", function(self, elapsed)
  if opt("flash") then
    pulse = pulse + dir * PULSE_SPEED * elapsed
    if pulse >= 1 then pulse, dir = 1, -1 elseif pulse <= 0 then pulse, dir = 0, 1 end
    self:SetAlpha(pulse * opt("opacity") / 100)
  else
    self:SetAlpha(0)
  end
  if opt("sound") then
    sinceSound = sinceSound + elapsed
    if sinceSound >= SOUND_EVERY then
      sinceSound = 0
      PlaySound("RaidWarning")
    end
  end
end)

local function low()
  if UnitIsDeadOrGhost("player") then return false end
  local max = UnitHealthMax("player")
  return max > 0 and UnitHealth("player") / max * 100 <= opt("threshold")
end

function LowHealth:Evaluate()
  local on = self:Active() and low()
  if on and not flash:IsShown() then
    pulse, dir, sinceSound = 0, 1, SOUND_EVERY
    flash:SetAlpha(0)
    flash:Show()
  elseif not on then
    flash:Hide()
  end
end

local events = CreateFrame("Frame")
function LowHealth:Watch()
  for _, event in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE",
    "PLAYER_UNGHOST" }) do
    events:RegisterEvent(event)
  end
end
events:SetScript("OnEvent", function(_, event, unit)
  if (event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH") and unit ~= "player" then return end
  LowHealth:Evaluate()
end)

ns:RegisterEvent("PLAYER_LOGIN", function()
  if LowHealth:Active() then LowHealth:Watch() end
  LowHealth:Style()
end)
ns.Extras.OnChange("lowHealth", function()
  LowHealth:Style()
  LowHealth:Evaluate()
end)
