local _, ns = ...

-- Red tint on bag items the character cannot use, and a glow on new items until hovered.
-- From DragonUI's bags_usability.lua and bags_newitems.lua (MIT, NeticSoul); 5.4.8 tracks new items itself (C_NewItems).
local BagItems = {}
ns.BagItems = BagItems

local glows = setmetatable({}, { __mode = "k" })
local hovered = setmetatable({}, { __mode = "k" })
BagItems.glows = glows
local unusable = {}

local SCAN_NAME = "BetterMoPFramesScanTip"
-- A red line on the item tooltip (wrong class, armour type, level, skill) means the character cannot use it.
function BagItems.ScanRed(bag, slot)
  local tip = BagItems.tip
  if not tip then
    tip = CreateFrame("GameTooltip", SCAN_NAME, nil, "GameTooltipTemplate")
    BagItems.tip = tip
  end
  tip:SetOwner(UIParent, "ANCHOR_NONE")
  tip:SetBagItem(bag, slot)
  for i = 2, tip:NumLines() do
    for _, side in ipairs({ "TextLeft", "TextRight" }) do
      local line = _G[SCAN_NAME .. side .. i]
      if line and line:IsShown() and line:GetText() then
        local r, g, b = line:GetTextColor()
        if r > 0.99 and g < 0.2 and b < 0.2 then
          tip:Hide()
          return true
        end
      end
    end
  end
  tip:Hide()
  return false
end

function BagItems.IsUnusable(bag, slot)
  local link = GetContainerItemLink(bag, slot)
  if not link then return false end
  if unusable[link] == nil then unusable[link] = BagItems.ScanRed(bag, slot) end
  return unusable[link]
end

-- Runs after ContainerFrame_UpdateCooldown, which sets the icon back to white or cooldown grey.
local function tint(container, button)
  if not ns.Bags.opt("unusable") or not BagItems.IsUnusable(container, button:GetID()) then return end
  local icon = _G[button:GetName() .. "IconTexture"]
  if icon then icon:SetVertexColor(1, 0.1, 0.1) end
end

local function glow(button)
  local tex = glows[button]
  if tex then return tex end
  tex = button:CreateTexture(nil, "OVERLAY", nil, 7)
  tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  tex:SetBlendMode("ADD")
  tex:SetVertexColor(1, 0.85, 0.3, 0.9)
  tex:SetSize(66, 66)
  tex:SetPoint("CENTER", button, "CENTER", 0, 0)
  glows[button] = tex
  return tex
end

local function onEnter(button)
  local tex = glows[button]
  if not tex or not tex:IsShown() then return end
  tex:Hide()
  C_NewItems.RemoveNewItem(button:GetParent():GetID(), button:GetID())
end

function BagItems.PaintNew(button, bag)
  local new = ns.Bags.opt("newItems") and C_NewItems.IsNewItem(bag, button:GetID())
  if new then
    if not hovered[button] then
      hovered[button] = true
      button:HookScript("OnEnter", onEnter)
    end
    glow(button):Show()
  elseif glows[button] then
    glows[button]:Hide()
  end
end

local function paintNew(frame)
  local bag, name = frame:GetID(), frame:GetName()
  for i = 1, frame.size or 0 do
    local button = _G[name .. "Item" .. i]
    if button then BagItems.PaintNew(button, bag) end
  end
end

function BagItems:Install()
  if self.installed then return end
  self.installed = true
  hooksecurefunc("ContainerFrame_UpdateCooldown", tint)
  hooksecurefunc("ContainerFrame_Update", paintNew)
  for _, event in ipairs({ "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB" }) do
    ns:RegisterEvent(event, function() unusable = {} end)
  end
end
