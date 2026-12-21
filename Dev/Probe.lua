-- Records at login which UnitFrames/Names.lua entries exist in this client, into
-- BetterMoPFramesDB.probe, so the registry can be checked without a chat paste.
local _, ns = ...

local function probe()
  for _, addon in ipairs(ns.Names.addons) do LoadAddOn(addon) end
  local missing, present = {}, 0
  for _, name in ipairs(ns.Names:Expand()) do
    if _G[name] == nil then
      missing[#missing + 1] = name
    else
      present = present + 1
    end
  end
  for _, name in ipairs(ns.Names.api) do
    if _G[name] == nil then
      missing[#missing + 1] = name
    else
      present = present + 1
    end
  end
  for _, m in ipairs(ns.Names.methods) do
    local obj = _G[m.object]
    if obj == nil or type(obj[m.method]) ~= "function" then
      missing[#missing + 1] = m.object .. ":" .. m.method
    end
  end
  ns.db.probe = { at = time(), missing = missing, present = present }
  ns.db.petTrace = nil
end

ns:RegisterEvent("PLAYER_LOGIN", probe)
