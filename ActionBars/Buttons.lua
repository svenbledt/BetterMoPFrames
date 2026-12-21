local _, ns = ...

-- Retail art on Blizzard's own action buttons. Atlas rects and the 79-cell canvas are
-- DragonUI's (modules/buttons.lua, utils/atlas.lua; MIT, (c) NeticSoul); the art is Blizzard's.
local Buttons = { art = {} }
ns.Buttons = Buttons

local NEW, NEW2 = "ActionBars\\uiactionbar2x_new", "ActionBars\\uiactionbar2x_new2"
local function rect(l, r, t, b) return { l / 512, r / 512, t / 1024, b / 1024 } end
local FRAME, SLOT = rect(359, 451, 649, 739), rect(359, 487, 209, 333)
local HIGHLIGHT, PUSHED = rect(360, 452, 186, 276), rect(361, 453, 353, 443)
local EQUIPPED, FLASH = rect(361, 453, 449, 539), rect(358, 450, 92, 182)
local SKINNERS = { "Masque", "ButtonFacade" }

ns.UF:RegisterSkin({ key = "buttons", module = "ActionBars", label = "Buttons", defaults = {} })

function Buttons:SkinBlocked()
  for _, name in ipairs(SKINNERS) do
    if IsAddOnLoaded(name) then return name end
  end
end

function Buttons:Each(fn)
  for _, bar in ipairs(ns.ActionBarList) do
    for i = 1, bar.count do
      local button = _G[bar.pattern:format(i)]
      if button then fn(button, bar) end
    end
  end
end

-- Retail's 79-px icon opening inside a 92x90 frame: the art reaches 9 right, 4 up, 4 left, 7 down.
local function canvas(tex, button, right, top, left, bottom)
  local c = button:GetWidth() / 79
  tex:ClearAllPoints()
  tex:SetPoint("TOPRIGHT", button, "TOPRIGHT", right * c, top * c)
  tex:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", -left * c, -bottom * c)
end

local function dress(tex, button, sheet, coords)
  if not tex then return end
  tex:SetTexture(ns.UF.Media(sheet))
  tex:SetTexCoord(unpack(coords))
  canvas(tex, button, 9, 4, 4, 7)
end

local function skinButton(button, bar)
  local name = button:GetName()
  local art = Buttons.art[button]
  if not art then
    art = { frame = button:CreateTexture(nil, "ARTWORK", nil, 7) }
    if bar.key == "mainbar" then art.slot = button:CreateTexture(nil, "BACKGROUND", nil, -8) end
    Buttons.art[button] = art
  end
  dress(art.frame, button, NEW, FRAME)
  if art.slot then
    art.slot:SetTexture(ns.UF.Media(NEW))
    art.slot:SetTexCoord(unpack(SLOT))
    canvas(art.slot, button, 7, 4, 4, 7)
  end
  local stock = _G[name .. "NormalTexture"]
  if stock then stock:SetAlpha(0) end
  button:SetPushedTexture(ns.UF.Media(NEW2))
  dress(button:GetPushedTexture(), button, NEW2, PUSHED)
  button:SetHighlightTexture(ns.UF.Media(NEW2))
  dress(button:GetHighlightTexture(), button, NEW2, HIGHLIGHT)
  if button.SetCheckedTexture then
    button:SetCheckedTexture(ns.UF.Media(NEW2))
    dress(button:GetCheckedTexture(), button, NEW2, HIGHLIGHT)
  end
  dress(_G[name .. "Border"], button, NEW2, EQUIPPED)
  dress(_G[name .. "Flash"], button, NEW2, FLASH)
  local icon = _G[name .. "Icon"]
  if icon then icon:SetTexCoord(0.05, 0.95, 0.05, 0.95) end
end

-- Buttons are protected: their art waits for the end of combat like any placement.
function Buttons:Refresh()
  if not ns.ActionBars:Active() or self:SkinBlocked() then return end
  ns.Secure:Run("buttons:art", function() self:Each(skinButton) end)
end

ns:RegisterEvent("PLAYER_LOGIN", function() Buttons:Refresh() end)
