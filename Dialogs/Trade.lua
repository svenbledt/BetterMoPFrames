-- The trade window: retail chrome, and a second portrait ring with a metal rail down the recipient's
-- half, after DragonflightUI's ChangeTradeFrame (MIT, (c) Karl-Heinz Schneider); red buttons as DragonUI.
local _, ns = ...

local DialogsUI = ns.DialogsUI
local Chrome = ns.Chrome

-- The ring sits where Chrome puts the main one relative to its portrait: 11 px left, 12 px up.
local RING_X, RING_Y = -11, 12

local ring, rail, corner

local function build(frame)
  ring = frame:CreateTexture(nil, "OVERLAY")
  ring:SetDrawLayer("OVERLAY", 7)
  Chrome.SetAtlas(ring, "UI-Frame-PortraitMetal-CornerTopLeft", true)
  ring:SetPoint("TOPLEFT", TradeFrameRecipientPortrait, "TOPLEFT", RING_X, RING_Y)
  corner = frame:CreateTexture(nil, "OVERLAY")
  Chrome.SetAtlas(corner, "UI-Frame-Metal-CornerBottomLeft", true)
  corner:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", -183, -3)
  rail = frame:CreateTexture(nil, "OVERLAY")
  Chrome.SetAtlas(rail, "!UI-Frame-Metal-EdgeLeft", true)
  rail:SetPoint("TOPLEFT", ring, "BOTTOMLEFT", 6, 20)
  rail:SetPoint("BOTTOMLEFT", corner, "TOPLEFT", 0, -20)
  for _, tex in ipairs({ ring, corner, rail }) do tex:Hide() end
end

DialogsUI.handlers.trade = function(ledger, frame)
  if not ring then build(frame) end
  Chrome.Apply(frame, "PortraitFrameTemplate", { portrait = { "$parentPortrait", "TradeFramePlayerPortrait" } })
  ledger:Undo(function() Chrome.Restore(frame) end)
  local portrait = TradeFrameRecipientPortrait
  ledger:Size(portrait, 56, 56)
  ledger:Point(portrait, "TOPLEFT", frame, "TOPRIGHT", -178, 5)
  for _, region in ipairs({ TradeRecipientPortraitFrame, TradeRecipientBotLeftCorner, TradeRecipientLeftBorder }) do
    ledger:Alpha(region, 0)
  end
  for _, tex in ipairs({ ring, corner, rail }) do ledger:Own(tex) end
  ledger:AddPoint(TradeRecipientBG, "BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
  ledger:Point(TradeFramePlayerNameText, "TOPLEFT", frame, "TOPLEFT", 59, -5)
  DialogsUI.RedButton(TradeFrameTradeButton, ledger)
  DialogsUI.RedButton(TradeFrameCancelButton, ledger)
end
