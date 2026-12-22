-- Retail's red three-slice panel button over a Blizzard UIPanelButtonTemplate button, DragonUI's
-- SkinRedButton (utils/redbutton.lua, MIT, (c) NeticSoul). Restyle only: the button keeps its own
-- OnClick, its stock Left/Middle/Right art is hidden by alpha, and nothing is written onto it.
local _, ns = ...

local DialogsUI = ns.DialogsUI
local SHEET = "Dialogs\\redbutton3slice"
-- Native art size of one cap; the caps scale with the button's height so the corner radius holds.
local CAP_W, ART_H = 114, 128
local STATES = {
  NORMAL = { cap = { 4 / 256, 61 / 256, 76 / 256, 140 / 256 }, mid = { 4 / 256, 36 / 256, 148 / 256, 212 / 256 } },
  PUSHED = { cap = { 136 / 256, 193 / 256, 76 / 256, 140 / 256 }, mid = { 84 / 256, 116 / 256, 148 / 256, 212 / 256 } },
  DISABLED = { cap = { 70 / 256, 127 / 256, 76 / 256, 140 / 256 }, mid = { 44 / 256, 76 / 256, 148 / 256, 212 / 256 } },
}
-- The highlight is one strip of all three pieces, so a cap's share is its width over the assembled 441.
local HL_LEFT, HL_RIGHT, HL_TOP, HL_BOTTOM = 4 / 256, 225 / 256, 4 / 256, 68 / 256
local HL_CAP = (HL_RIGHT - HL_LEFT) * (CAP_W / 441)

local skins = setmetatable({}, { __mode = "k" })

local function disabled(button)
  local on = button:IsEnabled()
  return not on or on == 0
end

local function stateOf(button)
  if disabled(button) then return "DISABLED" end
  if button:GetButtonState() == "PUSHED" then return "PUSHED" end
  return "NORMAL"
end

local function resize(button, skin)
  local height = button:GetHeight()
  if height <= 0 then return end
  local cap = CAP_W * height / ART_H
  local width = button:GetWidth()
  if width > 0 and cap * 2 > width * 0.8 then cap = width * 0.4 end
  for _, tex in ipairs({ skin.left, skin.right, skin.hlLeft, skin.hlRight }) do tex:SetSize(cap, height) end
end

local function paint(button, state)
  local skin = skins[button]
  if not (skin and skin.on) then return end
  state = state or stateOf(button)
  local rect = STATES[state]
  skin.left:SetTexCoord(rect.cap[1], rect.cap[2], rect.cap[3], rect.cap[4])
  skin.right:SetTexCoord(rect.cap[2], rect.cap[1], rect.cap[3], rect.cap[4])
  skin.middle:SetTexCoord(rect.mid[1], rect.mid[2], rect.mid[3], rect.mid[4])
  -- The sheet's disabled row is still red; draining the colour is what reads as unavailable.
  local shade = state == "DISABLED" and 0.55 or 1
  for _, tex in ipairs({ skin.left, skin.right, skin.middle }) do
    tex:SetDesaturated(state == "DISABLED")
    tex:SetVertexColor(shade, shade, shade)
  end
  resize(button, skin)
end

local function glow(skin, shown)
  for _, tex in ipairs({ skin.hlLeft, skin.hlRight, skin.hlMiddle }) do
    if shown then tex:Show() else tex:Hide() end
  end
end

local function build(button)
  local skin = {}
  local media = ns.UF.Media(SHEET)
  local function piece(layer, sub)
    local tex = button:CreateTexture(nil, layer, nil, sub)
    tex:SetTexture(media)
    tex:Hide()
    return tex
  end
  skin.left, skin.right, skin.middle = piece("BACKGROUND"), piece("BACKGROUND"), piece("BACKGROUND")
  skin.left:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
  skin.right:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
  skin.middle:SetPoint("TOPLEFT", skin.left, "TOPRIGHT", 0, 0)
  skin.middle:SetPoint("BOTTOMRIGHT", skin.right, "BOTTOMLEFT", 0, 0)
  skin.hlLeft, skin.hlRight, skin.hlMiddle = piece("ARTWORK", 2), piece("ARTWORK", 2), piece("ARTWORK", 2)
  skin.hlLeft:SetTexCoord(HL_LEFT, HL_LEFT + HL_CAP, HL_TOP, HL_BOTTOM)
  skin.hlLeft:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
  skin.hlRight:SetTexCoord(HL_LEFT + HL_CAP, HL_LEFT, HL_TOP, HL_BOTTOM)
  skin.hlRight:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
  skin.hlMiddle:SetTexCoord(HL_LEFT + HL_CAP, HL_RIGHT - HL_CAP, HL_TOP, HL_BOTTOM)
  skin.hlMiddle:SetAllPoints(skin.middle)
  for _, tex in ipairs({ skin.hlLeft, skin.hlRight, skin.hlMiddle }) do tex:SetBlendMode("ADD") end
  button:HookScript("OnEnter", function(self)
    if skin.on and not disabled(self) then glow(skin, true) end
  end)
  button:HookScript("OnLeave", function(self)
    glow(skin, false)
    paint(self)
  end)
  button:HookScript("OnMouseDown", function(self) paint(self, disabled(self) and "DISABLED" or "PUSHED") end)
  -- Next frame: GetButtonState can still read PUSHED inside OnMouseUp, which would re-pin the art.
  button:HookScript("OnMouseUp", function(self) DialogsUI:After(0, function() paint(self) end) end)
  button:HookScript("OnEnable", function(self) paint(self, "NORMAL") end)
  button:HookScript("OnDisable", function(self) paint(self, "DISABLED") end)
  button:HookScript("OnSizeChanged", function(self) if skin.on then resize(self, skin) end end)
  button:HookScript("OnShow", function(self) paint(self) end)
  return skin
end

local function stock(button)
  local name = button:GetName() or ""
  local out = {}
  for _, part in ipairs({ "Left", "Middle", "Right" }) do out[#out + 1] = button[part] or _G[name .. part] end
  for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture", "GetHighlightTexture" }) do
    out[#out + 1] = button[get](button)
  end
  return out
end

-- Red art on `button` until `ledger` runs.
function DialogsUI.RedButton(button, ledger)
  if not button then return end
  local skin = skins[button] or build(button)
  skins[button] = skin
  for _, region in ipairs(stock(button)) do ledger:Alpha(region, 0) end
  skin.on = true
  for _, tex in ipairs({ skin.left, skin.right, skin.middle }) do tex:Show() end
  paint(button)
  ledger:Undo(function()
    skin.on = false
    glow(skin, false)
    for _, tex in ipairs({ skin.left, skin.right, skin.middle }) do tex:Hide() end
  end)
end

function DialogsUI.IsRed(button)
  local skin = skins[button]
  return skin ~= nil and skin.on == true
end
