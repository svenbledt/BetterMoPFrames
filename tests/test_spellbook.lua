local T = {}

-- Fakes shaped as FrameXML build 18414 builds them: SpellBookFrame.xml (ButtonFrameTemplate, SpellButtonTemplate,
-- SpellBookSkillLineTabTemplate, SpellBookFrameTabButtonTemplate < CharacterFrameTabButtonTemplate).
local TEMPLATE = { "Bg", "TitleBg", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
  "TopTileStreaks", "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "BtnCornerLeft",
  "BtnCornerRight", "ButtonBottomBorder" }
local TAB_PARTS = { "LeftDisabled", "MiddleDisabled", "RightDisabled", "Left", "Middle", "Right" }
local STOCK_TAB = "Interface\\PaperDollInfoFrame\\UI-Character-InActiveTab"
local SKILL_TAB = "Interface\\SpellBook\\SpellBook-SkillLineTab"

-- Keys the stub itself stores on objects; anything else written outside Blizzard's own code is a taint risk.
local STUB_KEYS = {}
for _, k in ipairs({ "points", "width", "height", "alpha", "shown", "justify", "rect", "parent", "texture", "texcoord",
  "layer", "sublevel", "vertex", "font", "text", "textColor", "fontObject", "scripts", "events", "textures",
  "children", "scale", "id", "movable", "userPlaced", "mouse", "moving", "enabled", "level", "strata", "Normal",
  "Pushed", "Disabled", "Highlight", "Checked", "DisabledChecked", "checked", "normalFont", "highlightFont",
  "disabledFont", "fontString", "hitRect", "portrait", "template" }) do
  STUB_KEYS[k] = true
end

local function guard(a, obj)
  setmetatable(obj, { __newindex = function(t, k, v)
    if not (a.trusted or STUB_KEYS[k]) then
      error("addon wrote field '" .. tostring(k) .. "' onto " .. tostring(rawget(t, "name")), 2)
    end
    rawset(t, k, v)
  end })
end

-- Blizzard's own functions: they may write fields, and count each call so the addon's own calls show.
local function blizzard(a, name, fn)
  a.G[name] = function(...)
    a.calls[name] = (a.calls[name] or 0) + 1
    local was = a.trusted
    a.trusted = true
    local r = { fn(...) }
    a.trusted = was
    return unpack(r)
  end
end

