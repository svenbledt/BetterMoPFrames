local T = {}

local CLOSE_UP = "Interface\\Buttons\\UI-Panel-MinimizeButton-Up"
-- ButtonFrameTemplate regions (SharedUIPanelTemplates.xml, build 18414).
local TEMPLATE = { "Bg", "TitleBg", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
  "TopTileStreaks", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder",
  "BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder" }

-- TradeSkillFrame (Blizzard_TradeSkillUI.xml, build 18414) on ButtonFrameTemplate.
local function tradeSkill(a)
  local G, w = a.G, a.world
  local f = w:MakeFrame("TradeSkillFrame")
  for _, s in ipairs(TEMPLATE) do f:CreateTexture("TradeSkillFrame" .. s, "OVERLAY") end
  f.portrait = G.TradeSkillFramePortrait
  f.portrait:SetSize(60, 60)
  f.portrait:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 7)
  local close = G.CreateFrame("Button", "TradeSkillFrameCloseButton", f)
  close:SetSize(32, 32)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 4, 5)
  close:SetNormalTexture(CLOSE_UP)
  f.CloseButton = close
  G.TradeSkillFrame_Update = function() end
  G.TradeSkillFrame_SetSelection = function() end
  f:Hide()
  return f
end

-- The list, details and rank bar parts of Blizzard_TradeSkillUI.xml (build 18414) the layout restyles.
local RECIPES = {
  { "Flasks", "header", 0, 1 },
  { "Flask of Spring Blossoms", "optimal", 2, nil, 1 },
  { "Flask of Warm Sun", "trivial", 0 },
  { "Elixirs", "header", 0, nil },
}

