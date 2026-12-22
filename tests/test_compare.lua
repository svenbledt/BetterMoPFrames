local T = {}

-- ItemRefTooltip as ItemRef.xml (18414) builds it: shoppingTooltips list, OnTooltipSetItem/OnLeave/OnHide scripts.
local function boot(load, before)
  local a = load()
  local G = a.G
  local ref = a.world:MakeFrame("ItemRefTooltip")
  ref.shoppingTooltips = {}
  for i = 1, 3 do ref.shoppingTooltips[i] = a.world:MakeFrame("ItemRefShoppingTooltip" .. i) end
  function ref:IsEquippedItem() return a.equipped end
  function ref:GetItem() return "Helm", a.link end
  ref:SetScript("OnTooltipSetItem", function() end)
  ref:SetScript("OnLeave", function(self) for _, f in ipairs(self.shoppingTooltips) do f:Hide() end end)
  ref:SetScript("OnHide", function() end)
  a.ref = ref
  a.compared = 0
  G.GameTooltip_ShowCompareItem = function(self)
    a.compared = a.compared + 1
    for _, f in ipairs(self.shoppingTooltips) do f:Show() end
  end
  G.IsModifiedClick = function() return false end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.compare_sets_cvar_and_remembers_it(load)
  local a = boot(load)
  assert(a.world.cvars.alwaysCompareItems == "1", "alwaysCompareItems not switched on")
  assert(a.ns.db.compareWritten, "did not record that it wrote the setting")
end

function T.compare_leaves_players_own_setting(load)
  local a = boot(load, function(a) a.world.cvars.alwaysCompareItems = "1" end)
  assert(not a.ns.db.compareWritten, "claimed a setting the player had already turned on")
end

function T.compare_item_ref_tooltip(load)
  local a = boot(load)
  a.link = "item:1"
  a.ref:GetScript("OnTooltipSetItem")(a.ref)
  assert(a.compared == 1, "linked item not compared")
  a.ref:GetScript("OnLeave")(a.ref)
  assert(a.ref.shoppingTooltips[1]:IsShown(), "comparison not refilled after the mouse left")
  a.ref:GetScript("OnHide")(a.ref)
  assert(not a.ref.shoppingTooltips[1]:IsShown(), "comparison left open after the tooltip closed")
  a.equipped = true
  a.compared = 0
  a.ref:GetScript("OnTooltipSetItem")(a.ref)
  assert(a.compared == 0, "an equipped item compared with itself")
end

function T.compare_off_restores_cvar(load)
  local a = boot(load)
  a.ns.EquipmentCompare.db.enabled = false
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.ns.EquipmentCompare:Sync()
  assert(a.world.cvars.alwaysCompareItems == "0", "setting not handed back")
  assert(not a.ns.db.compareWritten, "flag kept after handing back")
end

return T
