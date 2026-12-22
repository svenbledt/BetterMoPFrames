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

-- GuildFrame (Blizzard_GuildUI.xml, build 18414): ButtonFrameTemplate, the tabard as its portrait, five
-- CharacterFrameTabButtonTemplate tabs; GuildFrame_OnShow re-anchors them 15 px into each other.
local function tabButton(a, name, f)
  local G = a.G
  local t = G.CreateFrame("Button", name, f)
  t:SetSize(10, 32)
  for _, part in ipairs({ "Left", "Middle", "Right" }) do
    t:CreateTexture(name .. part, "BACKGROUND"):SetSize(part == "Middle" and 88 or 20, 32)
    t:CreateTexture(name .. part .. "Disabled", "BACKGROUND"):SetSize(part == "Middle" and 88 or 20, 35)
  end
  t:CreateFontString(name .. "Text"):SetText(name)
  return t
end

local function guildChain(G)
  G.GuildFrameTab1:ClearAllPoints()
  G.GuildFrameTab1:SetPoint("BOTTOMLEFT", G.GuildFrame, "BOTTOMLEFT", 11, -30)
  for i = 2, 5 do
    G["GuildFrameTab" .. i]:ClearAllPoints()
    G["GuildFrameTab" .. i]:SetPoint("LEFT", G["GuildFrameTab" .. (i - 1)], "RIGHT", -15, 0)
  end
end

local function openGuild(a)
  local G = a.G
  local f = window(a, "GuildFrame", true)
  for _, n in ipairs({ "TabardBackground", "TabardEmblem", "TabardBorder" }) do f:CreateTexture("GuildFrame" .. n, "ARTWORK") end
  G.GuildFrameTabardBackground:SetTexture("Interface\\GuildFrame\\GuildFrame")
  G.GuildFrameTabardBackground:SetTexCoord(0.63183594, 0.69238281, 0.61914063, 0.74023438)
  G.GuildFrameTabardEmblem:SetSize(64, 64)
  for i = 1, 5 do tabButton(a, "GuildFrameTab" .. i, f) end
  G.PanelTemplates_TabResize = function() end
  G.PanelTemplates_SelectTab = function() end
  G.PanelTemplates_DeselectTab = function() end
  G.GuildFrame_OnShow = function() guildChain(G) end
  guildChain(G)
  a.loaded.Blizzard_GuildUI = true
  a.world:Fire("ADDON_LOADED", "Blizzard_GuildUI")
  return f
end

function T.guild_window_gets_retail_frame_and_tabs(load)
  local a = boot(load)
  local G = a.G
  openGuild(a)
  assert(styled(a, "GuildFrame"), "guild window kept the stock frame")
  assert(G.GuildFrameTabardEmblem:GetWidth() == 56, "guild emblem not fitted into the ring")
  -- Owner 2026-12-23: with the background hidden the guild-tinted emblem vanished on the dark ring.
  local bg = G.GuildFrameTabardBackground
  assert(G.GuildFrameTabardBorder:GetAlpha() == 0, "square tabard border left around the ring")
  assert(bg:GetAlpha() == 1 and tostring(bg:GetTexture()):find("TempPortraitAlphaMask", 1, true), "no round guild-colour backing")
  assert(bg:GetWidth() == 56 and bg:GetTexCoord() == 0, "backing not fitted into the ring")
  local function retailChain()
    for i = 2, 5 do
      local p, rel, rp, x = G["GuildFrameTab" .. i]:GetPoint(1)
      if not (p == "TOPLEFT" and rel == G["GuildFrameTab" .. (i - 1)] and rp == "TOPRIGHT" and x == 1) then return false end
    end
    return tostring(G.GuildFrameTab3Left:GetTexture()):find("uiframetabs", 1, true) ~= nil
  end
  assert(retailChain(), "guild tabs not in the retail strip")
  G.GuildFrame_OnShow(G.GuildFrame)
  assert(retailChain(), "GuildFrame_OnShow put the stock overlap back")
  a.ns.UF:Set("windows", "frames.GuildFrame", false, "look")
  local p, rel, rp, x = G.GuildFrameTab2:GetPoint(1)
  assert(p == "LEFT" and rel == G.GuildFrameTab1 and rp == "RIGHT" and x == -15, "stock guild tab chain not restored")
  assert(G.GuildFrameTabardBorder:GetAlpha() == 1, "tabard border not restored")
  assert(bg:GetTexture() == "Interface\\GuildFrame\\GuildFrame", "tabard background art not restored")
