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
  local layers = {}
  for _, name in ipairs({ "PlayerPVPIcon", "PlayerStatusTexture", "PlayerRestIcon", "PlayerPortrait" }) do
    local r = _G[name]
    local parent = type(r) == "table" and r.GetParent and r:GetParent()
    if parent and r.GetDrawLayer then
      local layer, sub = r:GetDrawLayer()
      layers[name] = { parent = parent:GetName() or "?", level = parent:GetFrameLevel(), layer = layer, sub = sub }
    end
  end
  ns.db.probe = { at = time(), missing = missing, present = present, layers = layers }
  ns.db.petTrace = nil
end

ns:RegisterEvent("PLAYER_LOGIN", probe)
