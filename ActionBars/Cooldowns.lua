local _, ns = ...

-- Seconds left on button cooldowns; bands, colours and 3 s floor from DragonUI's cooldowns.lua (MIT,
-- (c) NeticSoul). Only each button's own cooldown is hooked, never aura or item cooldowns.
local CT = { texts = {}, active = {} }
ns.CooldownText = CT

local FONT = "Fonts\\ARIALN.TTF"
local skin = ns.UF.byKey.buttons
skin.defaults.cooldown = { text = true, min = 3, size = 16, low = 5, tenths = true }
ns.Settings:Register("buttons", {
  { key = "cooldown.text", kind = "check", label = "Cooldown numbers", group = "text", scope = "look" },
  { key = "cooldown.min", kind = "slider", label = "Numbers above (seconds)", min = 0, max = 10, step = 1,
    group = "text", scope = "look" },
  { key = "cooldown.size", kind = "slider", label = "Cooldown number size", min = 10, max = 24, step = 1,
    group = "text", scope = "look" },
  { key = "cooldown.low", kind = "slider", label = "Red numbers below (seconds)", min = 0, max = 30, step = 1,
    group = "text", scope = "look" },
  { key = "cooldown.tenths", kind = "check", label = "Tenths of a second when red", group = "text", scope = "look" },
})

-- low: red below this many seconds (BetterBlizzFrames' low colour), with tenths unless switched off.
function CT.Format(left, low, tenths)
  low = low or 5
  if left <= low then
    if tenths == false then return tostring(math.ceil(left)), 1, 0, 0.2 end
    return ("%.1f"):format(left), 1, 0, 0.2
  end
  if left <= 60 then return tostring(math.ceil(left)), 1, 1, 0 end
  if left <= 3600 then return math.ceil(left / 60) .. "m", 1, 1, 1 end
  return math.ceil(left / 3600) .. "h", 0.7, 0.7, 0.7
end

local function get(path) return ns.UF:Get("buttons", path) end

local function update(cd, now)
  local text, left = CT.texts[cd], CT.active[cd] - now
  if left <= 0 then
    text:Hide()
    CT.active[cd] = nil
    return
  end
  local s, r, g, b = CT.Format(left, get("cooldown.low"), get("cooldown.tenths"))
  text:SetText(s)
  text:SetTextColor(r, g, b)
  text:Show()
end

local function started(cd, start, duration)
  local text = CT.texts[cd]
  if not text then return end
  if not (ns.ActionBars:Active() and get("cooldown.text")) or start <= 0 or duration <= get("cooldown.min") then
    text:Hide()
    CT.active[cd] = nil
    return
  end
  CT.active[cd] = start + duration
  text:SetFont(ns.Media.Font(FONT), get("cooldown.size"), "OUTLINE")
  update(cd, GetTime())
end

local elapsed = 0
CT.ticker = CreateFrame("Frame")
CT.ticker:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.1 then return end
  elapsed = 0
  local now = GetTime()
  for cd in pairs(CT.active) do update(cd, now) end
end)

-- The text sits on its own child frame so it draws above the cooldown swipe.
local function attach(button)
  local cd = _G[button:GetName() .. "Cooldown"]
  if not cd or CT.texts[cd] then return end
  local holder = CreateFrame("Frame", nil, cd)
  holder:SetAllPoints(cd)
  holder:SetFrameLevel(cd:GetFrameLevel() + 2)
  local text = holder:CreateFontString(nil, "OVERLAY")
  text:SetFont(ns.Media.Font(FONT), get("cooldown.size"), "OUTLINE")
  text:SetPoint("CENTER", holder, "CENTER", 0, 1)
  text:Hide()
  CT.texts[cd] = text
  hooksecurefunc(cd, "SetCooldown", started)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if not ns.ActionBars:Active() then return end
  ns.Secure:Run("buttons:cooldowns", function() ns.Buttons:Each(attach) end)
end)
