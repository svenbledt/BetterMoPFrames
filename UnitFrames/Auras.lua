-- Target and focus aura icons get the retail icon border. Aura buttons are made
-- on demand by TargetFrame_UpdateAuras, so this hooks it instead of using a skin.
local _, ns = ...

local BORDER = "Shared\\uiactionbar2x"
local bordered = setmetatable({}, { __mode = "k" })

local function borderFor(button)
  local border = bordered[button]
  if not border then
    border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture(ns.UF.Media(BORDER))
    border:SetTexCoord(0.701171875, 0.880859375, 0.31689453125, 0.36083984375)
    border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0.25)
    border:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1.75, -0.75)
    bordered[button] = border
  end
  return border
end
ns.AuraBorder = borderFor

local function eachShown(prefix, fn)
  local i = 1
  local button = _G[prefix .. i]
  while button do
    if button:IsShown() then fn(button, prefix .. i) end
    i = i + 1
    button = _G[prefix .. i]
  end
end

local function restyle(frame)
  local name = frame and frame:GetName()
  if not name then return end
  eachShown(name .. "Buff", function(button) borderFor(button) end)
  eachShown(name .. "Debuff", function(button, buttonName)
    local border = borderFor(button)
    local slot = _G[buttonName .. "Border"]
    if slot then
      border:SetVertexColor(slot:GetVertexColor())
      slot:SetAlpha(0)
    end
  end)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if type(_G.TargetFrame_UpdateAuras) == "function" then hooksecurefunc("TargetFrame_UpdateAuras", restyle) end
end)
