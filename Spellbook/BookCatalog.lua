-- Ported from DragonUI (NeticSoul, MIT): modules/spellbook/book_core.lua, book_catalog.lua, book_layout.lua.
-- DragonUI's own spellbook window for 5.4.8: General / Class (current spec) / Pet, search, filters, 3 x 9 cards a
-- page. Read through 5.4.8's spellbook API (GetSpellBookItemInfo, FUTURESPELL, FLYOUT); no ranks, no trainer table.
-- Rulings and what is left out: docs/2026-12-23-spellbook-book.md.
local _, ns = ...
local SpellbookUI = ns.SpellbookUI

local Book = { CLASS = 1, GENERAL = 2, PET = 3, PROFESSION = 4, CATEGORIES = 4, SLOTS = 54 }
ns.SpellbookBook = Book
Book.models, Book.dirty, Book.labels = {}, {}, {}

function Book.Option(key) return SpellbookUI.Option(key) end

-- The General switch (SpellbookUI) and "Use the DragonUI book"; off, Blizzard's book is exactly as before.
function Book.Enabled()
  return SpellbookUI.ready == true and SpellbookUI:Active() and Book.Option("book") == true
end

function Book.Locked() return InCombatLockdown() end

function Book.RefuseInCombat()
  if not Book.Locked() then return false end
  UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, 1, 0.1, 0.1, 1)
  return true
end

function Book.IsOpen()
  return Book.root ~= nil and Book.root:IsShown() and true or false
end

-- Search ----------------------------------------------------------------------------------------------------------

-- string.lower folds ASCII only; Latin-1 and Cyrillic capitals are lowered here by their bytes.
local TWO_BYTE_LOWER = { ["\208\129"] = "\209\145" }
for byte = 128, 158 do
  if byte ~= 151 then TWO_BYTE_LOWER["\195" .. string.char(byte)] = "\195" .. string.char(byte + 32) end
end
for byte = 144, 159 do TWO_BYTE_LOWER["\208" .. string.char(byte)] = "\208" .. string.char(byte + 32) end
for byte = 160, 175 do TWO_BYTE_LOWER["\208" .. string.char(byte)] = "\209" .. string.char(byte - 32) end

function Book.FoldCase(text)
  local folded = text:gsub("[\195\208][\128-\191]", TWO_BYTE_LOWER)
  return folded:lower()
end

function Book.NormalizeQuery(text)
  if text == nil or text == "" then return nil end
  return Book.FoldCase(text)
end

-- Plain find: "(", "[" and "%" are typed text, never pattern syntax.
function Book.NameMatches(name, query)
  if query == nil then return true end
  return name ~= nil and Book.FoldCase(name):find(query, 1, true) ~= nil
end

function Book.Filters()
  return { query = Book.query, hidePassives = Book.Option("hidePassives") == true,
    hideUnlearned = Book.Option("hideUnlearned") == true }
end

local function kept(entry, filters)
  if filters.hidePassives and entry.passive then return false end
  if filters.hideUnlearned and entry.unlearned then return false end
  return Book.NameMatches(entry.name, filters.query)
end

-- The game's book (SpellBookFrame.lua, build 18414) ---------------------------------------------------------------

-- Player spells cast by id; pet abilities by name, as DragonUI (their book ids are pet action ids, not spells).
function Book.ReadSlot(index, book)
  local kind, id = GetSpellBookItemInfo(index, book)
  local name, sub = GetSpellBookItemName(index, book)
  local icon = GetSpellBookItemTexture(index, book)
  if not (kind and name and icon) then return nil end
  local entry = { book = book, index = index, kind = kind, id = id, name = name, sub = sub or "", icon = icon,
    passive = IsPassiveSpell(index, book) and true or false }
  if kind == "FUTURESPELL" then
    entry.unlearned, entry.level = true, GetSpellAvailableLevel(index, book)
  elseif kind == "FLYOUT" then
    entry.action, entry.cast = "flyout", id
  elseif not entry.passive then
    entry.action = "spell"
    if book == BOOKTYPE_PET then
      entry.cast = name
      if GetSpellAutocast(index, book) then entry.autocast = SLASH_PET_AUTOCASTTOGGLE1 .. " " .. name end
    else
      entry.cast, entry.drag = id, id
    end
  end
  entry.key = book .. ":" .. kind .. ":" .. tostring(id or name)
  return entry
end

