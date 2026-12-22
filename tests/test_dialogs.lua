local T = {}

-- Fakes shaped as FrameXML build 18414 builds them (wow-ui-source 86e516d0).
local PANEL_UP = "Interface\\Buttons\\UI-Panel-Button-Up"

-- UIPanelButtonTemplate (SharedUIPanelTemplates.xml): Left/Middle/Right parentKeys, no names.
local function panelButton(a, name, parent)
  local b = a.G.CreateFrame("Button", name, parent)
  for _, part in ipairs({ "Left", "Middle", "Right" }) do
    b[part] = b:CreateTexture(nil, "BACKGROUND")
    b[part]:SetTexture(PANEL_UP)
  end
  b:SetHighlightTexture("Interface\\Buttons\\UI-Panel-Button-Highlight")
  b:SetSize(144, 21)
  return b
end

-- ButtonFrameTemplate regions (SharedUIPanelTemplates.xml).
local TEMPLATE = { "Bg", "TitleBg", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
  "TopTileStreaks", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "BtnCornerLeft",
  "BtnCornerRight", "ButtonBottomBorder" }

local function buttonFrame(a, name, w, h)
  local f = a.world:MakeFrame(name)
  for _, s in ipairs(TEMPLATE) do f:CreateTexture(name .. s, "OVERLAY") end
  f.portrait = a.G[name .. "Portrait"]
  f.portrait:SetSize(60, 60)
  f.portrait:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 7)
  local close = a.G.CreateFrame("Button", name .. "CloseButton", f)
  close:SetSize(32, 32)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 4, 5)
  close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
  f.CloseButton = close
  f:SetSize(w, h)
  return f
end

-- GameMenuFrame.xml / GameMenuFrame.lua.
local MENU_BUTTONS = { "GameMenuButtonHelp", "GameMenuButtonStore", "GameMenuButtonOptions", "GameMenuButtonUIOptions",
  "GameMenuButtonMacOptions", "GameMenuButtonKeybindings", "GameMenuButtonMacros", "GameMenuButtonRatings",
  "GameMenuButtonLogout", "GameMenuButtonQuit", "GameMenuButtonContinue" }

local function gameMenu(a)
  local G = a.G
  local menu = a.world:MakeFrame("GameMenuFrame")
  menu:SetSize(195, 270)
  menu:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background" })
  menu:CreateTexture("GameMenuFrameHeader", "ARTWORK")
  local prev
  for _, name in ipairs(MENU_BUTTONS) do
    local b = panelButton(a, name, menu)
    if prev then b:SetPoint("TOP", prev, "BOTTOM", 0, -1) end
    prev = b
  end
  a.logout = function() a.loggedOut = true end
  G.GameMenuButtonLogout:SetScript("OnClick", a.logout)
  G.GameMenuFrame_UpdateVisibleButtons = function(self) self:SetHeight(270) end
  G.HideUIPanel = function(f) a.hidden = f end
end

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  a.loaded = loaded
  a.G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) a.printed = (a.printed or "") .. text .. "\n" end }
  gameMenu(a)
  if opts.fakes then opts.fakes(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.before then opts.before(a) end
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function set(a, key, value) a.ns.UF:Set("dialogs", "windows." .. key, value, "look") end

function T.game_menu_dialog_chrome_and_red_buttons(load)
  local a = boot(load)
  local menu, D = a.G.GameMenuFrame, a.ns.DialogsUI
  assert(a.ns.Chrome.IsApplied(menu), "no retail dialog border on the game menu")
  assert(a.G.GameMenuFrameHeader:GetAlpha() == 0, "stock header art kept")
  assert(select(4, menu:GetBackdropBorderColor()) == 0, "stock dialog border still drawn")
  for _, name in ipairs(MENU_BUTTONS) do
    assert(D.IsRed(a.G[name]), name .. " not red")
    assert(a.G[name].Left:GetAlpha() == 0, name .. " stock art drawn under the red")
  end
  assert(a.G.GameMenuButtonLogout:GetScript("OnClick") == a.logout, "logout OnClick replaced")
end

function T.game_menu_button_opens_options(load)
  local a = boot(load)
  local b = a.G.BetterMoPFramesGameMenuButton
  assert(b, "no BetterMoPFrames button in the game menu")
  local _, rel = b:GetPoint(1)
  assert(rel == a.G.GameMenuButtonContinue, "button not under Return to Game")
  a.G.GameMenuFrame_UpdateVisibleButtons(a.G.GameMenuFrame)
  assert(a.G.GameMenuFrame:GetHeight() > 270, "menu not grown for the button")
  b:Click()
  assert(a.hidden == a.G.GameMenuFrame, "game menu not closed")
  assert(a.ns.Options.window and a.ns.Options.window:IsShown(), "options window not opened")
end

function T.game_menu_check_off_restores_stock(load)
  local a = boot(load)
  local menu, D = a.G.GameMenuFrame, a.ns.DialogsUI
  set(a, "gameMenu", false)
  assert(not a.ns.Chrome.IsApplied(menu), "dialog border kept")
  assert(a.G.GameMenuFrameHeader:GetAlpha() == 1, "header not back")
  assert(select(4, menu:GetBackdropBorderColor()) == 1, "stock border not back")
  assert(not D.IsRed(a.G.GameMenuButtonQuit) and a.G.GameMenuButtonQuit.Left:GetAlpha() == 1, "quit button still red")
  assert(a.G.BetterMoPFramesGameMenuButton, "our button gone with the look")
  set(a, "gameMenu", true)
  assert(D.IsRed(a.G.GameMenuButtonQuit) and a.ns.Chrome.IsApplied(menu), "look not back with the check on")
end

function T.module_off_leaves_windows_stock(load)
  local a = boot(load, { before = function(a) a.ns.DialogsUI.db.enabled = false end })
  assert(not a.ns.Chrome.IsApplied(a.G.GameMenuFrame), "game menu styled with the module off")
  assert(not a.ns.DialogsUI.IsRed(a.G.GameMenuButtonLogout), "red button with the module off")
end

function T.elvui_leaves_windows_stock(load)
  local a = boot(load, { loaded = { ElvUI = true } })
  assert(not a.ns.Chrome.IsApplied(a.G.GameMenuFrame), "game menu styled with ElvUI loaded")
end

return T
