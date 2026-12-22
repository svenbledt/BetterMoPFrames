local _, ns = ...

-- A thin bar over the player castbar for the global cooldown (spell 61304), after DragonUI's
-- gcd.lua (MIT, (c) NeticSoul). Shown only while the GCD runs, and in the editor.
local GCD_SPELL = 61304

local bar = CreateFrame("StatusBar", "BetterMoPFramesGCD", UIParent)
bar:SetMinMaxValues(0, 1)
ns.Media.Use(function() bar:SetStatusBarTexture(ns.Media.Bar("Interface\\TargetingFrame\\UI-StatusBar")) end)
bar:SetStatusBarColor(1, 0.7, 0)
local back = bar:CreateTexture(nil, "BACKGROUND")
back:SetAllPoints(bar)
back:SetTexture(0, 0, 0, 0.5)
bar:Hide()

ns.Settings:RegisterMovable({
  key = "gcd",
  module = "ActionBars",
  frame = "BetterMoPFramesGCD",
  defaults = { enabled = true, size = { 195, 4 }, point = { "BOTTOM", "CastingBarFrame", "TOP", 0, 10 } },
}, "attached", "GCD bar")
ns.Settings:Register("gcd", {
  { key = "enabled", kind = "check", label = "Show GCD bar", group = "visibility", scope = "look" },
})

local function on() return ns.ActionBars:Active() and ns.UF:Get("gcd", "enabled") end

local function update()
  local start, duration = GetSpellCooldown(GCD_SPELL)
  if on() and start and start > 0 and duration and duration > 0 then
    bar.start, bar.duration = start, duration
    bar:Show()
  else
    bar.start = nil
    bar:Hide()
  end
end

bar:SetScript("OnUpdate", function(self)
  if not self.start then return self:SetValue(1) end
  local done = (GetTime() - self.start) / self.duration
  if done >= 1 then
    self.start = nil
    self:Hide()
  else
    self:SetValue(done)
  end
end)

ns:RegisterEvent("SPELL_UPDATE_COOLDOWN", update)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key)
    if key == "gcd" and ns.UF.enabled then update() end
  end)
end
