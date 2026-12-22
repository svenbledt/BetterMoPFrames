-- DragonUI's small on-screen features (modules/*.lua, MIT, (c) NeticSoul), one module each, so each has
-- its own switch on the General page and its own options page. Rulings: docs/2026-12-22-extras-rulings.md.
local _, ns = ...

local Extras = {}
ns.Extras = Extras

-- enabled: DragonUI's own default for the feature (database.lua modules.*.enabled).
function Extras.Module(name, enabled)
  local mod = ns:NewModule(name, { enabled = enabled })
  ns[name] = mod
  function mod:Blocker() return nil end
  function mod:Active() return self.db ~= nil and self.db.enabled == true end
  return mod
end

-- fn runs after any change to the skin's settings and after a profile switch.
function Extras.OnChange(skinKey, fn)
  for _, method in ipairs({ "Set", "Reset" }) do
    hooksecurefunc(ns.UF, method, function(_, key) if key == skinKey then fn() end end)
  end
  hooksecurefunc(ns.UF, "OnProfileChanged", fn)
end

-- A plain frame whose OnUpdate runs fn once, delay seconds from now (5.4.8 has no C_Timer).
function Extras.After(delay, fn)
  local f = CreateFrame("Frame")
  f:Hide()
  f:SetScript("OnUpdate", function(self)
    if GetTime() < self.at then return end
    self:Hide()
    self.fn()
  end)
  function f:Start(d, g)
    self.at, self.fn = GetTime() + (d or delay), g or fn
    self:Show()
  end
  return f
end
