local _, ns = ...

-- Retail window chrome (ns.Chrome) on the windows DragonflightUI gives PortraitFrameTemplate on MoP
-- (Modules/UI/UI.lua, MIT, (c) Karl-Heinz Schneider), under their 5.4.8 names; one check per window.
local WindowsUI = ns:NewModule("WindowsUI", { enabled = true })
ns.WindowsUI = WindowsUI

local BLOCKERS = { "ElvUI", "Tukui", "Aurora" }
function WindowsUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function WindowsUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

-- addon: the load-on-demand Blizzard addon that builds the frame (FrameXML-18414).
local WINDOWS = {
  { frame = "FriendsFrame", label = "Friends" },
  { frame = "PVEFrame", label = "Dungeon finder" },
  { frame = "PVPUIFrame", label = "PvP", addon = "Blizzard_PVPUI" },
  { frame = "MailFrame", label = "Mail" },
  { frame = "MerchantFrame", label = "Merchant" },
  { frame = "PlayerTalentFrame", label = "Talents", addon = "Blizzard_TalentUI" },
  { frame = "MacroFrame", label = "Macros", addon = "Blizzard_MacroUI" },
  { frame = "EncounterJournal", label = "Dungeon journal", addon = "Blizzard_EncounterJournal" },
  { frame = "PetJournalParent", label = "Mounts and pets", addon = "Blizzard_PetJournal" },
  { frame = "TimeManagerFrame", label = "Clock", addon = "Blizzard_TimeManager",
    opts = { portrait = { "TimeManagerGlobe" } } },
}
WindowsUI.WINDOWS = WINDOWS

local defaults, entries = {}, {}
for _, w in ipairs(WINDOWS) do
  defaults[w.frame] = true
  entries[#entries + 1] = { key = "frames." .. w.frame, kind = "check", label = "Retail frame on " .. w.label,
    group = "features", scope = "look" }
end
ns.UF:RegisterSkin({ key = "windows", module = "WindowsUI", label = "Windows", defaults = { frames = defaults } })
ns.Settings:Register("windows", entries)

function WindowsUI:Refresh(w)
  local frame = _G[w.frame]
  if not frame then return end
  if self:Active() and ns.UF:Get("windows", "frames." .. w.frame) then
    ns.Chrome.Apply(frame, "PortraitFrameTemplate", w.opts)
  else
    ns.Chrome.Restore(frame)
  end
end

function WindowsUI:RefreshAll()
  if not self.ready then return end
  for _, w in ipairs(WINDOWS) do
    if not w.addon or IsAddOnLoaded(w.addon) then self:Refresh(w) end
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  WindowsUI.ready = true
  WindowsUI:RefreshAll()
end)
ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if not WindowsUI.ready then return end
  for _, w in ipairs(WINDOWS) do
    if w.addon == addon then WindowsUI:Refresh(w) end
  end
end)

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "windows" then WindowsUI:RefreshAll() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() WindowsUI:RefreshAll() end)
