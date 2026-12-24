local T = {}

-- The DragonUI book (Spellbook/Book*.lua) against a stubbed 5.4.8 spellbook, as SpellBookFrame.lua (build 18414)
-- reads it: GetSpellTabInfo -> name, texture, offset, numSlots, isGuild, offSpecID; GetSpellBookItemInfo -> type, id.
local SPELLS = {
  [1] = { "SPELL", 6603, "Auto Attack" },
  [2] = { "SPELL", 2006, "Mass Resurrection", passive = false },
  [3] = { "SPELL", 133, "Fireball" },
  [4] = { "SPELL", 11366, "Pyroblast" },
  [5] = { "SPELL", 48108, "Hot Streak", passive = true },
  [6] = { "FUTURESPELL", 2120, "Flamestrike", level = 44 },
  [7] = { "FLYOUT", 84, "Portals" },
  [8] = { "SPELL", 116, "Frostbolt" },
  [9] = { "SPELL", 120, "Cone of Cold" },
}
local TABS = {
  { "General", "Interface\\Icons\\General", 0, 2, nil, 0 },
  { "Fire", "Interface\\Icons\\Fire", 2, 5, nil, 0 },
  { "Frost", "Interface\\Icons\\Frost", 7, 2, nil, 64 },
}
local PET = { { "PETACTION", 1, "Firebolt" }, { "PETACTION", 2, "Phase Shift", autocast = true } }