-- Learned first in the game's order, then the spells still to learn (DragonUI's grey cards come last too).
local function readRange(first, count, book, filters)
  local learned, later = {}, {}
  for index = first, first + count - 1 do
    local entry = Book.ReadSlot(index, book)
    if entry and kept(entry, filters) then
      local list = entry.unlearned and later or learned
      list[#list + 1] = entry
    end
  end
  for _, entry in ipairs(later) do learned[#learned + 1] = entry end
  return learned
end

local function tabEntries(tab, filters)
  local _, _, offset, count = GetSpellTabInfo(tab)
  return readRange((offset or 0) + 1, count or 0, BOOKTYPE_SPELL, filters)
end

function Book.PetBook()
  local count = HasPetSpells()
  if count and count > 0 and PetHasSpellbook() then return count end
end

local function generalSections(filters)
  if GetNumSpellTabs() < 1 then return {} end
  local entries = tabEntries(1, filters)
  if #entries == 0 then return {} end
  return { { entries = entries } }
end

-- Off-spec tabs (offSpecID ~= 0) cannot be cast from; guild perk tabs stay in Blizzard's book.
local function classSections(filters)
  local sections = {}
  for tab = 2, GetNumSpellTabs() do
    local title, _, _, _, isGuild, offSpecID = GetSpellTabInfo(tab)
    if not isGuild and (offSpecID or 0) == 0 then
      local entries = tabEntries(tab, filters)
      if #entries > 0 then sections[#sections + 1] = { title = title, entries = entries } end
    end
  end
  return sections
end

local function petSections(filters)
  local count = Book.PetBook()
  if not count then return {} end
  local entries = readRange(1, count, BOOKTYPE_PET, filters)
  if #entries == 0 then return {} end
  return { { title = UnitName("pet"), entries = entries } }
end

-- SpellBook_UpdateProfTab (18414): primary 1 and 2, archaeology, fishing, cooking, first aid, each possibly nil.
local function professionIndices()
  local list, out = { GetProfessions() }, {}
  for slot = 1, 6 do
    if list[slot] then out[#out + 1] = list[slot] end
  end
  return out
end

local function professionSections(filters)
  local sections = {}
  for _, index in ipairs(professionIndices()) do
    local name, _, rank, maxRank, count, offset = GetProfessionInfo(index)
    local entries = readRange((offset or 0) + 1, count or 0, BOOKTYPE_PROFESSION, filters)
    if name and #entries > 0 then
      sections[#sections + 1] = { title = string.format("%s (%d/%d)", name, rank or 0, maxRank or 0),
        entries = entries }
    end
  end
  return sections
end

function Book.CategoryExists(cat)
  if cat == Book.PET then return Book.PetBook() ~= nil end
  if cat == Book.PROFESSION then return #professionIndices() > 0 end
  return true
end

function Book.BuildSections(cat, filters)
  if cat == Book.CLASS then return classSections(filters) end
  if cat == Book.GENERAL then return generalSections(filters) end
  if cat == Book.PROFESSION then return professionSections(filters) end
  return petSections(filters)
end

function Book.CategoryLabel(cat)
  if cat == Book.CLASS then return (UnitClass("player")) end
  if cat == Book.GENERAL then return (GetSpellTabInfo(1)) end
  if cat == Book.PROFESSION then return TRADE_SKILLS end
  local _, token = HasPetSpells()
  return _G["PET_TYPE_" .. tostring(token)] or PET
end

-- Page flow (book_layout.lua) -------------------------------------------------------------------------------------

Book.WIDE_W, Book.NARROW_W, Book.HEIGHT = 1618, 809, 883

local ROWS, COLUMNS = 9, 3
local CARD_W = 650 / 3
local COLUMN_GAP = 15
local COLUMN_STEP, ROW_STEP = CARD_W + COLUMN_GAP, 70
local VIEW_TOP, LEFT_PAGE_X, RIGHT_PAGE_INSET = -148, 85, 730
local HEADER_DROP = 18

Book.GRID = { cardW = CARD_W, columnGap = COLUMN_GAP, cardH = 60, iconButton = 48, iconSize = 41,
  iconDrop = (60 - 48) / 2, viewTop = VIEW_TOP, viewW = 680, viewH = 620, headerH = 51 }

function Book.PageLeft(side, width)
  if side == 1 then return LEFT_PAGE_X end
  return width - RIGHT_PAGE_INSET
end

-- Section headers start a fresh row, take the whole row and drop 18 unless they open a page.
function Book.FlowSections(sections, pagesPerSpread)
  local width = pagesPerSpread == 2 and Book.WIDE_W or Book.NARROW_W
  local spreads = {}
  local page, row, column = 1, 0, 0

  local function locate()
    local number = math.floor((page - 1) / pagesPerSpread) + 1
    local spread = spreads[number]
    if not spread then
      spread = { cards = {}, headers = {} }
      spreads[number] = spread
    end
    return spread, Book.PageLeft((page - 1) % pagesPerSpread + 1, width)
  end

  local function turnWhenFull()
    if row >= ROWS then page, row, column = page + 1, 0, 0 end
  end

  for _, section in ipairs(sections) do
    if #section.entries > 0 then
      if section.title then
        if column > 0 then row, column = row + 1, 0 end
        turnWhenFull()
        -- On the last row the header would sit alone with its cards overleaf.
        if row == ROWS - 1 then page, row = page + 1, 0 end
        local spread, x = locate()
        spread.headers[#spread.headers + 1] = { title = section.title, x = x,
          y = VIEW_TOP - row * ROW_STEP - (row > 0 and HEADER_DROP or 0) }
        row = row + 1
      end
      for _, entry in ipairs(section.entries) do
        turnWhenFull()
        local spread, x = locate()
        spread.cards[#spread.cards + 1] = { entry = entry, x = x + column * COLUMN_STEP, y = VIEW_TOP - row * ROW_STEP }
        if column == COLUMNS - 1 then row, column = row + 1, 0 else column = column + 1 end
      end
    end
  end
  if not spreads[1] then spreads[1] = { cards = {}, headers = {} } end
  return spreads
end

function Book.ClampPage(page, pages)
  return math.max(1, math.min(page or 1, pages))
end

function Book.Wide() return Book.shownWide ~= false end

function Book.BuildModel(cat, filters)
  local spreads = Book.FlowSections(Book.BuildSections(cat, filters), Book.Wide() and 2 or 1)
  local total = 0
  for _, spread in ipairs(spreads) do total = total + #spread.cards end
  return { spreads = spreads, total = total }
end
