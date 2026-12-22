local _, ns = ...

-- Loot window and loot rolls. From DragonUI's loot_skin.lua and lootroll.lua (MIT, NeticSoul): quality borders and
-- names on 5.4.8's paged LootFrame (already a portrait frame), a movable roll anchor and auto greed/disenchant.
local LootUI = ns:NewModule("LootUI", { enabled = true })
ns.LootUI = LootUI

function LootUI:Blocker()
  if IsAddOnLoaded("ElvUI") then return "ElvUI" end
end
function LootUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

local anchor = CreateFrame("Frame", "BetterMoPFramesLootRollAnchor", UIParent)
anchor:SetSize(256, 100)

ns.Settings:RegisterMovable({
  key = "lootRoll", module = "LootUI", frame = "BetterMoPFramesLootRollAnchor",
  defaults = { point = { "BOTTOM", "UIParent", "BOTTOM", 0, 220 }, options = { autoGreed = false } },
}, "screen", "Loot rolls")
ns.Settings:Register("lootRoll", {
  { key = "options.autoGreed", kind = "check", label = "Auto greed or disenchant green items at max level",
    group = "features", scope = "look" },
})
ns.UF:RegisterSkin({ key = "lootWindow", module = "LootUI", label = "Loot window",
  defaults = { options = { quality = true, fastLoot = false } } })
ns.Settings:Register("lootWindow", {
  { key = "options.quality", kind = "check", label = "Quality borders and names", group = "features", scope = "look" },
  { key = "options.fastLoot", kind = "check", label = "Fast auto loot", group = "features", scope = "look" },
})

local borders = setmetatable({}, { __mode = "k" })
LootUI.borders = borders

local function border(button)
  local tex = borders[button]
  if tex then return tex end
  tex = button:CreateTexture(nil, "OVERLAY", nil, 6)
  tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  tex:SetBlendMode("ADD")
  tex:SetSize(70, 70)
  tex:SetPoint("CENTER", button, "CENTER", 0, 0)
  borders[button] = tex
  return tex
end

-- Runs after Blizzard painted the row, which greys the name bar on every update.
function LootUI.PaintButton(index)
  local button = _G["LootButton" .. index]
  if not button then return end
  local on = ns.UF:Get("lootWindow", "options.quality")
  local slot = button:IsShown() and button.slot
  local quality = slot and select(4, GetLootSlotInfo(slot))
  if not on or not quality or quality < 2 then
    if borders[button] then borders[button]:Hide() end
    return
  end
  local r, g, b = GetItemQualityColor(quality)
  local tex = border(button)
  tex:SetVertexColor(r, g, b, 0.8)
  tex:Show()
  local bar = _G["LootButton" .. index .. "NameFrame"]
  if bar then bar:SetVertexColor(r * 0.6, g * 0.6, b * 0.6) end
end

-- GroupLootContainer is re-anchored by UIParent_ManageFramePositions; it follows our anchor instead.
local placing
local function follow(container)
  if placing then return end
  placing = true
  container:ClearAllPoints()
  container:SetPoint("BOTTOM", anchor, "BOTTOM", 0, 0)
  placing = false
end

function LootUI.OnRoll(rollId)
  if not ns.UF:Get("lootRoll", "options.autoGreed") or UnitLevel("player") ~= GetMaxPlayerLevel() then return end
  local _, _, _, quality, bindOnPickUp, _, canGreed, canDisenchant = GetLootRollItemInfo(rollId)
  if quality ~= 2 or bindOnPickUp then return end
  if canDisenchant then
    RollOnLoot(rollId, 3)
  elseif canGreed then
    RollOnLoot(rollId, 2)
  end
end

function LootUI:Build()
  if self.built then return end
  self.built = true
  hooksecurefunc("LootFrame_UpdateButton", LootUI.PaintButton)
  local container = _G["GroupLootContainer"]
  if container then
    hooksecurefunc(container, "SetPoint", follow)
    follow(container)
  end
  ns:RegisterEvent("START_LOOT_ROLL", function(_, rollId) LootUI.OnRoll(rollId) end)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if LootUI:Active() then LootUI:Build() end
end)

-- BetterBlizzFrames' fast loot: LOOT_OPENED's argument is 1 when auto loot opened it (LootFrame.lua 18414).
-- Slots go last first, so taking one never renumbers the slots still to take.
ns:RegisterEvent("LOOT_OPENED", function(_, autoLoot)
  if autoLoot ~= 1 or not LootUI:Active() or not ns.UF:Get("lootWindow", "options.fastLoot") then return end
  for i = GetNumLootItems(), 1, -1 do LootSlot(i) end
end)