local function spellbookApi(a)
  local G = a.G
  a.spells, a.tabs, a.pet = SPELLS, TABS, nil
  G.BOOKTYPE_SPELL, G.BOOKTYPE_PET, G.BOOKTYPE_PROFESSION = "spell", "pet", "professions"
  local function entry(index, book)
    if book == "pet" then return a.pet and a.pet[index] end
    return a.spells[index]
  end
  G.GetNumSpellTabs = function() return #a.tabs end
  G.GetSpellTabInfo = function(tab) return unpack(a.tabs[tab] or {}) end
  G.GetSpellBookItemInfo = function(i, book)
    local e = entry(i, book)
    if e then return e[1], e[2] end
  end
  G.GetSpellBookItemName = function(i, book)
    local e = entry(i, book)
    if e then return e[3], "" end
  end
  G.GetSpellBookItemTexture = function(i, book)
    local e = entry(i, book)
    if e then return "Interface\\Icons\\" .. e[3] end
  end
  G.IsPassiveSpell = function(i, book)
    local e = entry(i, book)
    return e and e.passive and 1 or nil
  end
  G.GetSpellAvailableLevel = function(i, book)
    local e = entry(i, book)
    return e and e.level
  end
  G.HasPetSpells = function()
    if a.pet then return #a.pet, "DEMON" end
  end
  G.PetHasSpellbook = function() return a.pet ~= nil end
  G.GetProfessions = function() end
  G.GetProfessionInfo = function() end
  G.GetSpellAutocast = function(i, book)
    local e = entry(i, book)
    if book == "pet" and e and e.autocast then return 1, 1 end
  end
  G.PET_TYPE_DEMON, G.PET, G.TRADE_SKILLS, G.SPELLBOOK = "Demon", "Pet", "Professions", "Spellbook"
  G.SLASH_PET_AUTOCASTTOGGLE1, G.SLASH_CLICK1 = "/petautocasttoggle", "/click"
  G.SPELLBOOK_AVAILABLE_AT, G.SPELL_PASSIVE, G.PAGE_NUMBER = "Level %d", "Passive", "Page %d"
  G.UnitName = function(unit)
    if unit == "player" then return "Tester" end
    if unit == "pet" and a.pet then return "Grimbolt" end
  end
  G.UnitClass = function() return "Mage", "MAGE" end
  G.GetSpellLink = function() return nil end
  G.IsSelectedSpellBookItem = function() return nil end
  G.CooldownFrame_SetTimer = function() end
  G.GetSpellCooldown = function() return 0, 0, 1 end
  G.GetActionInfo = function() return nil end
  G.GetMacroSpell = function() return nil end
  G.GetCursorInfo = function() return nil end
  G.ERR_NOT_IN_COMBAT = "You can't do that while in combat"
  G.UIErrorsFrame = a.world:MakeFrame("UIErrorsFrame")
  G.UIErrorsFrame.AddMessage = function() end
  G.UIErrorsFrame.Raise = function() end
  G.GameTooltip = a.world:MakeFrame("GameTooltip")
  G.GameTooltip.GetOwner = function() return nil end
  G.GameTooltip.IsOwned = function() return false end
  G.MicroButtonTooltipText = function(text) return text end
  G.GameTooltip_AddNewbieTip = function() end
  G.GameTooltip_Hide = function() end
  a.closedAll = 0
  G.CloseAllWindows = function() a.closedAll = a.closedAll + 1 end
  G.UpdateMicroButtons = function() end
  a.hidden = {}
  G.HideUIPanel = function(f)
    a.hidden[#a.hidden + 1] = f
    f:Hide()
  end
  G.SpellFlyout = a.world:MakeFrame("SpellFlyout")
end

-- Blizzard's frames the book touches; SpellBookFrame is the stock book it must leave alone.
local function blizzardFrames(a)
  local G, w = a.G, a.world
  local book = w:MakeFrame("SpellBookFrame")
  book.bookType = "spell"
  book:Hide()
  local micro = G.CreateFrame("Button", "SpellbookMicroButton", G.UIParent)
  micro.rect = { 100, 0, 28, 58 }
  micro.SetButtonState = function() end
  micro.LockHighlight = function() end
  micro.UnlockHighlight = function() end
  -- Enough of the stock book for SpellbookUI's restyle (its own test covers it in full).
  for i = 1, 5 do
    local name = "SpellBookFrameTabButton" .. i
    local tab = G.CreateFrame("Button", name, book)
    for _, part in ipairs({ "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do
      tab:CreateTexture(name .. part)
    end
    tab:CreateFontString(name .. "Text")
    tab:SetHighlightTexture("Interface\\PaperDollInfoFrame\\UI-Character-Tab-RealHighlight")
  end
  for _, fn in ipairs({ "SpellBookFrame_Update", "SpellBookFrame_UpdateSpells", "SpellButton_UpdateButton" }) do
    G[fn] = function() end
  end
end

-- Restricted snippets run as plain Lua with the 18414 environment's names; handles are the frames themselves.
local function snippetHelpers(a)
  local G, w = a.G, a.world
  local create = G.CreateFrame
  G.CreateFrame = function(...)
    local f = create(...)
    f.GetFrameRef = function(self, label) return self.frameRefs and self.frameRefs[label] end
    f.CallMethod = function(self, name, ...) return self[name](self, ...) end
    f.SetBindingClick = function(self, _, key, name)
      self.boundKeys = self.boundKeys or {}
      self.boundKeys[key] = name
    end
    f.ClearBindings = function(self) self.boundKeys = nil end
    return f
  end
  a.run = function(body, selfFrame, control, args)
    args = args or {}
    local chunk = assert(loadstring("local self, button, down, delta = ... " .. body))
    setfenv(chunk, { owner = control, control = control, select = select, tostring = tostring,
      GetBindingKey = G.GetBindingKey, PlayerInCombat = function() return w.inCombat end })
    local was = w.secureCaller
    w.secureCaller = true
    local r = { chunk(selfFrame, args.button, args.down, args.delta) }
    w.secureCaller = was
    return unpack(r)
  end
  G.SecureHandlerExecute = function(frame, body) a.run(body, frame, frame) end
end

-- The book's one next-frame runner (coalesced rebuilds, the deferred swap of Blizzard's book).
local function tick(a)
  local ticker = a.ns.SpellbookBook and a.ns.SpellbookBook.ticker
  if ticker and ticker:IsShown() then ticker.scripts.OnUpdate(ticker, 0.05) end
end

local function boot(load, opts)
  opts = opts or {}
  local a = load()
  spellbookApi(a)
  snippetHelpers(a)
  blizzardFrames(a)
  a.world.bindings.TOGGLESPELLBOOK = { "P" }
  a.world.bindings.TOGGLEPETBOOK = { "SHIFT-P" }
  a.world.bindings.TOGGLEGAMEMENU = { "ESCAPE" }
  if opts.pet then a.pet = PET end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if opts.before then opts.before(a) end
  a.world:Fire("PLAYER_LOGIN")
  tick(a)
  a.Book = a.ns.SpellbookBook
  return a
end

local function click(a, frame, button)
  return a.run(frame:GetAttribute("_onclick"), frame, frame, { button = button or "LeftButton" })
end

local function names(entries)
  local out = {}
  for _, e in ipairs(entries) do out[#out + 1] = e.name end
  return table.concat(out, ",")
end

function T.catalog_reads_general_class_and_pet(load)
  local a = boot(load, { pet = true })
  local B = a.Book
  local general = B.BuildSections(B.GENERAL, B.Filters())
  assert(#general == 1 and names(general[1].entries) == "Auto Attack,Mass Resurrection", "general: "
    .. (general[1] and names(general[1].entries) or "none"))
  local class = B.BuildSections(B.CLASS, B.Filters())
  assert(#class == 1 and class[1].title == "Fire", "off-spec Frost tab shown or Fire missing")
  assert(names(class[1].entries) == "Fireball,Pyroblast,Hot Streak,Portals,Flamestrike",
    "class order (learned first, unlearned last): " .. names(class[1].entries))
  local fire = class[1].entries
  assert(fire[1].cast == 133 and fire[1].action == "spell" and fire[1].index == 3, "Fireball not cast by id")
  assert(fire[3].passive and fire[3].cast == nil, "passive castable")
  assert(fire[4].action == "flyout" and fire[4].cast == 84, "flyout not a secure flyout")
  assert(fire[5].unlearned and fire[5].level == 44 and fire[5].cast == nil, "FUTURESPELL not unlearned")
  local pet = B.BuildSections(B.PET, B.Filters())
  assert(pet[1].title == "Grimbolt" and #pet[1].entries == 2, "pet section")
  assert(pet[1].entries[1].cast == "Firebolt", "pet ability not cast by name")
  assert(pet[1].entries[2].autocast == "/petautocasttoggle Phase Shift", "autocast toggle missing")
  assert(B.CategoryLabel(B.PET) == "Demon" and B.CategoryLabel(B.CLASS) == "Mage", "labels")
end

function T.no_pet_book_without_pet_spells(load)
  local a = boot(load)
  assert(not a.Book.CategoryExists(a.Book.PET), "pet category without a pet")
  assert(a.Book.root:GetAttribute("has-3") == nil, "has-pet published without a pet")
end

-- The event bus passes the event name before the unit; both handlers once read it as the unit and never ran.
function T.pet_and_vehicle_events_reach_the_book(load)
  local a = boot(load)
  local B = a.Book
  a.pet = PET
  a.world:Fire("UNIT_PET", "party1")
  tick(a)
  assert(B.root:GetAttribute("has-3") == nil, "another player's pet rebuilt the book")
  a.world:Fire("UNIT_PET", "player")
  tick(a)
  assert(B.root:GetAttribute("has-3"), "pet page missing after summoning a pet")
  a.pet = nil
  a.world:Fire("UNIT_PET", "player")
  tick(a)
  assert(not B.root:GetAttribute("has-3"), "pet page kept after the pet left")
  local placed, place = 0, B.PlaceMicroCatcher
  B.PlaceMicroCatcher = function() placed = placed + 1 return place() end
  a.world:Fire("UNIT_ENTERED_VEHICLE", "party1")
  assert(placed == 0, "another player's vehicle moved the micro catcher")
  a.world:Fire("UNIT_ENTERED_VEHICLE", "player")
  a.world:Fire("UNIT_EXITED_VEHICLE", "player")
  assert(placed == 2, "micro catcher not placed on entering and leaving a vehicle: " .. placed)
end

function T.search_and_filters(load)
  local a = boot(load)
  local B = a.Book
  a.ns.UF:Set("spellbook", "options.hidePassives", true, "look")
  local class = B.BuildSections(B.CLASS, B.Filters())
  assert(not names(class[1].entries):find("Hot Streak"), "passive kept")
  a.ns.UF:Set("spellbook", "options.hideUnlearned", true, "look")
  class = B.BuildSections(B.CLASS, B.Filters())
  assert(not names(class[1].entries):find("Flamestrike"), "unlearned kept")
  local filters = B.Filters()
  filters.query = B.NormalizeQuery("PYRO")
  class = B.BuildSections(B.CLASS, filters)
  assert(names(class[1].entries) == "Pyroblast", "search: " .. names(class[1].entries))
  filters.query = B.NormalizeQuery("(")
  assert(#B.BuildSections(B.CLASS, filters) == 0, "query read as a pattern")
end

local function many(n, title)
  local entries = {}
  for i = 1, n do entries[i] = { name = "S" .. i, key = "k" .. i } end
  return { title = title, entries = entries }
end

function T.pages_hold_three_by_nine(load)
  local a = boot(load)
  local B = a.Book
  local wide = B.FlowSections({ many(60) }, 2)
  assert(#wide == 2 and #wide[1].cards == 54 and #wide[2].cards == 6, "two pages of 27 per spread")
  local first, right = wide[1].cards[1], wide[1].cards[28]
  assert(right.x > first.x + 600 and right.y == first.y, "card 28 not top-left of the right page")
  assert(wide[1].cards[4].y < first.y and wide[1].cards[4].x == first.x, "not three columns")
  local narrow = B.FlowSections({ many(30) }, 1)
  assert(#narrow == 2 and #narrow[1].cards == 27 and #narrow[2].cards == 3, "one page of 27")
  local titled = B.FlowSections({ many(2, "Fire"), many(2, "Frost") }, 1)
  assert(#titled[1].headers == 2 and titled[1].headers[1].title == "Fire", "headers")
  assert(titled[1].cards[1].y < titled[1].headers[1].y, "header not above its cards")
  assert(titled[1].cards[3].y < titled[1].headers[2].y, "second section not under its header")
end

function T.slots_are_published_as_attributes(load)
  local a = boot(load, { pet = true })
  local root = a.Book.root
  assert(root:IsProtected(), "book root not secure")
  assert(root:GetAttribute("c-2-1-1") == 6603 and root:GetAttribute("t-2-1-1") == "spell", "general slot 1")
  assert(type(root:GetAttribute("x-2-1-1")) == "number" and type(root:GetAttribute("y-2-1-1")) == "number",
    "slot position")
  assert(root:GetAttribute("c-1-1-1") == 133 and root:GetAttribute("d-1-1-1") == 133, "class slot 1")
  assert(root:GetAttribute("x-1-1-3") == nil, "passive slot has a secure position")
  assert(root:GetAttribute("t-1-1-4") == "flyout" and root:GetAttribute("c-1-1-4") == 84, "flyout slot")
  assert(root:GetAttribute("d-1-1-4") == nil, "flyout picked up as a spell id")
  assert(root:GetAttribute("c-3-1-1") == "Firebolt" and root:GetAttribute("a-3-1-2"), "pet slots")
  assert(root:GetAttribute("pages-1") == 1 and root:GetAttribute("has-3") == true, "page count, pet presence")
end

function T.keys_and_micro_open_the_book_in_combat(load)
  local a = boot(load, { pet = true })
  local B, w = a.Book, a.world
  local o = w.overrides.P
  assert(o and o.name == "BetterMoPFramesSpellbookToggle" and o.button == "LeftButton", "P not taken over")
  assert(w.overrides["SHIFT-P"].button == "RightButton", "pet book key not taken over")
  w.inCombat = true
  click(a, B.toggle, "LeftButton")
  assert(B.root:IsShown() and B.root:GetAttribute("cat") == B.CLASS, "key did not open the class book")
  local seat = B.root:GetFrameRef("slot1")
  local x, y = B.root:GetAttribute("x-1-1-1"), B.root:GetAttribute("y-1-1-1")
  local p = { seat:GetPoint(1) }
  assert(seat:IsShown() and p[4] == x and p[5] == y, "slot 1 not placed by the snippet")
  assert(not B.root:GetFrameRef("slot3"):IsShown(), "passive slot shown")
  click(a, B.toggle, "RightButton")
  assert(B.root:GetAttribute("cat") == B.PET, "pet key did not switch to the pet book")
  click(a, B.toggle, "RightButton")
  assert(not B.root:IsShown(), "pet key did not close the pet book")
  click(a, B.micro, "LeftButton")
  assert(B.root:IsShown() and B.root:GetAttribute("cat") == B.CLASS, "micro catcher did not open the book")
  a.run(B.root:GetAttribute("_onshow"), B.root, B.root)
  assert(B.root.boundKeys.ESCAPE == "BetterMoPFramesSpellbookClose", "Escape not bound to close")
  click(a, B.close)
  assert(not B.root:IsShown(), "close button did not close")
end

function T.clicks_resolve_the_spell_from_attributes(load)
  local a = boot(load)
  local B = a.Book
  click(a, B.toggle)
  local seat = B.root:GetFrameRef("slot1")
  local wrap = seat.wraps.OnClick
  assert(wrap and wrap.header == B.root, "slot click not wrapped by the root")
  a.world.inCombat = true
  a.run(wrap.pre, seat, B.root, { button = "LeftButton" })
  assert(seat:GetAttribute("spell") == 133 and seat:GetAttribute("type1") == "spell", "Fireball not armed")
  local flyout = B.root:GetFrameRef("slot4")
  a.run(wrap.pre, flyout, B.root, { button = "LeftButton" })
  assert(flyout:GetAttribute("type1") == "flyout" and flyout:GetAttribute("spell") == 84, "flyout not armed")
  local kind, id = a.run(seat:GetAttribute("_ondragstart"), seat, seat, { button = "LeftButton" })
  assert(kind == "spell" and id == 133, "combat drag does not pick up Fireball")
  a.world.inCombat = false
  assert(a.run(seat:GetAttribute("_ondragstart"), seat, seat, {}) == nil, "out of combat the snippet drags")
end

function T.paging_and_tabs_in_combat(load)
  local a = boot(load)
  local B, root = a.Book, a.Book.root
  local fire = {}
  for i = 1, 70 do fire[i] = { "SPELL", 1000 + i, "Spell " .. i } end
  a.spells = fire
  a.tabs = { { "General", "", 0, 0, nil, 0 }, { "Fire", "", 0, 70, nil, 0 } }
  a.ns.UF:Set("spellbook", "options.onePage", true, "look")
  a.world:Fire("SPELLS_CHANGED")
  tick(a)
  assert(root:GetAttribute("pages-1") == 3, "70 spells in one-page mode: " .. tostring(root:GetAttribute("pages-1")))
  click(a, B.toggle)
  a.world.inCombat = true
  click(a, B.forward)
  assert(root:GetAttribute("page-1") == 2, "forward arrow did not turn the page in combat")
  a.run(root:GetAttribute("_onmousewheel"), root, root, { delta = -1 })
  assert(root:GetAttribute("page-1") == 3, "wheel did not turn the page")
  click(a, B.forward)
  assert(root:GetAttribute("page-1") == 3, "paged past the end")
  click(a, B.catchers[B.GENERAL])
  assert(root:GetAttribute("cat") == B.GENERAL and root:GetAttribute("cat-book") == B.GENERAL, "tab switch")
end

function T.nothing_is_written_in_combat(load)
  local a = boot(load)
  local B, root, w = a.Book, a.Book.root, a.world
  w.inCombat = true
  a.spells = { [1] = SPELLS[1], [2] = SPELLS[2], [3] = { "SPELL", 2136, "Fire Blast" } }
  a.tabs = { TABS[1], { "Fire", "", 2, 1, nil, 0 } }
  w:Fire("SPELLS_CHANGED")
  tick(a)
  a.ns.UF:Set("spellbook", "options.hidePassives", true, "look")
  w.bindings.TOGGLESPELLBOOK = { "K" }
  w:Fire("UPDATE_BINDINGS")
  tick(a)
  assert(root:GetAttribute("c-1-1-1") == 133, "attributes rewritten in combat")
  w.inCombat = false
  w:Fire("PLAYER_REGEN_ENABLED")
  tick(a)
  assert(root:GetAttribute("c-1-1-1") == 2136, "book not rebuilt after combat")
  assert(w.overrides.K and not w.overrides.P, "keys not rebound after combat")
end

-- Owner 2026-12-23: Professions opened Blizzard's book; now a page of its own. GetProfessionInfo per
-- SpellBook_UpdateProfTab (18414): name, icon, rank, max, spell count, offset into BOOKTYPE_PROFESSION.
local function professions(a)
  local G = a.G
  a.spells[20] = { "SPELL", 3908, "Tailoring" }
  a.spells[21] = { "SPELL", 2656, "Smelting" }
  a.spells[22] = { "SPELL", 7620, "Fishing" }
  a.spells[23] = { "SPELL", 63280, "Lucky", passive = true }
  local info = {
    [1] = { "Tailoring", "Interface\\Icons\\Trade_Tailoring", 450, 600, 1, 19, 197 },
    [2] = { "Mining", "Interface\\Icons\\Trade_Mining", 75, 150, 1, 20, 186 },
    [4] = { "Fishing", "Interface\\Icons\\Trade_Fishing", 1, 75, 2, 21, 356 },
  }
  G.GetProfessions = function() return 1, 2, nil, 4, nil, nil end
  G.GetProfessionInfo = function(i) return unpack(info[i]) end
end

local function copySpells(a)
  local out = {}
  for k, v in pairs(a.spells) do out[k] = v end
  a.spells = out
end

function T.professions_page_lists_each_profession(load)
  local a = boot(load, { before = function(a) copySpells(a) professions(a) end })
  local B, root = a.Book, a.Book.root
  local sections = B.BuildSections(B.PROFESSION, B.Filters())
  assert(#sections == 3, "professions: " .. #sections)
  assert(sections[1].title == "Tailoring (450/600)" and names(sections[1].entries) == "Tailoring", "Tailoring section")
  assert(sections[3].title == "Fishing (1/75)" and names(sections[3].entries) == "Fishing,Lucky", "Fishing section")
  local tailoring = sections[1].entries[1]
  assert(tailoring.cast == 3908 and tailoring.action == "spell" and tailoring.book == "professions", "not cast by id")
  assert(B.CategoryLabel(B.PROFESSION) == "Professions", "tab label")
  assert(root:GetAttribute("has-" .. B.PROFESSION) and root:GetAttribute("c-4-1-1") == 3908, "slots not published")
end

function T.professions_tab_and_key_open_the_page_in_combat(load)
  local a = boot(load, { before = function(a)
    copySpells(a)
    professions(a)
    a.world.bindings.TOGGLEPROFESSIONBOOK = { "K" }
  end })
  local B, root, w = a.Book, a.Book.root, a.world
  assert(w.overrides.K and w.overrides.K.button == "MiddleButton", "professions key not taken over")
  w.inCombat = true
  click(a, B.toggle, "LeftButton")
  click(a, B.catchers[B.PROFESSION])
  assert(root:GetAttribute("cat") == B.PROFESSION and root:GetAttribute("cat-book") == B.CLASS,
    "tab did not switch to professions, or made it the spellbook key's page")
  click(a, B.toggle, "MiddleButton")
  assert(not root:IsShown(), "professions key did not close the professions page")
  click(a, B.toggle, "MiddleButton")
  assert(root:IsShown() and root:GetAttribute("cat") == B.PROFESSION, "professions key did not open the page")
  click(a, B.toggle, "LeftButton")
  assert(root:IsShown() and root:GetAttribute("cat") == B.CLASS, "spellbook key did not switch back to spells")
end

function T.blizzard_professions_page_is_reclaimed_too(load)
  local a = boot(load, { before = function(a) copySpells(a) professions(a) end })
  local G, B = a.G, a.Book
  G.SpellBookFrame.bookType = "professions"
  G.SpellBookFrame:Show()
  tick(a)
  assert(not G.SpellBookFrame:IsShown() and B.root:IsShown(), "Blizzard's professions page not swapped")
  assert(B.root:GetAttribute("cat") == B.PROFESSION, "swapped to the wrong page")
end

function T.blizzard_spell_book_is_reclaimed(load)
  local a = boot(load)
  local G, B = a.G, a.Book
  G.SpellBookFrame.bookType = "professions"
  G.SpellBookFrame:Show()
  tick(a)
  assert(G.SpellBookFrame:IsShown() and not B.root:IsShown(), "empty professions page taken over")
  assert(not B.catchers[B.PROFESSION]:IsShown(), "professions tab shown without professions")
  G.SpellBookFrame:Hide()
  G.SpellBookFrame.bookType = "spell"
  G.SpellBookFrame:Show()
  tick(a)
  assert(not G.SpellBookFrame:IsShown() and B.root:IsShown(), "Blizzard's spell book not swapped for the new one")
end

function T.book_off_leaves_blizzard_book_alone(load)
  local a = boot(load, { before = function(a)
    a.ns.UF:Set("spellbook", "options.book", false, "look")
  end })
  local G, w = a.G, a.world
  assert(w.overrides.P == nil, "keys taken with the book off")
  G.SpellBookFrame.bookType = "spell"
  G.SpellBookFrame:Show()
  tick(a)
  assert(G.SpellBookFrame:IsShown() and #a.hidden == 0, "Blizzard's book hidden with the book off")
  a.ns.UF:Set("spellbook", "options.book", true, "look")
  tick(a)
  assert(w.overrides.P, "keys not taken when switched on")
  a.ns.SpellbookUI.db.enabled = false
  a.ns.UF:OnProfileChanged()
  tick(a)
  assert(w.overrides.P == nil, "keys kept with the spellbook module off")
  assert(not a.ns.SpellbookBook.micro:IsShown(), "micro catcher kept with the module off")
end

function T.cards_draw_the_open_page(load)
  local a = boot(load)
  local B = a.Book
  click(a, B.toggle)
  local card = B.cards[1]
  assert(card:IsShown() and card.name:GetText() == "Fireball", "card 1 not Fireball")
  assert(card.icon:GetTexture() == "Interface\\Icons\\Fireball", "card icon")
  local grey = B.cards[5]
  assert(grey.name:GetText() == "Flamestrike" and grey.icon.desaturated, "unlearned card not greyed")
  assert(grey.sub:GetText() == "Level 44", "unlearned card has no level: " .. tostring(grey.sub:GetText()))
  assert(not B.cards[6]:IsShown(), "empty card shown")
end

-- Owner, 2026-12-24: death knight presences and the like live on the stance bar, so they never glow.
function T.cards_glow_unless_on_a_bar_or_the_stance_bar(load)
  local a = boot(load)
  local B = a.Book
  a.G.GetSpellInfo = function(id) return id == 11366 and "Pyroblast" or nil end
  click(a, B.toggle)
  assert(B.cards[1].glow:IsShown() and B.cards[2].glow:IsShown(), "spells on no bar not glowing by default")
  for i = 3, 5 do assert(not B.cards[i].glow:IsShown(), "passive, flyout or unlearned card " .. i .. " glows") end
  a.G.GetActionInfo = function(slot) if slot == 1 then return "spell", 11366 end end
  a.world:Fire("ACTIONBAR_SLOT_CHANGED", 1)
  tick(a)
  assert(not B.cards[2].glow:IsShown(), "Pyroblast glows on a bar")
  a.G.GetNumShapeshiftForms = function() return 1 end
  a.G.GetShapeshiftFormInfo = function() return "Interface\\Icons\\Form", "Fireball", nil, 1 end
  a.world:Fire("UPDATE_SHAPESHIFT_FORMS")
  tick(a)
  assert(not B.cards[1].glow:IsShown(), "a stance bar form glows")
end

-- Player report 2026-12-23: spell tooltips showed only the name. SetSpellBookItem's result only says
-- whether to keep refreshing (SpellButton_OnEnter, build 18414); the tooltip is filled either way.
function T.card_tooltip_keeps_the_spell_text(load)
  local a = boot(load)
  local B, tip = a.Book, a.G.GameTooltip
  local filled, replaced = nil, false
  tip.SetOwner = function() end
  tip.SetSpellBookItem = function(_, index, book) filled = { index, book } return nil end
  tip.SetText = function() replaced = true end
  click(a, B.toggle)
  B.CardEnter(B.cards[1])
  assert(filled and filled[1] == 3 and filled[2] == "spell", "spell tooltip not asked for")
  assert(not replaced, "spell tooltip overwritten with the bare name")
  assert(B.cards[1].UpdateTooltip == nil, "refresh kept without a cooldown")
end

return T
