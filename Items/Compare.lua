local _, ns = ...

-- Item tooltips compare with equipped gear without Shift, linked items too.
-- From DragonUI's equipmentcompare.lua (MIT, NeticSoul); 5.4.8's GameTooltip honours alwaysCompareItems itself.
local Compare = ns:NewModule("EquipmentCompare", { enabled = true })
ns.EquipmentCompare = Compare

function Compare:Blocker()
  if IsAddOnLoaded("ElvUI") then return "ElvUI" end
end
function Compare:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

-- The CVar goes back off only if this addon was the one that switched it on.
function Compare:Sync()
  local on = self:Active()
  if on and GetCVar("alwaysCompareItems") ~= "1" then
    SetCVar("alwaysCompareItems", "1")
    ns.db.compareWritten = true
  elseif not on and ns.db.compareWritten then
    SetCVar("alwaysCompareItems", "0")
    ns.db.compareWritten = nil
  end
end

local function fill(tip)
  if not Compare:Active() or IsModifiedClick("COMPAREITEMS") or tip:IsEquippedItem() then return end
  local _, link = tip:GetItem()
  if link then GameTooltip_ShowCompareItem(tip, 1) end
end

-- ItemRef.xml hides the comparison on OnLeave; a linked item keeps it while the window is open.
local function hookItemRef()
  local ref = _G["ItemRefTooltip"]
  if not ref then return end
  ref:HookScript("OnTooltipSetItem", fill)
  ref:HookScript("OnLeave", fill)
  ref:HookScript("OnHide", function(self)
    for _, tip in ipairs(self.shoppingTooltips or {}) do tip:Hide() end
  end)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  Compare:Sync()
  if Compare:Active() then hookItemRef() end
end)
