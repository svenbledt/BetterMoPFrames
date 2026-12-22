local T = {}

-- Regions of PortraitFrameTemplate / ButtonFrameTemplate as SharedUIPanelTemplates.xml (build 18414) names them.
local TEMPLATE = { "Bg", "TitleBg", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
  "TopTileStreaks", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder" }
local BUTTON_BAR = { "BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder" }
local BORDER = { "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder", "BotLeftCorner", "BotRightCorner",
  "BottomBorder", "LeftBorder", "RightBorder", "BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder" }
local CLOSE_UP = "Interface\\Buttons\\UI-Panel-MinimizeButton-Up"

local function window(a, name, buttonBar)
  local G = a.G
  local f = a.world:MakeFrame(name)
  for _, s in ipairs(TEMPLATE) do f:CreateTexture(name .. s, "OVERLAY") end
  if buttonBar then
    for _, s in ipairs(BUTTON_BAR) do f:CreateTexture(name .. s, "BORDER") end
  end
  f.portrait = G[name .. "Portrait"]
  f.portrait:SetSize(60, 60)
  f.portrait:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 7)
  local close = G.CreateFrame("Button", name .. "CloseButton", f)
  close:SetSize(32, 32)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 4, 5)
  close:SetNormalTexture(CLOSE_UP)
  close:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
  close:SetDisabledTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Disabled")
  close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
  f.CloseButton = close
  return f
end

local FRAMEXML = { FriendsFrame = true, PVEFrame = false, MailFrame = true, MerchantFrame = true }

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  for name, bar in pairs(FRAMEXML) do window(a, name, bar) end
  if loaded.Blizzard_TimeManager then
    window(a, "TimeManagerFrame", true)
    a.world:MakeTexture("TimeManagerGlobe")
  end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.before then opts.before(a) end
  a.world:Fire("PLAYER_LOGIN")
  a.loaded = loaded
  return a
end

local function styled(a, name)
  local f = a.G[name]
  local pieces = a.ns.Chrome.Pieces(f)
  if not pieces then return false end
  for _, key in ipairs({ "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner", "TopEdge",
    "BottomEdge", "LeftEdge", "RightEdge" }) do
    local p = pieces[key]
    if not (p and p:IsShown() and tostring(p:GetTexture()):find("Windows\\uiframemetal", 1, true)) then return false end
  end
  return true
end

local function stockHidden(a, name)
  for _, s in ipairs(BORDER) do
    local r = a.G[name .. s]
    if r and r:GetAlpha() ~= 0 then return false, s end
  end
  return true
end

local function stockShown(a, name)
  for _, s in ipairs(BORDER) do
    local r = a.G[name .. s]
    if r and r:GetAlpha() ~= 1 then return false, s end
  end
  return true
end

function T.chrome_laid_over_framexml_windows(load)
  local a = boot(load)
  for name in pairs(FRAMEXML) do
    assert(styled(a, name), name .. ": no retail nine-slice")
    local hidden, which = stockHidden(a, name)
    assert(hidden, name .. ": stock " .. tostring(which) .. " still drawn")
    assert(a.G[name .. "Bg"]:GetAlpha() == 1, name .. ": stock rock background hidden")
  end
  local p = a.G.FriendsFramePortrait
  assert(p:GetWidth() == 56 and p:GetHeight() == 56, "portrait not fitted into the ring")
end

function T.close_button_is_retail_red(load)
  local a = boot(load)
  local close = a.G.MailFrameCloseButton
  assert(close:GetNormalTexture():GetTexture():find("Windows\\redbutton2x", 1, true), "stock close art kept")
  assert(close:GetHighlightTexture():GetTexture():find("Windows\\redbutton2x", 1, true), "stock close glow kept")
  assert(close:GetWidth() == 24 and close:GetNumPoints() == 1, "close button not resized or anchored twice")
end

function T.button_bar_show_keeps_stock_hidden(load)
  local a = boot(load)
  a.G.MailFrameBtnCornerLeft:Show()
  assert(a.G.MailFrameBtnCornerLeft:GetAlpha() == 0, "ButtonFrameTemplate_ShowButtonBar brought the stock bar back")
end

