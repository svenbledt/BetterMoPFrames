-- Camera zoom past the Interface slider's limit: DragonUI's camera.lua (MIT, (c) NeticSoul). The client
-- saves the CVar itself, so the player's own value is kept (account-wide) to hand back.
local _, ns = ...

local Camera = ns.Extras.Module("Camera", true)
local CVAR = "cameraDistanceMaxFactor"

ns.UF:RegisterSkin({ key = "camera", module = "Camera", label = "Camera",
  defaults = { options = { maxDistance = false, factor = 3.4 } } })
ns.Settings:Register("camera", {
  { key = "options.maxDistance", kind = "check", label = "Zoom out further than the game allows", group = "features",
    scope = "look" },
  { key = "options.factor", kind = "slider", label = "Camera distance", min = 1, max = 3.4, step = 0.1,
    group = "features", scope = "look" },
})
local function opt(key) return ns.UF:Get("camera", "options." .. key) end

function Camera:Apply()
  if not ns.db then return end
  if self:Active() and opt("maxDistance") then
    if not ns.db.cameraSaved then ns.db.cameraSaved = GetCVar(CVAR) end
    SetCVar(CVAR, tostring(opt("factor")))
  elseif ns.db.cameraSaved then
    SetCVar(CVAR, ns.db.cameraSaved)
    ns.db.cameraSaved = nil
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  Camera:Apply()
  -- Blizzard's slider stops at 2 and writes that over the CVar when it fills in.
  local slider = _G["InterfaceOptionsCameraPanelMaxDistanceSlider"]
  if slider then slider:HookScript("OnValueChanged", function() Camera:Apply() end) end
end)
ns.Extras.OnChange("camera", function() Camera:Apply() end)
