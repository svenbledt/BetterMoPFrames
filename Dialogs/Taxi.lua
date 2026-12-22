-- The flight map: retail chrome without a portrait (DragonflightUI's ChangeTaxiFrameMists, MIT) and
-- DragonUI's softened route lines (modules/taxiframe.lua, MIT, (c) NeticSoul). 5.4.8 builds TaxiFrame from
-- BasicFrameTemplateWithInset with a 580 px map, so DragonUI's 330 px resize and 3.3.5 HD maps do not apply.
local _, ns = ...

local DialogsUI = ns.DialogsUI
local ROUTE_ALPHA = 0.85

-- BaseBasicFrameTemplate's border (UIPanelTemplates.xml, build 18414): parentKeys, no names.
local BORDER = { "TopLeftCorner", "TopRightCorner", "TopBorder", "BotLeftCorner", "BotRightCorner", "BottomBorder",
  "LeftBorder", "RightBorder" }

local function fadeRoutes()
  if not DialogsUI:On("taxi") then return end
  for i = 1, NUM_TAXI_ROUTES or 0 do
    local line = _G["TaxiRoute" .. i]
    if line then line:SetAlpha(ROUTE_ALPHA) end
  end
end

local hooked
DialogsUI.handlers.taxi = function(ledger, frame)
  local hide = {}
  for _, key in ipairs(BORDER) do hide[#hide + 1] = frame[key] end
  ns.Chrome.Apply(frame, "NoPortraitFrameTemplate", { stock = false, hide = hide, portrait = false,
    close = frame.CloseButton or false })
  ledger:Undo(function() ns.Chrome.Restore(frame) end)
  if frame.TitleText then ledger:Point(frame.TitleText, "TOP", frame, "TOP", 0, -5) end
  if not hooked then
    hooked = true
    hooksecurefunc("DrawOneHopLines", fadeRoutes)
    hooksecurefunc("TaxiNodeOnButtonEnter", fadeRoutes)
  end
  ledger:Undo(function()
    for i = 1, NUM_TAXI_ROUTES or 0 do
      local line = _G["TaxiRoute" .. i]
      if line then line:SetAlpha(1) end
    end
  end)
end