function T.load_on_demand_window_styled_when_its_addon_loads(load)
  local a = boot(load)
  assert(a.G.PlayerTalentFrame == nil, "test setup")
  window(a, "PlayerTalentFrame", true)
  a.loaded.Blizzard_TalentUI = true
  a.world:Fire("ADDON_LOADED", "Blizzard_TalentUI")
  assert(styled(a, "PlayerTalentFrame"), "talent frame not styled on Blizzard_TalentUI load")
  assert(stockHidden(a, "PlayerTalentFrame"), "talent frame stock border kept")
end

function T.load_on_demand_window_loaded_before_login(load)
  local a = boot(load, { loaded = { Blizzard_TimeManager = true } })
  assert(styled(a, "TimeManagerFrame"), "clock window loaded before login not styled")
  assert(a.G.TimeManagerGlobe:GetWidth() == 56, "globe not fitted into the ring")
end

function T.window_check_off_restores_stock(load)
  local a = boot(load)
  local close = a.G.MailFrameCloseButton
  a.ns.UF:Set("windows", "frames.MailFrame", false, "look")
  assert(not styled(a, "MailFrame"), "chrome still shown with the check off")
  assert(stockShown(a, "MailFrame"), "stock border not restored")
  assert(close:GetNormalTexture():GetTexture() == CLOSE_UP, "stock close art not restored")
  local p, _, _, x, y = close:GetPoint(1)
  assert(close:GetWidth() == 32 and p == "TOPRIGHT" and x == 4 and y == 5, "close button geometry not restored")
  local pp, _, _, px, py = a.G.MailFramePortrait:GetPoint(1)
  assert(a.G.MailFramePortrait:GetWidth() == 60 and pp == "TOPLEFT" and px == -6 and py == 7, "portrait not restored")
  assert(styled(a, "FriendsFrame"), "other windows lost their chrome")
  a.ns.UF:Set("windows", "frames.MailFrame", true, "look")
  assert(styled(a, "MailFrame") and stockHidden(a, "MailFrame"), "chrome not back with the check on")
end

function T.module_off_leaves_windows_untouched(load)
  local a = boot(load, { before = function(a) a.ns.WindowsUI.db.enabled = false end })
  for name in pairs(FRAMEXML) do
    assert(not styled(a, name), name .. " styled with the module off")
    assert(stockShown(a, name), name .. " stock border hidden with the module off")
  end
  assert(a.G.FriendsFrameCloseButton:GetNormalTexture():GetTexture() == CLOSE_UP, "close button skinned")
end

function T.elvui_leaves_windows_untouched(load)
  local a = boot(load, { loaded = { ElvUI = true } })
  for name in pairs(FRAMEXML) do
    assert(not styled(a, name), name .. " styled with ElvUI loaded")
  end
  window(a, "PlayerTalentFrame", true)
  a.world:Fire("ADDON_LOADED", "Blizzard_TalentUI")
  assert(not styled(a, "PlayerTalentFrame"), "talent frame styled with ElvUI loaded")
end

function T.chrome_layouts_and_restore(load)
  local a = boot(load)
  local Chrome = a.ns.Chrome
  for _, name in ipairs({ "PortraitFrameTemplate", "PortraitFrameTemplateMinimizable", "NoPortraitFrameTemplate",
    "Dialog", "MetalFrameTemplate", "InsetFrameTemplate" }) do
    assert(Chrome.LAYOUTS[name], "layout " .. name .. " missing")
  end
  local f = a.world:MakeFrame("SomeDialog")
  local extra = f:CreateTexture("SomeDialogBorder", "BORDER")
  Chrome.Apply(f, "Dialog", { hide = { extra }, close = false, portrait = false })
  local corner = Chrome.Pieces(f).TopLeftCorner
  assert(corner:GetTexture():find("Windows\\uiframe-diamondmetal", 1, true), "dialog corner art")
  assert(extra:GetAlpha() == 0, "extra region not hidden")
  assert(Chrome.IsApplied(f), "not marked applied")
  Chrome.Restore(f)
  assert(extra:GetAlpha() == 1 and not corner:IsShown() and not Chrome.IsApplied(f), "dialog not restored")
end

return T
