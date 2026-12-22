-- The Escape menu: a BetterMoPFrames button that opens /bmf, flanked by DragonUI's dragon heads
-- (modules/gamemenu.lua, MIT, (c) NeticSoul), and red buttons. Blizzard's border stays, as in DragonUI:
-- the retail diamond-metal frame read as a second border round the stock one (owner, 2026-12-22).
-- Logout, Quit and the rest are restyled only: their OnClick stays Blizzard's.
local _, ns = ...

local DialogsUI = ns.DialogsUI
local BUTTON_GAP = 2

-- GameMenuFrame.xml, build 18414.
local BUTTONS = { "GameMenuButtonHelp", "GameMenuButtonStore", "GameMenuButtonOptions", "GameMenuButtonUIOptions",
  "GameMenuButtonMacOptions", "GameMenuButtonKeybindings", "GameMenuButtonMacros", "GameMenuButtonRatings",
  "GameMenuButtonLogout", "GameMenuButtonQuit", "GameMenuButtonContinue" }

local button, dragons

-- GameMenuFrame_UpdateVisibleButtons sets the height on every show; ours goes under Return to Game.
local function grow(menu)
  if not button then return end
  menu:SetHeight(menu:GetHeight() + button:GetHeight() + BUTTON_GAP)
  local bottom, mine = menu:GetBottom(), button:GetBottom()
  if bottom and mine and mine < bottom + 10 then menu:SetHeight(menu:GetHeight() + bottom + 12 - mine) end
end

local function create(menu)
  button = CreateFrame("Button", "BetterMoPFramesGameMenuButton", menu, "GameMenuButtonTemplate")
  button:SetText("BetterMoPFrames")
  button:SetPoint("TOP", GameMenuButtonContinue, "BOTTOM", 0, -BUTTON_GAP)
  button:SetScript("OnClick", function()
    PlaySound("igMainMenuOption")
    HideUIPanel(menu)
    ns.Options:Toggle()
  end)
  dragons = DialogsUI.AttachDragons(button)
  dragons:Hide()
  hooksecurefunc("GameMenuFrame_UpdateVisibleButtons", grow)
  grow(menu)
end


DialogsUI.handlers.gameMenu = function(ledger, menu)
  if not button then create(menu) end
  for _, name in ipairs(BUTTONS) do DialogsUI.RedButton(_G[name], ledger) end
  DialogsUI.RedButton(button, ledger)
  ledger:Own(dragons)
end
