-- The Escape menu: a BetterMoPFrames button that opens /bmf, flanked by DragonUI's dragon heads
-- (modules/gamemenu.lua, MIT, (c) NeticSoul), and the retail dialog border with red buttons.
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

local function background(menu)
  local bg = menu:CreateTexture(nil, "BACKGROUND")
  bg:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Background", true)
  bg:SetHorizTile(true)
  bg:SetVertTile(true)
  bg:SetAllPoints(menu)
  return bg
end

local bg
DialogsUI.handlers.gameMenu = function(ledger, menu)
  if not button then create(menu) end
  ns.Chrome.Apply(menu, "Dialog", { stock = false, hide = { "GameMenuFrameHeader" }, portrait = false, close = false })
  ledger:Undo(function() ns.Chrome.Restore(menu) end)
  -- The stock backdrop sits 11 px inside the edge; the retail border needs the fill out to it.
  local r, g, b, a = menu:GetBackdropBorderColor()
  local br, bgc, bb, ba = menu:GetBackdropColor()
  menu:SetBackdropBorderColor(r, g, b, 0)
  menu:SetBackdropColor(br, bgc, bb, 0)
  ledger:Undo(function()
    menu:SetBackdropBorderColor(r, g, b, a)
    menu:SetBackdropColor(br, bgc, bb, ba)
  end)
  bg = bg or background(menu)
  ledger:Own(bg)
  for _, name in ipairs(BUTTONS) do DialogsUI.RedButton(_G[name], ledger) end
  DialogsUI.RedButton(button, ledger)
  ledger:Own(dragons)
end
