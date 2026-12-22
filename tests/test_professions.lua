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
  f:Hide()
  return f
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
  local f = a.G.TradeSkillFrame or tradeSkill(a)
  if not a.loaded.Blizzard_TradeSkillUI then
    a.loaded.Blizzard_TradeSkillUI = true
    a.world:Fire("ADDON_LOADED", "Blizzard_TradeSkillUI")
  end
  f:Show()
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

return T
