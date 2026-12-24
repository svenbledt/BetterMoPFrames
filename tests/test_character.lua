local T = {}

-- Fakes shaped as FrameXML build 18414 builds them: CharacterFrame.xml (ButtonFrameTemplate, CharacterFrameTab1-4),
-- PaperDollFrame.xml, ReputationFrame.xml and Blizzard_TokenUI.xml; only the regions the module touches.
local TEMPLATE = { "Bg", "TitleBg", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
  "TopTileStreaks", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "BtnCornerLeft",
  "BtnCornerRight", "ButtonBottomBorder" }
local TAB_PARTS = { "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }
local TAB_TEXT = { "Character", "Pet", "Reputation", "Currency" }
local SLOTS = { Head = 1, Neck = 2, Shoulder = 3, Shirt = 4, Chest = 5, Waist = 6, Legs = 7, Feet = 8, Wrist = 9,
  Hands = 10, Finger0 = 11, Finger1 = 12, Trinket0 = 13, Trinket1 = 14, Back = 15, MainHand = 16, SecondaryHand = 17,
  Tabard = 19 }
local MODEL_BG = { "TopLeft", "TopRight", "BotLeft", "BotRight" }
local CONTROLS = { "ZoomInButton", "ZoomOutButton", "PanButton", "RotateLeftButton", "RotateRightButton",
  "RotateResetButton" }
local INNER = { "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Left", "Right", "Top", "Bottom", "Bottom2" }
local STAT_PARTS = { "BgTop", "BgBottom", "BgMiddle", "BgMinimized", "CollapsedIcon", "ExpandedIcon" }

local function tab(G, i)
  local name = "CharacterFrameTab" .. i
  local t = G.CreateFrame("Button", name, G.CharacterFrame)
  for _, p in ipairs(TAB_PARTS) do t:CreateTexture(name .. p, "BACKGROUND") end
  t:SetHighlightTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-Highlight")
  local text = t:CreateFontString(name .. "Text")
  text:SetText(TAB_TEXT[i])
  t:SetFontString(text)
  t:SetPoint("LEFT", G["CharacterFrameTab" .. (i - 1)] or G.CharacterFrame, "RIGHT", -15, 0)
  return t
end

-- UIPanelTemplates.lua (build 18414): Select/Deselect swap the two art sets; TabResize sets width only.
local function panelTemplates(G)
  local function swap(t, selected)
    local name = t:GetName()
    for _, p in ipairs({ "Left", "Middle", "Right" }) do
      G[name .. p]:SetShown(not selected)
      G[name .. p .. "Disabled"]:SetShown(selected)
    end
    G[name .. "Text"]:SetPoint("CENTER", t, "CENTER", 0, selected and -3 or 2)
  end
  G.PanelTemplates_SelectTab = function(t) swap(t, true) end
  G.PanelTemplates_DeselectTab = function(t) swap(t, false) end
  G.PanelTemplates_TabResize = function(t, padding) t:SetWidth(200 + (padding or 0)) end
end

local function characterFrame(a)
  local G, world = a.G, a.world
  local cf = world:MakeFrame("CharacterFrame")
  for _, s in ipairs(TEMPLATE) do cf:CreateTexture("CharacterFrame" .. s, "BORDER") end
  G.CharacterFramePortrait:SetSize(60, 60)
  G.CharacterFramePortrait:SetPoint("TOPLEFT", cf, "TOPLEFT", -6, 7)
  local close = G.CreateFrame("Button", "CharacterFrameCloseButton", cf)
  close:SetSize(32, 32)
  close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
  close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
  cf.CloseButton = close
  local inset = G.CreateFrame("Frame", "CharacterFrameInset", cf)
  cf.Inset = inset
  local right = G.CreateFrame("Frame", "CharacterFrameInsetRight", cf)
  for i = 1, 4 do tab(G, i) end
  G.CharacterFrameTab4:Hide()

  local pd = G.CreateFrame("Frame", "PaperDollFrame", cf)
  local model = G.CreateFrame("PlayerModel", "CharacterModelFrame", pd)
  for _, s in ipairs(MODEL_BG) do model:CreateTexture("CharacterModelFrameBackground" .. s, "BACKGROUND") end
  model:CreateTexture("CharacterModelFrameBackgroundOverlay", "BORDER")
  local controls = G.CreateFrame("Frame", "CharacterModelFrameControlFrame", model)
  controls:Hide()
  for _, s in ipairs(CONTROLS) do G.CreateFrame("Button", "CharacterModelFrameControlFrame" .. s, controls) end
  for _, s in ipairs(INNER) do model:CreateTexture("PaperDollInnerBorder" .. s, "OVERLAY") end
  for slot, id in pairs(SLOTS) do
    local b = G.CreateFrame("Button", "Character" .. slot .. "Slot", pd)
    b:SetID(id)
    b:SetSize(37, 37)
  end

  local pane = G.CreateFrame("ScrollFrame", "CharacterStatsPane", right)
  local child = G.CreateFrame("Frame", "CharacterStatsPaneScrollChild", pane)
  pane.ScrollBar = G.CreateFrame("Slider", "CharacterStatsPaneScrollBar", pane)
  for _, s in ipairs({ "Up", "Down" }) do
    G.CreateFrame("Button", "CharacterStatsPaneScrollBarScroll" .. s .. "Button", pane.ScrollBar)
  end
  for _, s in ipairs({ "Top", "Bottom" }) do pane:CreateTexture("CharacterStatsPane" .. s, "ARTWORK") end
  for i = 1, 7 do
    local name = "CharacterStatsPaneCategory" .. i
    local cat = G.CreateFrame("Frame", name, child)
    for _, p in ipairs(STAT_PARTS) do cat:CreateTexture(name .. p, "BACKGROUND") end
    cat:CreateFontString(name .. "NameText"):SetPoint("TOPLEFT", cat, "TOPLEFT", 15, -3)
    local toolbar = G.CreateFrame("Button", name .. "Toolbar", cat)
    for _, s in ipairs({ "Up", "Down" }) do
      local arrow = name .. "ToolbarSort" .. s .. "Arrow"
      G.CreateFrame("Button", arrow, toolbar):CreateTexture(arrow .. "Arrow", "BACKGROUND")
    end
    G.CreateFrame("Frame", name .. "Stat1", cat):SetSize(104, 13)
  end

  for _, spec in ipairs({ { "PaperDollTitlesPane", 22 }, { "PaperDollEquipmentManagerPane", 44 } }) do
    local name, height = spec[1], spec[2]
    local list = G.CreateFrame("ScrollFrame", name, pd)
    list:SetSize(172, 354)
    list.scrollBar = G.CreateFrame("Slider", name .. "ScrollBar", list)
    list.scrollBar:SetMinMaxValues(0, 0)
    list.scrollBar:SetValue(0)
    for _, s in ipairs({ "Up", "Down" }) do
      G.CreateFrame("Button", name .. "ScrollBarScroll" .. s .. "Button", list.scrollBar)
    end
    list.buttons = {}
    for i = 1, 3 do
      local row = G.CreateFrame("Button", name .. "Button" .. i, list)
      row:SetSize(169, height)
      for _, p in ipairs({ "BgTop", "BgMiddle", "BgBottom", "Stripe", "Check", "HighlightBar" }) do
        row[p] = row:CreateTexture(nil, "BACKGROUND")
      end
      row.text = row:CreateFontString(nil)
      row:SetHighlightTexture("Interface\\FriendsFrame\\UI-FriendsFrame-HighlightBar-Blue")
      list.buttons[i] = row
    end
  end
  local sets = G.PaperDollEquipmentManagerPane
  for _, s in ipairs({ "EquipSet", "SaveSet" }) do
    sets[s] = G.CreateFrame("Button", "PaperDollEquipmentManagerPane" .. s, sets)
    sets[s]:SetSize(87, 22)
  end
  sets.EquipSet.ButtonBackground = sets.EquipSet:CreateTexture(nil, "BACKGROUND")

  local rep = G.CreateFrame("Frame", "ReputationFrame", cf)
  rep:Hide()
  for _, s in ipairs({ "FactionLabel", "StandingLabel" }) do rep:CreateFontString("ReputationFrame" .. s) end
  for i = 1, 15 do
    local name = "ReputationBar" .. i
    local row = G.CreateFrame("Button", name, rep)
    row:SetSize(295, 20)
    row:SetID(i)
    row:CreateFontString(name .. "FactionName")
    local button = G.CreateFrame("Button", name .. "ExpandOrCollapseButton", row)
    button:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-UP")
    G.CreateFrame("StatusBar", name .. "ReputationBar", row)
    row:SetScript("OnClick", function() world.repDetailClicks = (world.repDetailClicks or 0) + 1 end)
    row:Hide()
  end
  G.CreateFrame("ScrollFrame", "ReputationListScrollFrame", rep)
  local detail = G.CreateFrame("Frame", "ReputationDetailFrame", rep)
  detail:CreateTexture("ReputationDetailCorner", "ARTWORK")
  G.CreateFrame("Button", "ReputationDetailCloseButton", detail)
  G.NUM_FACTIONS_DISPLAYED = 15
end

-- GetFactionInfo shape (build 18414): name, description, standingID, barMin, barMax, barValue, atWarWith,
-- canToggleAtWar, isHeader, isCollapsed, hasRep, isWatched, isChild.
local FACTIONS = {
  { "Mists of Pandaria", true, false, false, false },
  { "Golden Lotus", false, false, true, false },
  { "Shado-Pan Assault", true, true, false, true },
}

-- PaperDollFrame.lua (build 18414), stats pane: same heights, anchors and call order, five rows a category.
local function statFunctions(G)
  local function categories(fn)
    for i = 1, 7 do fn(G["CharacterStatsPaneCategory" .. i], i) end
  end
  G.PAPERDOLL_STATCATEGORIES = { ATTRIBUTES = { stats = { "STRENGTH", "AGILITY", "STAMINA", "INTELLECT", "SPIRIT" } } }
  G.RAID_CLASS_COLORS = G.RAID_CLASS_COLORS or { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
  G.STAT_AVERAGE_ITEM_LEVEL = "Item Level"
  G.UnitStat = function(_, i) local v = ({ 98, 408, 11231, 7300, 2670 })[i] return v, v, 0, 0 end
  G.GetAverageItemLevel = function() return 450.9, 444.4 end
  G.PaperDollStatTooltip = function() end
  G.PaperDollFrame_SetItemLevel = function(frame)
    G[frame:GetName() .. "Label"]:SetText("Item Level:")
    G[frame:GetName() .. "StatText"]:SetText("444 / 450")
    frame.tooltip = "Item Level 450"
  end
  G.PaperDollFrame_UpdateStatScrollChildHeight = function()
    local total = 0
    categories(function(c) if c:IsShown() then total = total + c:GetHeight() + 4 end end)
    G.CharacterStatsPaneScrollChild:SetHeight(total + 10)
  end
  G.PaperDollFrame_UpdateStatCategory = function(c)
    if not c.Category then c:Hide() return end
    if c.collapsed then return end
    for i = 1, 5 do
      local name = c:GetName() .. "Stat" .. i
      local row = G[name] or G.CreateFrame("Frame", name, c)
      row:Show()
      if i % 2 == 0 and not row.Bg then row.Bg = row:CreateTexture(name .. "Bg", "BACKGROUND") end
    end
    c:SetHeight(22 + 5 * 13)
  end
  G.PaperDollFrame_UpdateStats = function()
    categories(function(c) G.PaperDollFrame_UpdateStatCategory(c) end)
    G.PaperDollFrame_UpdateStatScrollChildHeight()
  end
  G.PaperDollFrame_CollapseStatCategory = function(c)
    c.collapsed = true
    c:SetHeight(18)
    G.PaperDollFrame_UpdateStatScrollChildHeight()
  end
  G.PaperDoll_UpdateCategoryPositions = function()
    local prev
    categories(function(c)
      if not c.Category then return end
      c:ClearAllPoints()
      if prev then c:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -4)
      else c:SetPoint("TOPLEFT", G.CharacterStatsPaneScrollChild, "TOPLEFT", 1, -4) end
      prev = c
    end)
  end
end

-- PaperDollFrame.lua: both updates refill the list and recolour the stripes.
local function listFunctions(G)
  for _, name in ipairs({ "PaperDollTitlesPane", "PaperDollEquipmentManagerPane" }) do
    G[name .. "_Update"] = function()
      local list = G[name]
      list.range = 200
      list.scrollBar:SetMinMaxValues(0, 200)
      for _, row in ipairs(list.buttons) do
        row.Stripe:SetTexture(0.9, 0.9, 1)
        row.Stripe:SetAlpha(0.1)
      end
    end
  end
end

local function openStats(G)
  for i, key in ipairs({ "GENERAL", "ATTRIBUTES" }) do
    G["CharacterStatsPaneCategory" .. i].Category = key
    G["CharacterStatsPaneCategory" .. i]:Show()
  end
  G.PaperDoll_UpdateCategoryPositions()
  G.PaperDollFrame_UpdateStats()
end

local function blizzardFunctions(a)
  local G, world = a.G, a.world
  panelTemplates(G)
  statFunctions(G)
  listFunctions(G)
  world.portraitUpdates = 0
  G.CharacterFrame_UpdatePortrait = function()
    world.portraitUpdates = world.portraitUpdates + 1
    G.SetPortraitToTexture(G.CharacterFramePortrait, "Interface\\Icons\\Ability_Warrior_DefensiveStance")
  end
  G.PaperDollItemSlotButton_Update = function() end
  G.PaperDollBgDesaturate = function(on)
    for _, s in ipairs(MODEL_BG) do G["CharacterModelFrameBackground" .. s]:SetDesaturated(on) end
  end
  G.SetPaperDollBackground = function()
    G.CharacterModelFrameBackgroundOverlay:SetAlpha(0.7)
  end
  G.GetInventoryItemQuality = function(_, id) return world.quality and world.quality[id] end
  G.GetInventoryItemLink = function(_, id) return nil end
  G.GetItemQualityColor = function(q) return q / 10, 0.5, 1 end
  G.CLASS_ICON_TCOORDS = { WARRIOR = { 0, 0.25, 0, 0.25 } }
  G.SetPortraitTexture = function(texture, unit) texture.portraitUnit = unit end
  G.FauxScrollFrame_GetOffset = function() return 0 end
  G.GetNumFactions = function() return #FACTIONS end
  G.GetFactionInfo = function(index)
    local f = FACTIONS[index]
    if not f then return nil end
    return f[1], "", 5, 0, 1, 1, false, true, f[2], f[3], f[4], false, f[5]
  end
  G.ExpandFactionHeader = function(index) world.expanded = index end
  G.CollapseFactionHeader = function(index) world.collapsed = index end
  G.ReputationFrame_Update = function()
    for i = 1, 15 do G["ReputationBar" .. i]:SetShown(FACTIONS[i] ~= nil) end
  end
end

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  characterFrame(a)
  blizzardFunctions(a)
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.before then opts.before(a) end
  a.world:Fire("PLAYER_LOGIN")
  a.loaded = loaded
  return a
end

local function set(a, key, value) a.ns.UF:Set("character", "options." .. key, value, "look") end
local function has(tex, file) return tex ~= nil and tostring(tex:GetTexture()):find(file, 1, true) ~= nil end

function T.retail_chrome_on_character_frame(load)
  local a = boot(load)
  local pieces = a.ns.Chrome.Pieces(a.G.CharacterFrame)
  assert(pieces and has(pieces.TopLeftCorner, "Windows\\uiframemetal2x"), "no retail nine-slice")
  assert(a.G.CharacterFrameTopBorder:GetAlpha() == 0, "stock border still drawn")
  assert(has(a.G.CharacterFrameCloseButton:GetNormalTexture(), "Windows\\redbutton2x"), "close button not red")
  assert(a.G.CharacterFramePortrait:GetWidth() == 56, "portrait not fitted into the ring")
end

function T.tabs_get_retail_art_and_chain_over_hidden_ones(load)
  local a = boot(load)
  local G = a.G
  for i = 1, 4 do
    assert(has(G["CharacterFrameTab" .. i .. "Left"], "Windows\\uiframetabs"), "tab " .. i .. " left cap stock")
    assert(has(G["CharacterFrameTab" .. i .. "MiddleDisabled"], "Windows\\uiframetabs"), "tab " .. i .. " active art")
  end
  local p, rel, relPoint, x = G.CharacterFrameTab1:GetPoint(1)
  assert(p == "TOPLEFT" and rel == G.CharacterFrame and relPoint == "BOTTOMLEFT" and x == 11, "first tab not placed")
  G.CharacterFrameTab2:Hide()
  rel = select(2, G.CharacterFrameTab3:GetPoint(1))
  assert(G.CharacterFrameTab3:GetNumPoints() == 1 and rel == G.CharacterFrameTab1, "hidden pet tab left a gap")
  assert(G.CharacterFrameTab1:GetHighlightTexture():GetAlpha() == 0, "stock tab glow kept")
end

function T.blizzard_tab_resize_and_select_keep_retail_geometry(load)
  local a = boot(load)
  local G = a.G
  local t = G.CharacterFrameTab3
  G.PanelTemplates_TabResize(t, 0)
  assert(t:GetWidth() < 200 and t:GetWidth() >= 62, "Blizzard's width kept: " .. t:GetWidth())
  G.PanelTemplates_SelectTab(t)
  local _, _, _, x, y = G.CharacterFrameTab3Text:GetPoint(1)
  assert(G.CharacterFrameTab3Text:GetNumPoints() == 1 and x == -2 and y == -7, "active label not dropped")
  G.PanelTemplates_DeselectTab(t)
  x, y = select(4, G.CharacterFrameTab3Text:GetPoint(1))
  assert(x == -2 and y == 0, "inactive label not centred")
end

function T.slot_quality_border_follows_item_and_settings(load)
  local a = boot(load)
  a.ns.UF:Set("itemQuality", "options.character", false, "look")
  local G, world = a.G, a.world
  local head, ring = G.CharacterHeadSlot, G.CharacterFinger0Slot
  world.quality = { [1] = 4, [11] = 1 }
  G.PaperDollItemSlotButton_Update(head)
  G.PaperDollItemSlotButton_Update(ring)
  local border = a.ns.CharacterUI.QualityBorder(head)
  assert(border and border:IsShown(), "epic helm has no border")
  local r = border:GetVertexColor()
  assert(math.abs(r - 0.4) < 1e-6, "border not in the item's quality colour")
  local ringBorder = a.ns.CharacterUI.QualityBorder(ring)
  assert(not (ringBorder and ringBorder:IsShown()), "common ring bordered under the green minimum")
  set(a, "minQuality", 1)
  assert(a.ns.CharacterUI.QualityBorder(ring):IsShown(), "minimum quality setting ignored")
  set(a, "quality", false)
  assert(not border:IsShown(), "borders kept with the setting off")
  world.quality = {}
  set(a, "quality", true)
  assert(not border:IsShown(), "border kept on an emptied slot")
end

function T.slot_quality_leaves_slots_to_item_quality_module(load)
  local a = boot(load)
  assert(a.ns.ItemQuality:Active() and a.ns.UF:Get("itemQuality", "options.character"), "item quality module not painting slots")
  a.world.quality = { [1] = 4 }
  a.G.PaperDollItemSlotButton_Update(a.G.CharacterHeadSlot)
  local border = a.ns.CharacterUI.QualityBorder(a.G.CharacterHeadSlot)
  assert(not (border and border:IsShown()), "second border drawn over the bags port's one")
end

function T.portrait_styles(load)
  local a = boot(load)
  local G, p = a.G, a.G.CharacterFramePortrait
  assert(p.portrait and p.portrait:find("DefensiveStance"), "spec style replaced the stock spec icon")
  set(a, "portrait", "class")
  assert(p:GetTexture() == "Interface\\TargetingFrame\\UI-Classes-Circles", "class style: no class circle")
  assert(p.texcoord[2] == 0.25, "class circle not cut to the class")
  set(a, "portrait", "character")
  assert(p.portraitUnit == "player" and p.texcoord[2] == 1, "character style: no face")
  G.CharacterFrame_UpdatePortrait()
  assert(p.portraitUnit == "player" and p.texcoord[2] == 1, "spec change put the spec icon back")
end

function T.dark_background_tints_the_body_only(load)
  local a = boot(load)
  local G = a.G
  set(a, "dark", true)
  assert(G.CharacterFrameBg:GetVertexColor() < 1, "body not darkened")
  assert(G.CharacterFrameTopTileStreaks:GetAlpha() < 1, "streaks not faded")
  set(a, "dark", false)
  assert(G.CharacterFrameBg:GetVertexColor() == 1 and G.CharacterFrameTopTileStreaks:GetAlpha() == 1, "tint not undone")
end

function T.model_backdrop_colour_and_controls(load)
  local a = boot(load)
  local G = a.G
  set(a, "greyModel", false)
  G.SetPaperDollBackground()
  G.PaperDollBgDesaturate(1)
  assert(not G.CharacterModelFrameBackgroundTopLeft.desaturated, "backdrop still grey with the setting off")
  assert(G.CharacterModelFrameBackgroundOverlay:GetAlpha() == 0, "backdrop still shaded with the setting off")
  set(a, "greyModel", true)
  assert(G.CharacterModelFrameBackgroundTopLeft.desaturated, "grey not restored")
  assert(G.CharacterModelFrameBackgroundOverlay:GetAlpha() == 0.7, "stock shade not restored")

  local controls = G.CharacterModelFrameControlFrame
  set(a, "modelControls", "hide")
  controls:Show()
  assert(not controls:IsShown(), "model controls shown with hide on")
  set(a, "modelControls", "reset")
  controls:Show()
  assert(controls:IsShown() and G.CharacterModelFrameControlFrameRotateResetButton:IsShown(), "reset button gone")
  assert(not G.CharacterModelFrameControlFrameZoomInButton:IsShown(), "zoom kept with reset only")
  set(a, "modelControls", "show")
  assert(G.CharacterModelFrameControlFrameZoomInButton:IsShown(), "zoom not back")
end

function T.paperdoll_ground_trim_and_stat_headers(load)
  local a = boot(load)
  local G, CUI = a.G, a.ns.CharacterUI
  assert(has(CUI.ground, "Character\\characterpanelbackground") and CUI.ground:IsShown(), "no retail paperdoll ground")
  G.PaperDollFrame:Hide()
  assert(not CUI.ground:IsShown(), "paperdoll ground kept on another tab")
  G.PaperDollFrame:Show()
  assert(CUI.ground:IsShown(), "paperdoll ground not back")
  assert(G.PaperDollInnerBorderTopLeft:GetAlpha() == 0, "stock model trim kept")
  for i = 1, 7 do
    local name = "CharacterStatsPaneCategory" .. i
    assert(G[name .. "BgTop"]:GetAlpha() == 0 and G[name .. "ExpandedIcon"]:GetAlpha() == 0, name .. " stock art kept")
    assert(has(CUI.StatHeader(G[name]), "Character\\characterinfoclasses-a"), name .. " no retail title bar")
  end
  assert(has(CUI.classPlate, "Character\\characterinfoclasses-a") and CUI.classPlate:GetAlpha() == 1, "no class crest")
end

function T.stats_pane_has_full_headers_and_fitted_rows(load)
  local a = boot(load)
  local G, CUI = a.G, a.ns.CharacterUI
  openStats(G)
  local general, attributes = G.CharacterStatsPaneCategory1, G.CharacterStatsPaneCategory2
  assert(CUI.StatHeader(general):GetHeight() == 40, "title bar squashed")
  assert(general:GetHeight() == 40 + 5 * 15, "category height " .. general:GetHeight())
  assert(has(G.CharacterStatsPaneCategory1Stat2.Bg, "Character\\characterinfoclasses-a"), "stock row stripe kept")
  local glow = CUI.PrimaryGlow(G.CharacterStatsPaneCategory2Stat4)
  assert(glow and glow:IsShown(), "main stat not marked")
  assert(not CUI.PrimaryGlow(G.CharacterStatsPaneCategory2Stat3), "stamina marked as the main stat")
  assert(not CUI.PrimaryGlow(G.CharacterStatsPaneCategory1Stat4), "row marked outside the attributes")
  G.PaperDollFrame_CollapseStatCategory(attributes)
  assert(attributes:GetHeight() == 40, "collapsed category does not keep its whole title bar")
  assert(G.CharacterStatsPaneScrollChild:GetHeight() == (115 + 4) + (40 + 4) + 10 + 68, "scroll height wrong")
end

function T.item_level_headline_leads_and_can_be_switched_off(load)
  local a = boot(load)
  local G, CUI = a.G, a.ns.CharacterUI
  openStats(G)
  local first, second = G.CharacterStatsPaneCategory1, G.CharacterStatsPaneCategory2
  assert(CUI.headline:IsShown() and CUI.headline.Value:GetText() == "444 / 450", "headline text")
  assert(select(5, first:GetPoint(1)) == -72, "first category not under the headline")
  assert(select(2, second:GetPoint(1)) == first, "second category left Blizzard's chain")
  set(a, "itemLevel", false)
  assert(not CUI.headline:IsShown() and select(5, first:GetPoint(1)) == -4, "gap kept without the headline")
end

function T.stats_scroll_bar_is_the_thin_one(load)
  local a = boot(load)
  local G = a.G
  assert(G.CharacterStatsPaneScrollBar:GetAlpha() == 0 and G.CharacterStatsPaneTop:GetAlpha() == 0, "stock bar drawn")
  assert(G.CharacterStatsPane.ScrollBar == G.CharacterStatsPaneScrollBar, "Blizzard lost its own scroll bar")
  local bar = a.ns.CharacterUI.statBar
  assert(bar and not bar.up:IsShown() and not bar.down:IsShown(), "steppers drawn over the title bars")
end

function T.scroll_bar_thumb_is_never_its_native_height(load)
  local a = boot(load)
  local scroll = a.G.CreateFrame("ScrollFrame", nil, a.G.UIParent)
  scroll:SetHeight(300)
  local range = 0
  scroll.GetVerticalScrollRange = function() return range end
  local bar = a.ns.Kit.CreateScrollBar(scroll, { scrollFrame = scroll })
  assert(bar.thumb:GetHeight() == 24, "thumb unsized before its layout")
  -- As on the first open in game: the range arrives while the bar has no height yet.
  range = 300
  scroll.scripts.OnScrollRangeChanged(scroll)
  assert(bar:IsShown() and bar.thumb:GetHeight() == 24, "thumb sized from a bar without a height")
  bar:SetHeight(200)
  bar.scripts.OnUpdate(bar, 0.01)
  assert(bar.thumb:GetHeight() == 100, "thumb not sized on the next frame: " .. bar.thumb:GetHeight())
  assert(bar.scripts.OnUpdate == nil, "layout check left running")
end

function T.titles_and_sets_share_the_stats_look(load)
  local a = boot(load)
  local G, CUI = a.G, a.ns.CharacterUI
  for name, bar in pairs({ PaperDollTitlesPane = CUI.titlesBar, PaperDollEquipmentManagerPane = CUI.setsBar }) do
    local list = G[name]
    G[name .. "_Update"]()
    local row = list.buttons[2]
    assert(row.BgMiddle:GetAlpha() == 0 and has(row.Stripe, "Character\\characterinfoclasses-a"), name .. " stock row art")
    assert(has(row.Check, "Dialogs\\commonicons"), name .. " stock check mark")
    assert(list.scrollBar:GetAlpha() == 0 and bar:IsShown(), name .. " stock scroll bar")
    bar:SetValue(50)
    assert(list.scrollBar:GetValue() == 50, name .. ": dragging the thin bar does not scroll")
    row.Stripe:SetTexture(0.9, 0.9, 1)
    list.scrollBar:SetValue(80)
    assert(bar:GetValue() == 80, name .. ": wheel does not move the thin bar")
    assert(has(row.Stripe, "Character\\characterinfoclasses-a"), name .. " stripe stock after scrolling")
  end
  assert(a.ns.DialogsUI.IsRed(G.PaperDollEquipmentManagerPane.EquipSet), "equip button not red")
end

function T.reputation_headers_get_retail_bars(load)
  local a = boot(load)
  local G, world, CUI = a.G, a.world, a.ns.CharacterUI
  G.ReputationFrame_Update()
  local header, entry, child = G.ReputationBar1, G.ReputationBar2, G.ReputationBar3
  assert(CUI.ListBar(header) and CUI.ListBar(header).left:IsShown(), "top header has no retail bar")
  assert(has(CUI.ListBar(header).right, "Character\\listexpand"), "header bar art")
  assert(G.ReputationBar1ExpandOrCollapseButton:GetAlpha() == 0, "stock minus kept on a top header")
  assert(not (CUI.ListBar(entry) and CUI.ListBar(entry).left:IsShown()), "faction row got a header bar")
  assert(not (CUI.ListBar(child) and CUI.ListBar(child).left:IsShown()), "child header got a top bar")
  assert(G.ReputationBar3ExpandOrCollapseButton:GetAlpha() == 1, "child header lost its +/-")
  header:Click()
  assert(world.collapsed == 1, "clicking a top header did not collapse it")
  assert(world.repDetailClicks == 1, "Blizzard's own row click did not run")
end

function T.currency_headers_styled_when_tokenui_loads(load)
  local a = boot(load)
  local G, CUI = a.G, a.ns.CharacterUI
  local container = G.CreateFrame("ScrollFrame", "TokenFrameContainer", G.CharacterFrame)
  local bar = G.CreateFrame("Slider", "TokenFrameContainerScrollBar", container)
  for i = 1, 2 do
    local name = "TokenFrameContainerButton" .. i
    local b = G.CreateFrame("Button", name, container)
    for _, s in ipairs({ "CategoryLeft", "CategoryRight", "CategoryMiddle", "ExpandIcon" }) do b:CreateTexture(name .. s) end
    b:CreateFontString(name .. "Name")
  end
  G.CreateFrame("Frame", "TokenFramePopup", G.CharacterFrame):CreateTexture("TokenFramePopupCorner")
  G.CreateFrame("Button", "TokenFramePopupCloseButton", G.TokenFramePopup)
  G.HybridScrollFrame_GetOffset = function() return 0 end
  G.GetCurrencyListInfo = function(i)
    if i == 1 then return "Dungeon and Raid", true, true end
    if i == 2 then return "Valor Points", false, false, false, false, 100, "icon" end
  end
  G.TokenFrame_Update = function() end
  a.loaded.Blizzard_TokenUI = true
  a.world:Fire("ADDON_LOADED", "Blizzard_TokenUI")
  G.TokenFrame_Update()
  assert(CUI.ListBar(G.TokenFrameContainerButton1) and CUI.ListBar(G.TokenFrameContainerButton1).left:IsShown(),
    "currency header has no retail bar")
  assert(G.TokenFrameContainerButton1CategoryLeft:GetAlpha() == 0, "stock header art kept")
  assert(not (CUI.ListBar(G.TokenFrameContainerButton2) and CUI.ListBar(G.TokenFrameContainerButton2).left:IsShown()),
    "currency row got a header bar")
  assert(a.ns.Chrome.IsApplied(G.TokenFramePopup), "currency popup kept its stock border")
  assert(bar:GetScript("OnValueChanged") ~= nil, "scrolling does not repaint the headers")
end

function T.module_off_or_elvui_leaves_frame_untouched(load)
  for _, opts in ipairs({ { before = function(a) a.ns.CharacterUI.db.enabled = false end },
    { loaded = { ElvUI = true } } }) do
    local a = boot(load, opts)
    assert(not a.ns.Chrome.IsApplied(a.G.CharacterFrame), "chrome applied while off")
    assert(a.G.CharacterFrameTab1Left:GetTexture() == nil, "tabs restyled while off")
  end
end

return T