local function region(a, parent, name, layer)
  local t = parent:CreateTexture(name, layer or "BACKGROUND")
  a.guarded[#a.guarded + 1] = t
  return t
end

local function fontString(a, parent, name)
  local fs = parent:CreateFontString(name)
  a.guarded[#a.guarded + 1] = fs
  return fs
end

local function spellButton(a, i, parent)
  local G, name = a.G, "SpellButton" .. i
  local b = G.CreateFrame("CheckButton", name, parent, "SpellButtonTemplate")
  b.protected = true
  b:SetID(i)
  b:SetSize(37, 37)
  b.EmptySlot = region(a, b, name .. "Background")
  b.TextBackground = region(a, b, name .. "TextBackground")
  b.TextBackground2 = region(a, b, name .. "TextBackground2")
  b.IconTextureBg = region(a, b, name .. "IconTextureBg", "BORDER")
  region(a, b, name .. "IconTexture", "ARTWORK")
  b.SpellName = fontString(a, b, name .. "SpellName")
  b.SpellSubName = fontString(a, b, name .. "SubSpellName")
  b.RequiredLevelString = fontString(a, b, name .. "RequiredLevelString")
  b.SeeTrainerString = fontString(a, b, name .. "SeeTrainerString")
  region(a, b, name .. "SlotFrame", "OVERLAY")
  b.UnlearnedFrame = region(a, b, name .. "UnlearnedSlotFrame", "OVERLAY")
  b.TrainFrame = region(a, b, name .. "TrainSlotFrame", "OVERLAY")
  region(a, b, name .. "AutoCastable", "OVERLAY")
  b.FlyoutArrow = region(a, b, name .. "FlyoutArrow", "OVERLAY")
  b.TrainTextBackground = region(a, b, name .. "TrainTextBackground")
  b.TrainBook = G.CreateFrame("Frame", nil, b)
  b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
  b:GetHighlightTexture().name = name .. "Highlight"
  G[name .. "Highlight"] = b:GetHighlightTexture()
  for _, r in ipairs({ b:GetHighlightTexture() }) do a.guarded[#a.guarded + 1] = r end
  a.guarded[#a.guarded + 1] = b
  return b
end

-- What SpellButton_UpdateButton shows for each kind of slot (SpellBookFrame.lua, build 18414).
local function updateButton(a, b)
  local G, name = a.G, b:GetName()
  local entry = a.book[b:GetID()]
  local icon, slotFrame = G[name .. "IconTexture"], G[name .. "SlotFrame"]
  b.offSpecID = a.offSpec and 62 or 0
  if not entry then
    icon:Hide() b.SpellName:Hide() b.SpellSubName:Hide() slotFrame:Hide() b.IconTextureBg:Hide()
    b.UnlearnedFrame:Hide() b.TrainFrame:Hide() b.TrainTextBackground:Hide() b.SeeTrainerString:Hide()
    b.RequiredLevelString:Hide()
    return
  end
  b.isPassive = entry.passive
  icon:SetTexture("Interface\\Icons\\" .. entry.name)
  icon:Show()
  b.SpellName:SetText(entry.name)
  b.SpellName:Show()
  b.SpellSubName:SetText(entry.passive and "Passive" or "")
  b.SpellSubName:Show()
  b.SpellSubName:SetTextColor(0, 0, 0)
  if entry.kind ~= "FUTURESPELL" then
    slotFrame:Show() b.UnlearnedFrame:Hide() b.TrainFrame:Hide() b.IconTextureBg:Hide()
    b.TrainTextBackground:Hide() b.SeeTrainerString:Hide() b.RequiredLevelString:Hide()
    b.SpellName:SetTextColor(1, 0.82, 0)
  else
    slotFrame:Hide() b.IconTextureBg:Show()
    if entry.trainer then
      b.SeeTrainerString:Show() b.RequiredLevelString:Hide() b.TrainFrame:Show() b.UnlearnedFrame:Hide()
      b.TrainTextBackground:Show()
      b.SpellName:SetTextColor(1, 1, 1)
    else
      b.SeeTrainerString:Hide() b.RequiredLevelString:Show() b.UnlearnedFrame:Show() b.TrainFrame:Hide()
      b.TrainTextBackground:Hide()
      b.SpellName:SetTextColor(0.25, 0.12, 0)
    end
  end
  if entry.passive then slotFrame:Hide() b.UnlearnedFrame:Hide() end
  if a.offSpec then b.SpellName:SetTextColor(0.75, 0.75, 0.75) end
end

local function fakeBook(a)
  local G, w = a.G, a.world
  local f = w:MakeFrame("SpellBookFrame", true)
  a.guarded[#a.guarded + 1] = f
  for _, s in ipairs(TEMPLATE) do region(a, f, "SpellBookFrame" .. s, "OVERLAY") end
  f.portrait = G.SpellBookFramePortrait
  f.portrait:SetSize(60, 60)
  f.portrait:SetPoint("TOPLEFT", f, "TOPLEFT", -6, 7)
  local close = G.CreateFrame("Button", "SpellBookFrameCloseButton", f)
  close:SetSize(32, 32)
  close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 4, 5)
  close:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
  f.CloseButton = close
  f.Inset = G.CreateFrame("Frame", "SpellBookFrameInset", f)
  a.guarded[#a.guarded + 1] = f.Inset
  region(a, f, "SpellBookPage1"):SetTexture("Interface\\Spellbook\\Spellbook-Page-1")
  region(a, f, "SpellBookPage2"):SetTexture("Interface\\Spellbook\\Spellbook-Page-2")
  fontString(a, f, "SpellBookFrameTitleText")
  local nav = G.CreateFrame("Frame", "SpellBookPageNavigationFrame", f)
  fontString(a, nav, "SpellBookPageText"):SetTextColor(0.25, 0.12, 0)
  for i = 1, 5 do
    local name = "SpellBookFrameTabButton" .. i
    local tab = G.CreateFrame("Button", name, f, "SpellBookFrameTabButtonTemplate")
    for _, part in ipairs(TAB_PARTS) do
      local t = region(a, tab, name .. part)
      t:SetTexture(part:find("Disabled") and "Interface\\PaperDollInfoFrame\\UI-Character-ActiveTab" or STOCK_TAB)
      t:SetSize(part:find("Middle") and 88 or 20, 32)
      t:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -1)
    end
    local text = fontString(a, tab, name .. "Text")
    text:SetText(({ "Spellbook", "Professions", "Pet", "Core Abilities", "What has changed" })[i])
    tab:SetHighlightTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-RealHighlight")
    a.guarded[#a.guarded + 1] = tab:GetHighlightTexture()
    if i == 1 then
      tab:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 1)
    else
      tab:SetPoint("LEFT", G["SpellBookFrameTabButton" .. (i - 1)], "RIGHT", -15, 0)
    end
    a.guarded[#a.guarded + 1] = tab
  end
  local side = G.CreateFrame("Frame", "SpellBookSideTabsFrame", f)
  for i = 1, 8 do
    local tab = G.CreateFrame("CheckButton", "SpellBookSkillLineTab" .. i, side)
    region(a, tab, nil):SetTexture(SKILL_TAB)
    a.guarded[#a.guarded + 1] = tab
  end
  local icons = G.CreateFrame("Frame", "SpellBookSpellIconsFrame", f)
  for i = 1, 12 do spellButton(a, i, icons) end

  G.BOOKTYPE_SPELL, G.BOOKTYPE_PROFESSION, G.BOOKTYPE_PET = "spell", "professions", "pet"
  G.SPELLS_PER_PAGE = 12
  f.bookType, f.selectedSkillLine = "spell", 2
  blizzard(a, "SpellBook_GetSpellBookSlot", function(b)
    local entry = a.book[b:GetID()]
    if not entry then return nil end
    if f.bookType == "pet" then return b:GetID() end
    return b:GetID(), entry.kind, entry.id
  end)
  G.GetSpellBookItemInfo = function(slot)
    local e = a.book[slot]
    if e then return e.kind, e.id end
  end
  G.IsPassiveSpell = function(slot) local e = a.book[slot] return e and e.passive end
  blizzard(a, "SpellButton_UpdateButton", function(b) updateButton(a, b) end)
  blizzard(a, "SpellButton_OnEnter", function() end)
  blizzard(a, "SpellBookFrame_UpdateSpells", function()
    for i = 1, 12 do G.SpellButton_UpdateButton(G["SpellButton" .. i]) end
  end)
  blizzard(a, "SpellBookFrame_Update", function()
    local prof = f.bookType == "professions"
    G.SpellBookPage1:SetTexture(prof and "Interface\\Spellbook\\Professions-Book-Left"
      or "Interface\\Spellbook\\Spellbook-Page-1")
    if prof then icons:Hide() else icons:Show() G.SpellBookFrame_UpdateSpells() end
  end)
  a.actions = {}
  G.GetActionInfo = function(slot) local x = a.actions[slot] if x then return x[1], x[2] end end
  G.GetSpellInfo = function(id) return a.spellNames[id] end
  G.GetMacroSpell = function() return nil end
  a.spellNames = { [100] = "Fireball", [101] = "Frostbolt" }
end

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  a.calls, a.guarded, a.book = {}, {}, {}
  for slot, entry in pairs(opts.book or {}) do a.book[slot] = entry end
  local loaded = opts.loaded or {}
  a.G.IsAddOnLoaded = function(n) return loaded[n] == true end
  fakeBook(a)
  for _, obj in ipairs(a.guarded) do guard(a, obj) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.before then opts.before(a) end
  a.world:Fire("PLAYER_LOGIN")
  return a
end

-- The paper, ribbon and header textures the module laid on SpellBookFrame.
local function drawn(a, file)
  for _, t in ipairs(a.G.SpellBookFrame.textures) do
    if t:IsShown() and tostring(t:GetTexture()):find("Spellbook\\" .. file, 1, true) then return t end
  end
end

local function buttonArt(a, i, cellLeft)
  for _, t in ipairs(a.G["SpellButton" .. i].textures) do
    local l = t:GetTexCoord()
    if t:IsShown() and tostring(t:GetTexture()):find("Spellbook\\spellbookelements", 1, true)
      and l and math.abs(l - cellLeft) < 1e-6 then
      return t
    end
  end
end

local RING, INACTIVE, TRAINER_SHADOW, GLOW = 884 / 1024, 148 / 1024, 608 / 1024, 424 / 1024
local INK = { 0.1804, 0.1059, 0.0588 }

local function isInk(fs)
  local r, g, b = fs:GetTextColor()
  return math.abs(r - INK[1]) < 1e-3 and math.abs(g - INK[2]) < 1e-3 and math.abs(b - INK[3]) < 1e-3
end

local BOOK = {
  [1] = { name = "Fireball", kind = "SPELL", id = 100 },
  [2] = { name = "Frostbolt", kind = "SPELL", id = 101 },
  [3] = { name = "Hot Streak", kind = "SPELL", id = 102, passive = true },
  [4] = { name = "Pyroblast", kind = "FUTURESPELL", id = 103 },
  [5] = { name = "Blink", kind = "FUTURESPELL", id = 104, trainer = true },
}

-- Bar changes repaint once, on the next frame.
local function barsFire(a, event, slot)
  a.world:Fire(event, slot)
  local ticker = a.ns.SpellbookUI.Cards.ticker
  if ticker:IsShown() then ticker.scripts.OnUpdate(ticker, 0.02) end
end

local function update(a)
  a.G.SpellBookFrame_Update()
end

function T.book_gets_retail_chrome_paper_and_hides_stock_pages(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  assert(a.ns.Chrome.IsApplied(G.SpellBookFrame), "no retail chrome on SpellBookFrame")
  assert(G.SpellBookFrameTopBorder:GetAlpha() == 0, "stock border kept")
  assert(G.SpellBookFrameInset:GetAlpha() == 0, "stock inset trim kept over the paper")
  update(a)
  assert(G.SpellBookPage1:GetAlpha() == 0 and G.SpellBookPage2:GetAlpha() == 0, "stock pages still drawn")
  assert(drawn(a, "spellbook-background_r") and drawn(a, "spellbook-background"), "no evergreen paper")
  assert(drawn(a, "spellbook-ribbon"), "no ribbon")
  assert(G.SpellBookFrameCloseButton:GetNormalTexture():GetTexture():find("Windows\\redbutton2x", 1, true),
    "close button not retail red")
end

function T.professions_tab_keeps_blizzard_pages(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  G.SpellBookFrame.bookType = "professions"
  update(a)
  assert(G.SpellBookPage1:GetAlpha() == 1 and G.SpellBookPage2:GetAlpha() == 1, "profession pages hidden")
  assert(not drawn(a, "spellbook-ribbon"), "paper drawn over the profession book")
  G.SpellBookFrame.bookType = "pet"
  update(a)
  assert(G.SpellBookPage1:GetAlpha() == 0 and drawn(a, "spellbook-ribbon"), "pet tab lost the paper")
end

function T.spell_buttons_become_cards(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  update(a)
  assert(buttonArt(a, 1, RING), "learned spell has no retail icon frame")
  assert(G.SpellButton1SlotFrame:IsShown() and G.SpellButton1SlotFrame:GetAlpha() == 0, "stock slot frame drawn")
  assert(G.SpellButton1Background:GetAlpha() == 0 and G.SpellButton1TextBackground:GetAlpha() == 0,
    "stock slot background drawn")
  assert(G.SpellButton1Highlight:GetAlpha() == 0, "stock square highlight kept")
  assert(isInk(G.SpellButton1SpellName) and isInk(G.SpellButton1SubSpellName), "name not in ink")
  assert(buttonArt(a, 4, INACTIVE) and not buttonArt(a, 4, RING), "future spell not on the inactive frame")
  assert(G.SpellButton4UnlearnedSlotFrame:GetAlpha() == 0, "stock unlearned frame drawn")
  assert(buttonArt(a, 5, TRAINER_SHADOW), "trainable spell has no trainer halo")
  assert(G.SpellButton5TrainSlotFrame:GetAlpha() == 0 and G.SpellButton5TrainTextBackground:GetAlpha() == 0,
    "stock trainer art drawn")
  assert(isInk(G.SpellButton5SpellName), "white trainer name left on paper")
  assert(not buttonArt(a, 6, RING) and not buttonArt(a, 6, INACTIVE), "empty slot drew a frame")
  a.book[1] = nil
  update(a)
  assert(not buttonArt(a, 1, RING), "card art kept when the slot emptied")
end

function T.cards_follow_page_turns_without_calling_blizzard(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  update(a)
  local before = a.calls.SpellButton_UpdateButton
  assert(before == 12, "test setup: " .. tostring(before))
  a.ns.UF:Set("spellbook", "options.highlightUnbound", true, "look")
  a.world:Fire("ACTIONBAR_SLOT_CHANGED", 1)
  a.ns.UF:OnProfileChanged()
  assert(a.calls.SpellButton_UpdateButton == before, "addon called SpellButton_UpdateButton itself (taints isPassive)")
  assert((a.calls.SpellBookFrame_Update or 0) == 1, "addon called SpellBookFrame_Update itself")
  assert(G.SpellButton1.isPassive == nil and G.SpellButton3.isPassive == true, "Blizzard's own fields disturbed")
end

function T.addon_writes_no_field_on_blizzard_frames(load)
  local a = boot(load, { book = BOOK })
  update(a)
  a.ns.UF:Set("spellbook", "options.highlightUnbound", true, "look")
  a.ns.UF:Set("spellbook", "options.scale", 0.9, "look")
  a.G.SpellButton2:GetScript("OnEnter")
  local enter = a.G.SpellButton2.scripts.OnEnter
  if enter then enter(a.G.SpellButton2) end
  local leave = a.G.SpellButton2.scripts.OnLeave
  if leave then leave(a.G.SpellButton2) end
  a.G.SpellBookFrame.bookType = "professions"
  update(a)
  a.ns.SpellbookUI.db.enabled = false
  a.ns.UF:OnProfileChanged()
end

function T.in_combat_updates_paint_and_scale_waits(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  a.world.inCombat = true
  update(a)
  assert(buttonArt(a, 1, RING), "cards not painted in combat")
  a.ns.UF:Set("spellbook", "options.scale", 0.8, "look")
  assert(G.SpellBookFrame:GetScale() == 1, "protected book scaled in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(G.SpellBookFrame:GetScale() == 0.8, "scale not applied after combat")
end

function T.unbound_spells_glow(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  a.actions[1] = { "spell", 100 }
  update(a)
  assert(buttonArt(a, 2, GLOW), "unbound Frostbolt not glowing by default")
  a.ns.UF:Set("spellbook", "options.highlightUnbound", false, "look")
  assert(not buttonArt(a, 2, GLOW), "glow kept with the option off")
  a.ns.UF:Set("spellbook", "options.highlightUnbound", true, "look")
  assert(not buttonArt(a, 1, GLOW), "bound Fireball glowing")
  assert(not buttonArt(a, 3, GLOW), "passive glowing")
  assert(not buttonArt(a, 4, GLOW), "unlearned spell glowing")
  a.actions[2] = { "spell", 101 }
  barsFire(a, "ACTIONBAR_SLOT_CHANGED", 2)
  assert(not buttonArt(a, 2, GLOW), "glow kept after Frostbolt went on a bar")
  a.actions[2] = nil
  barsFire(a, "ACTIONBAR_SLOT_CHANGED", 2)
  G.SpellBookFrame.bookType = "pet"
  update(a)
  assert(not buttonArt(a, 2, GLOW), "pet spells glow")
end

-- GetShapeshiftFormInfo (StanceBar.lua, build 18414) -> texture, name, isActive, isCastable.
function T.stance_bar_forms_never_glow(load)
  local a = boot(load, { book = BOOK })
  update(a)
  assert(buttonArt(a, 1, GLOW) and buttonArt(a, 2, GLOW), "unbound spells not glowing")
  a.G.GetNumShapeshiftForms = function() return 1 end
  a.G.GetShapeshiftFormInfo = function() return "Interface\\Icons\\Form", "Frostbolt", nil, 1 end
  barsFire(a, "UPDATE_SHAPESHIFT_FORMS")
  assert(not buttonArt(a, 2, GLOW), "a stance bar form glows")
  assert(buttonArt(a, 1, GLOW), "glow lost on a spell that is no form")
end

function T.every_spell_in_a_macro_counts_as_on_a_bar(load)
  local a = boot(load)
  local onBar = a.ns.SpellbookUI.IsOnBar
  a.G.SLASH_CAST1, a.G.SLASH_USE1, a.G.SLASH_CASTSEQUENCE1 = "/cast", "/use", "/castsequence"
  a.G.GetMacroSpell = function() return "Shown Spell" end
  a.G.GetMacroInfo = function()
    return "m", "icon", "#showtooltip\n/cast [mod:shift,@focus] Frost Nova; [combat] !Ice Block\n"
      .. "/castsequence reset=5/target Scorch, Fire Blast\n/CAST Faerie Fire(Feral)\n/say Blizzard"
  end
  a.actions[1] = { "macro", 1 }
  a.world:Fire("ACTIONBAR_SLOT_CHANGED", 1)
  for _, name in ipairs({ "Shown Spell", "Frost Nova", "Ice Block", "Scorch", "Fire Blast", "Faerie Fire" }) do
    assert(onBar(name), name .. " in a macro on a bar not counted")
  end
  assert(not onBar("Blizzard"), "chat text counted as a spell")
end

-- Owner, 2026-12-24: a macro with a modifier fires the slot event on every key press.
function T.slot_events_without_a_change_do_no_work(load)
  local a = boot(load, { book = BOOK })
  local ticker, bodies = a.ns.SpellbookUI.Cards.ticker, 0
  a.actions[1] = { "macro", 7 }
  a.G.GetMacroInfo = function() bodies = bodies + 1 return "m", "icon", "" end
  barsFire(a, "UPDATE_MACROS")
  update(a)
  local before = bodies
  assert(before > 0, "macro never read")
  for _ = 1, 50 do a.world:Fire("ACTIONBAR_SLOT_CHANGED", 1) end
  a.world:Fire("ACTIONBAR_SLOT_CHANGED", 0)
  assert(not ticker:IsShown() and bodies == before, "modifier flips repaint or rescan")
  for slot = 1, 60 do
    a.actions[slot] = { "macro", 7 + slot }
    a.world:Fire("ACTIONBAR_SLOT_CHANGED", slot)
  end
  assert(bodies == before, "rescanned once per event, not once per frame")
  ticker.scripts.OnUpdate(ticker, 0.02)
  assert(bodies == before + 60, "changed bars not read exactly once: " .. bodies - before)
  a.G.SpellBookFrame:Hide()
  a.actions[1] = nil
  a.world:Fire("ACTIONBAR_SLOT_CHANGED", 1)
  assert(not ticker:IsShown(), "closed book repaints")
end

function T.replaced_spells_match_by_id(load)
  local a = boot(load)
  a.actions[1] = { "spell", 100 }
  a.world:Fire("ACTIONBAR_SLOT_CHANGED", 1)
  assert(a.ns.SpellbookUI.IsOnBar("Talented Fireball", 100), "same spell id under another name not counted")
  assert(not a.ns.SpellbookUI.IsOnBar("Talented Fireball", 101), "other spell id counted")
end

function T.off_spec_names_stay_readable(load)
  local a = boot(load, { book = BOOK })
  a.offSpec = true
  update(a)
  local r = a.G.SpellButton1SpellName:GetTextColor()
  assert(r < 0.6, "off-spec name left light grey on paper")
end

function T.bottom_and_side_tabs_go_retail(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  update(a)
  for _, part in ipairs(TAB_PARTS) do
    local t = G["SpellBookFrameTabButton1" .. part]
    assert(t:GetTexture():find("Windows\\uiframetabs", 1, true), part .. " not retail")
  end
  assert(G.SpellBookFrameTabButton1Left:GetWidth() == 35, "retail tab side width")
  assert(G.SpellBookFrameTabButton1:GetHighlightTexture():GetAlpha() == 0, "stock tab highlight kept")
  local p, rel, rp = G.SpellBookFrameTabButton2:GetPoint(1)
  assert(p == "TOPLEFT" and rel == G.SpellBookFrameTabButton1 and rp == "TOPRIGHT", "tabs not re-chained")
  assert(G.SpellBookFrameTabButton1:GetWidth() >= 64, "tab not sized to its text")
  local bg = G.SpellBookSkillLineTab1.textures[1]
  assert(bg:GetTexture():find("Spellbook\\spellbook-skilllinetab", 1, true), "side tab art not retail")
end

function T.module_off_puts_the_stock_book_back(load)
  local a = boot(load, { book = BOOK })
  local G = a.G
  a.ns.UF:Set("spellbook", "options.highlightUnbound", true, "look")
  a.ns.UF:Set("spellbook", "options.scale", 0.9, "look")
  update(a)
  a.ns.SpellbookUI.db.enabled = false
  a.ns.UF:OnProfileChanged()
  assert(not a.ns.Chrome.IsApplied(G.SpellBookFrame), "chrome kept")
  assert(G.SpellBookPage1:GetAlpha() == 1 and G.SpellBookFrameInset:GetAlpha() == 1, "stock pages not back")
  assert(not drawn(a, "spellbook-ribbon") and not drawn(a, "spellbook-background"), "paper kept")
  assert(not buttonArt(a, 1, RING) and not buttonArt(a, 2, GLOW), "card art kept")
  assert(G.SpellButton1SlotFrame:GetAlpha() == 1 and G.SpellButton1Highlight:GetAlpha() == 1, "stock slot art hidden")
  assert(G.SpellBookFrameTabButton1Left:GetTexture() == STOCK_TAB, "stock tab art not restored")
  assert(G.SpellBookFrameTabButton1Left:GetWidth() == 20, "stock tab size not restored")
  local p, rel, rp, x = G.SpellBookFrameTabButton2:GetPoint(1)
  assert(p == "LEFT" and rp == "RIGHT" and x == -15, "stock tab chain not restored")
  assert(G.SpellBookSkillLineTab1.textures[1]:GetTexture() == SKILL_TAB, "stock side tab art not restored")
  assert(G.SpellBookFrame:GetScale() == 1, "scale kept")
  update(a)
  assert(not buttonArt(a, 1, RING), "cards repainted while off")
  assert(G.SpellBookPage1:GetAlpha() == 1, "pages hidden while off")
  a.ns.SpellbookUI.db.enabled = true
  a.ns.UF:OnProfileChanged()
  assert(a.ns.Chrome.IsApplied(G.SpellBookFrame) and buttonArt(a, 1, RING), "not re-applied when switched on")
end

function T.module_off_at_login_leaves_book_untouched(load)
  local a = boot(load, { book = BOOK, before = function(a) a.ns.SpellbookUI.db.enabled = false end })
  update(a)
  assert(not a.ns.Chrome.IsApplied(a.G.SpellBookFrame), "chrome applied while off")
  assert(not buttonArt(a, 1, RING) and a.G.SpellBookPage1:GetAlpha() == 1, "book restyled while off")
  assert(a.G.SpellButton1.scripts.OnEnter == nil, "protected spell buttons hooked while off")
end

function T.elvui_leaves_book_untouched(load)
  local a = boot(load, { book = BOOK, loaded = { ElvUI = true } })
  update(a)
  assert(not a.ns.Chrome.IsApplied(a.G.SpellBookFrame), "chrome applied with ElvUI")
  assert(a.ns.SpellbookUI:Blocker() == "ElvUI", "blocker not named")
end

function T.hover_hooks_wait_for_combat_end(load)
  local a = boot(load, { book = BOOK, before = function(a) a.world.inCombat = true end })
  local G = a.G
  assert(G.SpellButton1.scripts.OnEnter == nil, "protected spell button hooked in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  update(a)
  local plate
  for _, t in ipairs(G.SpellButton1.textures) do
    local l = t:GetTexCoord()
    if l and math.abs(l - 224 / 1024) < 1e-6 then plate = t end
  end
  G.SpellButton1.scripts.OnEnter(G.SpellButton1)
  assert(plate and plate:GetAlpha() == 1, "backplate not lit on hover")
  G.SpellButton1.scripts.OnLeave(G.SpellButton1)
  assert(plate:GetAlpha() == 0.25, "backplate not dimmed after hover")
end

return T
