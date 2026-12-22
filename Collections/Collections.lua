-- Collections: 5.4.8's own Mount and Pet Journal (PetJournalParent, Blizzard_PetJournal build 18414) in the
-- retail look of DragonUI's modules/collections (MIT, (c) NeticSoul). DragonUI builds the whole window because
-- 3.3.5a has none; 5.4.8 has it, so only its look changes (docs/2026-12-22-maps-port.md). The window chrome
-- itself is WindowsUI's ("Mounts and pets"); this adds the retail tab strip.
local _, ns = ...

local CollectionsUI = ns:NewModule("CollectionsUI", { enabled = true })
ns.CollectionsUI = CollectionsUI

local BLOCKERS = { "ElvUI", "Tukui", "Aurora" }
function CollectionsUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function CollectionsUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.UF:RegisterSkin({ key = "collections", module = "CollectionsUI", label = "Collections",
  defaults = { options = { tabs = true } } })
ns.Settings:Register("collections", {
  { key = "options.tabs", kind = "check", label = "Retail tabs on the mount and pet journal", group = "features", scope = "look" },
})

local ADDON, FRAME = "Blizzard_PetJournal", "PetJournalParent"

-- Whitemane's server adds WMCollectionsTab3 onward (Toy Box, Heirlooms, Appearances) after the journal
-- loads (in-game probe 2026-12-22), so the strip is re-read whenever the window opens.
local SERVER_TABS = "WMCollectionsTab"

local function tabs()
  local out = {}
  for i = 1, 2 do out[#out + 1] = _G[FRAME .. "Tab" .. i] end
  local i = 3
  while _G[SERVER_TABS .. i] do
    out[#out + 1] = _G[SERVER_TABS .. i]
    i = i + 1
  end
  return out
end

-- Blizzard's XML chain: Tab1 under the frame (11, 2), each next tab 16 px into the previous one's right edge.
local function stockChain(list)
  list[1]:ClearAllPoints()
  list[1]:SetPoint("TOPLEFT", _G[FRAME], "BOTTOMLEFT", 11, 2)
  for i = 2, #list do
    list[i]:ClearAllPoints()
    list[i]:SetPoint("LEFT", list[i - 1], "RIGHT", -16, 0)
  end
end

function CollectionsUI:Refresh()
  if not self.ready or not IsAddOnLoaded(ADDON) or not _G[FRAME] then return end
  local list = tabs()
  if #list < 2 then return end
  if self:Active() and ns.UF:Get("collections", "options.tabs") then
    for _, t in ipairs(list) do ns.RetailTabs.Skin(t) end
    -- numTabs stays 2, so PanelTemplates_UpdateTabs never deselects the server's tabs; a selected one is disabled.
    for i = 3, #list do
      if list[i]:IsEnabled() then PanelTemplates_DeselectTab(list[i]) end
    end
    ns.RetailTabs.Chain(list, _G[FRAME])
  elseif ns.RetailTabs.IsSkinned(list[1]) then
    for _, t in ipairs(list) do ns.RetailTabs.Restore(t) end
    stockChain(list)
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  CollectionsUI.ready = true
  CollectionsUI:Refresh()
end)
ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if addon ~= ADDON then return end
  CollectionsUI:Refresh()
  local frame = _G[FRAME]
  if frame and not CollectionsUI.showHooked then
    CollectionsUI.showHooked = true
    frame:HookScript("OnShow", function() CollectionsUI:Refresh() end)
  end
end)

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "collections" then CollectionsUI:Refresh() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() CollectionsUI:Refresh() end)