local function rows(a)
  local G, w, f = a.G, a.world, a.G.TradeSkillFrame
  G.TRADE_SKILLS_DISPLAYED, G.MAX_TRADE_SKILL_REAGENTS = 8, 8
  w.recipes, w.selected, w.links, w.quality = RECIPES, 0, {}, {}
  f:CreateTexture("TradeSkillHorizontalBarLeft", "ARTWORK")
  w:MakeFrame("TradeSkillFrameInset")
  for _, n in ipairs({ "TradeSkillExpandTabLeft", "TradeSkillExpandTabMiddle", "TradeSkillExpandTabRight" }) do
    f:CreateTexture(n, "BACKGROUND")
  end
  for i = 1, 8 do
    local b = G.CreateFrame("Button", "TradeSkillSkill" .. i, f)
    b:SetSize(293, 16)
    b:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-UP")
    b:SetHighlightTexture(b:CreateTexture("TradeSkillSkill" .. i .. "Highlight"))
    b:SetFontString(b:CreateFontString("TradeSkillSkill" .. i .. "Text"))
    b:SetScript("OnClick", function(self, button)
      if button == "LeftButton" then G.TradeSkillFrame_SetSelection(self:GetID()) end
    end)
  end
  G.CreateFrame("Frame", "TradeSkillHighlightFrame", f)
  G.TradeSkillHighlightFrame:CreateTexture("TradeSkillHighlight", "ARTWORK")
  local list = G.CreateFrame("ScrollFrame", "TradeSkillListScrollFrame", f)
  list:CreateTexture(nil, "BACKGROUND")
  list:CreateTexture(nil, "BACKGROUND")
  local detail = G.CreateFrame("ScrollFrame", "TradeSkillDetailScrollFrame", f)
  detail:SetSize(297, 174)
  detail:CreateTexture("TradeSkillDetailScrollFrameTop", "BACKGROUND")
  detail:CreateTexture("TradeSkillDetailScrollFrameBottom", "BACKGROUND")
  local child = G.CreateFrame("Frame", "TradeSkillDetailScrollChildFrame", detail)
  child:CreateTexture("TradeSkillDetailHeaderLeft", "BACKGROUND")
  child:CreateTexture(nil, "BACKGROUND")
  child:CreateFontString("TradeSkillSkillName")
  child:CreateFontString("TradeSkillSkillCooldown")
  local icon = G.CreateFrame("Button", "TradeSkillSkillIcon", child)
  icon:SetSize(37, 37)
  icon:CreateFontString("TradeSkillSkillIconCount")
  for i = 1, 8 do
    local r = G.CreateFrame("Button", "TradeSkillReagent" .. i, child)
    r:SetSize(147, 41)
    r.icon = r:CreateTexture("TradeSkillReagent" .. i .. "IconTexture", "BACKGROUND")
    r.icon:SetSize(39, 39)
    r:CreateTexture("TradeSkillReagent" .. i .. "NameFrame", "BACKGROUND")
    r:CreateFontString("TradeSkillReagent" .. i .. "Name")
    r:Hide()
  end
  local rank = G.CreateFrame("StatusBar", "TradeSkillRankFrame", f)
  rank:SetSize(236, 14)
  rank:CreateTexture("TradeSkillRankFrameBorder", "ARTWORK")
  rank:CreateTexture("TradeSkillRankFrameBackground", "BACKGROUND")
  rank:CreateFontString("TradeSkillRankFrameSkillRank")
  rank:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")

  G.GetTradeSkillInfo = function(i)
    local r = w.recipes[i]
    if r then return r[1], r[2], r[3], r[4], nil, r[5] or 0 end
  end
  G.GetNumTradeSkills = function() return #w.recipes end
  G.GetTradeSkillSelectionIndex = function() return w.selected end
  G.GetTradeSkillItemLink = function(i) return w.links[i] end
  G.GetTradeSkillReagentItemLink = function(i, r) return w.links[i * 100 + r] end
  G.GetItemInfo = function(link) if link then return link, link, w.quality[link] or 1 end end
  G.IsModifiedClick = function() return w.modified end
  G.GetTradeSkillLine = function() return w.line or "Alchemy", w.rank or 500, 600, 0 end
  -- What TradeSkillFrame_Update / _SetSelection leave on these widgets (Blizzard_TradeSkillUI.lua, build 18414).
  G.TradeSkillFrame_Update = function()
    for i = 1, 8 do
      local b = G["TradeSkillSkill" .. i]
      b:SetID(i)
      local r = w.recipes[i]
      if r and (r[2] == "header") then
        b:SetNormalTexture(r[4] and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
      elseif r then
        b:SetNormalTexture("")
      end
      if r then b:Show() else b:Hide() end
    end
    G.TradeSkillRankFrame:SetMinMaxValues(0, 600)
    G.TradeSkillRankFrame:SetValue(w.rank or 500)
  end
  G.TradeSkillFrame_SetSelection = function(id)
    w.selected = id
    G.TradeSkillSkillName:SetText(w.recipes[id][1])
    G.TradeSkillSkillIcon:SetNormalTexture("Interface\\Icons\\Trade_Alchemy_PotionD4")
    for r = 1, 2 do G["TradeSkillReagent" .. r]:Show() end
  end
end


-- Spellbook profession data as GetProfessions / GetProfessionInfo return it (SpellBookFrame.lua, build 18414).
local PROFS = {
  [1] = { "Alchemy", "Interface\\Icons\\Trade_Alchemy", 500, 600, 1, 10, 171, { "Alchemy" } },
  [2] = { "Herbalism", "Interface\\Icons\\Trade_Herbalism", 500, 600, 2, 20, 182, { "Lifeblood", "Find Herbs" } },
  [3] = { "Mining", "Interface\\Icons\\Trade_Mining", 450, 600, 2, 30, 186, { "Find Minerals", "Smelting" } },
  [5] = { "Cooking", "Interface\\Icons\\INV_Misc_Food_15", 300, 600, 2, 50, 185, { "Cooking", "Cooking Fire" } },
}

local function spellbook(a, prof1, prof2)
  local G, w = a.G, a.world
  w.profs = { prof1 or 1, prof2 or 2 }
  G.GetProfessions = function() return w.profs[1], w.profs[2], nil, nil, 5, nil end
  G.GetProfessionInfo = function(i)
    local p = PROFS[i]
    return p[1], p[2], p[3], p[4], p[5], p[6], p[7], 0, -1, 0
  end
  G.GetSpellBookItemName = function(slot)
    for _, p in pairs(PROFS) do
      if slot > p[6] and slot <= p[6] + p[5] then return p[8][slot - p[6]] end
    end
  end
  G.IsPassiveSpell = function(slot) return G.GetSpellBookItemName(slot) == "Lifeblood" end
  G.GetSpellInfo = function(id) if id == 2656 then return "Smelting" end end
  G.BOOKTYPE_PROFESSION = "professions"
  G.GetTradeSkillLine = function() return w.line or "Alchemy", 500, 600 end
  G.IsTradeSkillLinked = function() return w.linked end
  G.TRADE_SKILLS = "Professions"
end

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  spellbook(a, opts.prof1, opts.prof2)
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.after then opts.after(a) end
  a.world:Fire("PLAYER_LOGIN")
  a.loaded = loaded
  return a
end

local function open(a)
  local f = a.G.TradeSkillFrame
  if not f then
    f = tradeSkill(a)
    rows(a)
  end
  if not a.loaded.Blizzard_TradeSkillUI then
    a.loaded.Blizzard_TradeSkillUI = true
    a.world:Fire("ADDON_LOADED", "Blizzard_TradeSkillUI")
  end
  f:Show()
  a.G.TradeSkillFrame_Update()
  return f
end

local function chromed(a)
  local pieces = a.ns.Chrome.Pieces(a.G.TradeSkillFrame)
  return pieces ~= nil and pieces.TopLeftCorner:IsShown()
end

function T.tradeskill_window_gets_retail_chrome(load)
  local a = boot(load)
  open(a)
  assert(chromed(a), "no retail frame on TradeSkillFrame")
  assert(a.G.TradeSkillFrameBtnCornerLeft:GetAlpha() == 0, "stock button bar border kept")
  assert(a.G.TradeSkillFrameCloseButton:GetNormalTexture():GetTexture():find("redbutton2x", 1, true), "close not red")
end

function T.side_tabs_for_crafting_professions_only(load)
  local a = boot(load, { prof2 = 3 })
  open(a)
  local tabs = a.ns.ProfessionsUI.tabs
  local labels = {}
  for _, t in ipairs(tabs.buttons) do
    if t:IsShown() then labels[#labels + 1] = t.label .. "=" .. tostring(t.spell) end
  end
  assert(table.concat(labels, ",") == "Alchemy=Alchemy,Mining=Smelting,Cooking=Cooking",
    "tabs " .. table.concat(labels, ","))
  assert(tabs.buttons[1].selected:IsShown(), "open profession's tab not marked")
  assert(not tabs.buttons[2].selected:IsShown(), "other profession marked")
  local p, rel, rp = tabs.buttons[1]:GetPoint(1)
  assert(rel == a.G.TradeSkillFrame and rp == "TOPRIGHT", "tabs not on the window's right edge")
end

function T.herbalism_gets_no_tab(load)
  local a = boot(load)
  open(a)
  for _, t in ipairs(a.ns.ProfessionsUI.tabs.buttons) do
    assert(not (t:IsShown() and t.label == "Herbalism"), "gathering profession got a tab")
  end
end

function T.hover_arms_secure_catcher_out_of_combat(load)
  local a = boot(load, { prof2 = 3 })
  open(a)
  local tab = a.ns.ProfessionsUI.tabs.buttons[2]
  tab.scripts.OnEnter(tab)
  local c = a.ns.ProfessionsUI.tabs.catcher
  assert(c and c:IsShown(), "no catcher over the tab")
  assert(c.template == "SecureActionButtonTemplate" and c.parent == a.G.UIParent, "catcher not a secure UIParent child")
  assert(c.attributes.type == "spell" and c.attributes.spell == "Smelting", "catcher casts the wrong spell")
  c.scripts.OnLeave(c)
  assert(not c:IsShown(), "catcher left on screen")
  local current = a.ns.ProfessionsUI.tabs.buttons[1]
  current.scripts.OnEnter(current)
  assert(not c:IsShown(), "catcher armed over the open profession")
end

function T.catcher_dropped_once_its_profession_opens(load)
  local a = boot(load, { prof2 = 3 })
  open(a)
  local tab = a.ns.ProfessionsUI.tabs.buttons[2]
  tab.scripts.OnEnter(tab)
  a.world.line = "Mining"
  a.G.TradeSkillFrame_Update()
  assert(not a.ns.ProfessionsUI.tabs.catcher:IsShown(), "a second click would cast the open profession again")
  assert(tab.selected:IsShown(), "switched profession not marked")
end

function T.no_catcher_in_combat(load)
  local a = boot(load, { prof2 = 3 })
  open(a)
  a.world.inCombat = true
  local tab = a.ns.ProfessionsUI.tabs.buttons[2]
  tab.scripts.OnEnter(tab)
  local c = a.ns.ProfessionsUI.tabs.catcher
  assert(not (c and c:IsShown()), "secure catcher shown in combat")
end

function T.linked_tradeskill_has_no_tabs(load)
  local a = boot(load)
  a.world.linked = true
  open(a)
  for _, t in ipairs(a.ns.ProfessionsUI.tabs.buttons) do assert(not t:IsShown(), "tabs on someone else's recipes") end
end

function T.options_off_restore_stock(load)
  local a = boot(load)
  open(a)
  a.ns.UF:Set("professions", "options.chrome", false, "look")
  assert(not chromed(a), "chrome kept with the option off")
  assert(a.G.TradeSkillFrameBtnCornerLeft:GetAlpha() == 1, "stock border not restored")
  a.ns.UF:Set("professions", "options.tabs", false, "look")
  for _, t in ipairs(a.ns.ProfessionsUI.tabs.buttons) do assert(not t:IsShown(), "tabs kept with the option off") end
end

function T.elvui_leaves_tradeskill_alone(load)
  local a = boot(load, { loaded = { ElvUI = true } })
  open(a)
  assert(not chromed(a), "styled with ElvUI loaded")
end

-- Layout: backdrop, recipe rows, details card, favourites -----------------------------------------------------

local function isCell(a, tex, name)
  local e = a.ns.ProfessionsArt.ATLAS[name]
  return tex.texture == e[1] and tex.texcoord ~= nil and math.abs(tex.texcoord[1] - e[4]) < 1e-6
    and math.abs(tex.texcoord[3] - e[6]) < 1e-6
end

local function row(a, i) return a.ns.ProfessionsUI.layout.Row(a.G["TradeSkillSkill" .. i]) end

function T.backdrop_replaces_the_stock_ground(load)
  local a = boot(load)
  open(a)
  local L = a.ns.ProfessionsUI.layout
  assert(L.backdrop and L.backdrop:IsShown() and isCell(a, L.backdrop, "bg-crafting"), "no crafting backdrop")
  assert(a.G.TradeSkillFrameBg:GetAlpha() == 0 and a.G.TradeSkillFrameInset:GetAlpha() == 0, "stock ground kept")
  assert(a.G.TradeSkillHorizontalBarLeft:GetAlpha() == 0, "stock divider kept")
  assert(a.G.TradeSkillDetailHeaderLeft:GetAlpha() == 0, "stock detail header kept")
end

function T.header_rows_get_retail_header_and_toggle(load)
  local a = boot(load)
  open(a)
  local r1, r4 = row(a, 1), row(a, 4)
  assert(r1.header[1]:IsShown() and r1.header[2].texture == a.ns.ProfessionsArt.ATLAS.header[1], "header row without header art")
  assert(isCell(a, r1.toggle, "header-minus") and r1.toggle:IsShown(), "expanded header not a minus")
  assert(isCell(a, r4.toggle, "header-plus"), "collapsed header not a plus")
  assert(a.G.TradeSkillSkill1:GetNormalTexture():GetAlpha() == 0, "stock +/- kept beside ours")
  assert(not r1.pip:IsShown(), "header got a skill-up pip")
end

function T.recipe_rows_keep_difficulty_and_get_pips(load)
  local a = boot(load)
  open(a)
  local r2, r3 = row(a, 2), row(a, 3)
  assert(not r2.header[1]:IsShown(), "recipe row got header art")
  assert(r2.pip:IsShown() and isCell(a, r2.pip, "skill-high"), "optimal recipe without the high pip")
  assert(not r3.pip:IsShown(), "trivial recipe got a pip")
  assert(r2.hover.layer == "HIGHLIGHT" and isCell(a, r2.hover, "recipe-hover"), "no retail hover")
end

function T.selected_recipe_gets_the_active_bar(load)
  local a = boot(load)
  open(a)
  a.G.TradeSkillSkill2.scripts.OnClick(a.G.TradeSkillSkill2, "LeftButton")
  assert(row(a, 2).selected:IsShown() and isCell(a, row(a, 2).selected, "recipe-active"), "selection not lit")
  assert(not row(a, 3).selected:IsShown(), "unselected row lit")
  assert(a.G.TradeSkillHighlight:GetAlpha() == 0, "stock selection bar kept")
end

function T.right_click_favourites_a_recipe_per_character(load)
  local a = boot(load)
  open(a)
  local b = a.G.TradeSkillSkill2
  b.scripts.OnClick(b, "RightButton")
  local saved = a.ns.db.recipeFavorites.TestRealm.Tester.Alchemy
  assert(saved["Flask of Spring Blossoms"] == true, "favourite not saved per character and profession")
  assert(row(a, 2).star:IsShown() and isCell(a, row(a, 2).star, "favorite"), "favourite row without its star")
  assert(not row(a, 3).star:IsShown(), "other row starred")
  assert(a.world.selected == 0, "right-click selected the recipe")
  b.scripts.OnClick(b, "RightButton")
  assert(saved["Flask of Spring Blossoms"] == nil and not row(a, 2).star:IsShown(), "favourite not removed")
  local h = a.G.TradeSkillSkill1
  h.scripts.OnClick(h, "RightButton")
  assert(next(saved) == nil, "a header became a favourite")
end

function T.linked_recipes_cannot_be_favourited(load)
  local a = boot(load)
  a.world.linked = true
  open(a)
  local b = a.G.TradeSkillSkill2
  b.scripts.OnClick(b, "RightButton")
  local db = a.ns.db.recipeFavorites
  assert(not (db and db.TestRealm and db.TestRealm.Tester), "someone else's recipe favourited")
end

function T.details_star_toggles_the_selected_recipe(load)
  local a = boot(load)
  open(a)
  a.G.TradeSkillFrame_SetSelection(2)
  local star = a.ns.ProfessionsUI.layout.star
  assert(star:IsShown() and isCell(a, star.normal, "favorite-off"), "no grey star after the recipe name")
  star.scripts.OnClick(star)
  assert(a.ns.db.recipeFavorites.TestRealm.Tester.Alchemy["Flask of Spring Blossoms"], "star did not save")
  assert(isCell(a, star.normal, "favorite") and row(a, 2).star:IsShown(), "star and row not gold")
end

function T.details_card_product_ring_and_reagent_frames(load)
  local a = boot(load)
  open(a)
  a.world.links[2], a.world.quality["item:flask"] = "item:flask", 3
  a.world.links[201], a.world.quality.herb = "herb", 2
  a.G.TradeSkillFrame_SetSelection(2)
  local L = a.ns.ProfessionsUI.layout
  assert(L.card[1]:IsShown() and isCell(a, L.card[1], "card-base"), "no parchment card")
  assert(a.G.TradeSkillSkillIcon:GetNormalTexture():GetAlpha() == 0, "square product icon kept")
  assert(L.round.portrait == "Interface\\Icons\\Trade_Alchemy_PotionD4", "product icon not round")
  assert(isCell(a, L.ring, "ring-blue"), "rare product without the blue ring")
  assert(a.G.TradeSkillReagent1NameFrame:GetAlpha() == 0, "stock reagent name frame kept")
  assert(isCell(a, L.slots[1], "slot-frame-green") and isCell(a, L.slots[2], "square-frame"), "reagent frames")
end

-- Rank bar --------------------------------------------------------------------------------------------------

function T.rank_bar_draws_the_profession_fill(load)
  local a = boot(load)
  open(a)
  local bar = a.ns.ProfessionsUI.rankbar
  assert(bar.frame:IsShown() and bar.frame:GetParent() == a.G.TradeSkillRankFrame, "no retail bar on the rank frame")
  assert(a.G.TradeSkillRankFrameBorder:GetAlpha() == 0 and a.G.TradeSkillRankFrameSkillRank:GetAlpha() == 0,
    "stock bar art kept")
  assert(isCell(a, bar.fill, "rankbar-fill-Alchemy") or bar.fill.texture == a.ns.ProfessionsArt.ATLAS["rankbar-fill-Alchemy"][1],
    "Alchemy bar not on the Alchemy fill")
  assert(math.abs(bar.fill:GetWidth() - bar.WIDTH * 500 / 600) < 0.01, "fill not at 500/600")
  assert(bar.text:GetText() == "Alchemy 500/600", "rank text " .. tostring(bar.text:GetText()))
end

function T.rank_bar_grows_to_a_new_rank(load)
  local a = boot(load)
  open(a)
  local bar = a.ns.ProfessionsUI.rankbar
  a.world.rank, a.world.time = 560, 10
  a.world:Fire("SKILL_LINES_CHANGED")
  local start = bar.fill:GetWidth()
  assert(start < bar.WIDTH * 560 / 600 - 1, "bar jumped instead of growing")
  a.world.time = 10.25
  bar.driver.scripts.OnUpdate(bar.driver, 0.25)
  local mid = bar.fill:GetWidth()
  assert(mid > start and mid < bar.WIDTH * 560 / 600, "bar not easing up")
  a.world.time = 11
  bar.driver.scripts.OnUpdate(bar.driver, 0.75)
  assert(math.abs(bar.fill:GetWidth() - bar.WIDTH * 560 / 600) < 0.01, "bar did not settle on the new rank")
  assert(bar.text:GetText() == "Alchemy 560/600", "rank text not updated")
end

function T.layout_and_rank_bar_options_restore_stock(load)
  local a = boot(load)
  open(a)
  a.ns.UF:Set("professions", "options.layout", false, "look")
  local L = a.ns.ProfessionsUI.layout
  assert(not L.backdrop:IsShown() and a.G.TradeSkillFrameBg:GetAlpha() == 1, "backdrop kept with the option off")
  assert(a.G.TradeSkillSkill1:GetNormalTexture():GetAlpha() == 1 and not row(a, 1).toggle:IsShown(), "rows kept")
  assert(a.G.TradeSkillHighlight:GetAlpha() == 1 and a.G.TradeSkillReagent1NameFrame:GetAlpha() == 1, "details kept")
  assert(not L.card[1]:IsShown() and not L.star:IsShown(), "card kept")
  a.G.TradeSkillFrame_Update()
  assert(not row(a, 1).header[1]:IsShown(), "rows restyled after the option went off")
  a.ns.UF:Set("professions", "options.rankbar", false, "look")
  assert(not a.ns.ProfessionsUI.rankbar.frame:IsShown(), "retail bar kept")
  assert(a.G.TradeSkillRankFrameBorder:GetAlpha() == 1 and a.G.TradeSkillRankFrameSkillRank:GetAlpha() == 1,
    "stock bar not back")
end

return T