end

-- Owner 2026-12-23: every tabbed window gets retail tabs. Stock chains as their 18414 XML lays them out.
local function stockStrip(a, frame, count)
  local G = a.G
  for i = 1, count do
    local t = tabButton(a, frame .. "Tab" .. i, G[frame])
    if i == 1 then t:SetPoint("BOTTOMLEFT", G[frame], "BOTTOMLEFT", 5, -30)
    else t:SetPoint("LEFT", G[frame .. "Tab" .. (i - 1)], "RIGHT", -15, 0) end
  end
end

local function panelStubs(G)
  G.PanelTemplates_TabResize = function() end
  G.PanelTemplates_SelectTab = function() end
  G.PanelTemplates_DeselectTab = function() end
end

local function retailStrip(a, frame, count)
  local G = a.G
  local prev
  for i = 1, count do
    local t = G[frame .. "Tab" .. i]
    if t:IsShown() then
      if not tostring(G[frame .. "Tab" .. i .. "Left"]:GetTexture()):find("uiframetabs", 1, true) then return false end
      local p, rel, rp, x = t:GetPoint(1)
      if prev and not (p == "TOPLEFT" and rel == prev and rp == "TOPRIGHT" and x == 1) then return false end
      if not prev and not (p == "TOPLEFT" and rel == G[frame] and rp == "BOTTOMLEFT") then return false end
      prev = t
    end
  end
  return true
end

local STRIPS = { FriendsFrame = 4, MailFrame = 2, MerchantFrame = 2, PVEFrame = 2 }

function T.every_tabbed_window_gets_retail_tabs(load)
  local a = boot(load, { before = function(a)
    panelStubs(a.G)
    for frame, count in pairs(STRIPS) do stockStrip(a, frame, count) end
  end })
  local G = a.G
  for frame, count in pairs(STRIPS) do assert(retailStrip(a, frame, count), frame .. " tabs not in the retail strip") end
  G.FriendsFrameTab2:Hide()
  assert(retailStrip(a, "FriendsFrame", 4), "strip left a gap for a hidden tab")
  G.FriendsFrameTab2:Show()
  assert(retailStrip(a, "FriendsFrame", 4), "re-shown tab not back in the strip")
  a.ns.UF:Set("windows", "frames.FriendsFrame", false, "look")
  local p, rel, rp, x = G.FriendsFrameTab3:GetPoint(1)
  assert(p == "LEFT" and rel == G.FriendsFrameTab2 and rp == "RIGHT" and x == -15, "stock friends chain not restored")
  assert(not tostring(G.FriendsFrameTab3Left:GetTexture()):find("uiframetabs", 1, true), "retail art kept with the check off")
  assert(retailStrip(a, "MailFrame", 2), "other windows lost their tabs")
end

function T.talent_tabs_stay_retail_after_update_tabs(load)
  local a = boot(load)
  local G = a.G
  panelStubs(G)
  window(a, "PlayerTalentFrame", true)
  stockStrip(a, "PlayerTalentFrame", 4)
  G.PlayerTalentFrameTab4:Hide()
  G.PlayerTalentFrame_UpdateTabs = function()
    local x = 15
    for i = 1, 4 do
      local t = G["PlayerTalentFrameTab" .. i]
      if t:IsShown() then
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", G.PlayerTalentFrame, "BOTTOMLEFT", x, 1)
        x = x + 60
      end
    end
  end
  a.loaded.Blizzard_TalentUI = true
  a.world:Fire("ADDON_LOADED", "Blizzard_TalentUI")
  assert(retailStrip(a, "PlayerTalentFrame", 4), "talent tabs not in the retail strip")
  G.PlayerTalentFrame_UpdateTabs()
  assert(retailStrip(a, "PlayerTalentFrame", 4), "PlayerTalentFrame_UpdateTabs put the stock layout back")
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
