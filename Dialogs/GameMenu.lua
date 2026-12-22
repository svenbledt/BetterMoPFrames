-- The Escape menu: a BetterMoPFrames button that opens /bmf, flanked by DragonUI's dragon heads
-- (modules/gamemenu.lua, MIT, (c) NeticSoul), and the retail dialog border with red buttons.
-- Logout, Quit and the rest are restyled only: their OnClick stays Blizzard's.
local _, ns = ...

local DialogsUI = ns.DialogsUI
local BUTTON_GAP = 2
local BG_INSET = 6

-- GameMenuFrame.xml, build 18414.
local BUTTONS = { "GameMenuButtonHelp", "GameMenuButtonStore", "GameMenuButtonOptions", "GameMenuButtonUIOptions",
  "GameMenuButtonMacOptions", "GameMenuButtonKeybindings", "GameMenuButtonMacros", "GameMenuButtonRatings",
  "GameMenuButtonLogout", "GameMenuButtonQuit", "GameMenuButtonContinue" }

local button, dragons
-- GameMenuFrame.xml (18414); a zero-alpha border colour still let the stock edge show under the retail one.
local STOCK_BACKDROP = { bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
  edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32,
  insets = { left = 11, right = 12, top = 12, bottom = 11 } }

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
  -- The rail sits at the menu's edge; a fill out to the edge showed past it as a second border.
  bg:SetPoint("TOPLEFT", menu, "TOPLEFT", BG_INSET, -BG_INSET)
  bg:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -BG_INSET, BG_INSET)
  return bg
end

local bg
DialogsUI.handlers.gameMenu = function(ledger, menu)
  if not button then create(menu) end
  ns.Chrome.Apply(menu, "Dialog", { stock = false, hide = { "GameMenuFrameHeader" }, portrait = false, close = false })
  ledger:Undo(function() ns.Chrome.Restore(menu) end)
  menu:SetBackdrop(nil)
  ledger:Undo(function() menu:SetBackdrop(STOCK_BACKDROP) end)
  bg = bg or background(menu)
  ledger:Own(bg)
  for _, name in ipairs(BUTTONS) do DialogsUI.RedButton(_G[name], ledger) end
  DialogsUI.RedButton(button, ledger)
  ledger:Own(dragons)
end
