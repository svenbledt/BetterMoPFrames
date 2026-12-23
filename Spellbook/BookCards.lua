-- Ported from DragonUI (NeticSoul, MIT): modules/spellbook/book_slots.lua, book_bars.lua (cards, headers, glow).
-- Cards are plain frames that draw; the secure slot over a card's icon casts and drags (BookSecure.lua).
local _, ns = ...
local Book = ns.SpellbookBook
local SpellbookUI = ns.SpellbookUI

local GRID = Book.GRID
local TEXT_LEFT, TEXT_RIGHT = GRID.iconButton + 10, 4
local TEXT_W = GRID.cardW - TEXT_LEFT - TEXT_RIGHT
-- Icon art offsets below are measured on a 40-unit icon button and grow with it.
local GROW = GRID.iconButton / 40
local SQUARE = { -11, 1, 1, -7 }
local INACTIVE = { -10, 1, 2, -5 }

local cards, headers = {}, {}
Book.cards = cards

function Book.InkLabel(parent, layer, fontObject, size)
  local ink = parent:CreateFontString(nil, layer, fontObject)
  ink:SetFont((_G[fontObject]:GetFont()), size)
  ink:SetTextColor(Book.INK[1], Book.INK[2], Book.INK[3])
  ink:SetShadowColor(0, 0, 0, 0)
  ink:SetShadowOffset(0, 0)
  ink:SetJustifyH("LEFT")
  return ink
end

local function onWell(piece, well, shape)
  piece:ClearAllPoints()
  piece:SetPoint("TOPLEFT", well, "TOPLEFT", shape[1] * GROW, shape[2] * GROW)
  piece:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", shape[3] * GROW, shape[4] * GROW)
end

-- Spell indices shift when the book changes in combat; until the rebuild a card checks its slot by name.
local function holds(entry)
  return GetSpellBookItemName(entry.index, entry.book) == entry.name
end

-- Animation: one driver, running only while something pulses -------------------------------------------------------

local animator
local tracks = {}

function Book.Animate(name, step)
  tracks[name] = step
  if animator then animator:Show() end
end

local function animate(self, elapsed)
  for name, step in pairs(tracks) do
    if not step(elapsed) then tracks[name] = nil end
  end
  if not next(tracks) then self:Hide() end
end

-- DragonUI's glowStep: alpha eases 1 -> 0.5 -> 1 once a second; autocast corners pulse with it.
local glowClock = 0
local function glowStep(elapsed)
  glowClock = (glowClock + elapsed) % 1
  local u = glowClock < 0.5 and 1 - glowClock / 0.5 or (glowClock - 0.5) / 0.5
  local alpha, any = 1 - 0.5 * u * u, false
  for _, card in ipairs(cards) do
    if card:IsShown() then
      if card.glow:IsShown() then card.glow:SetAlpha(alpha) any = true end
      if card.autocasting then card.corners:SetAlpha(alpha) any = true end
    end
  end
  return any
end

-- Action bars ----------------------------------------------------------------------------------------------------

local bound

-- Action slots 1-120 by spell name, as DragonUI's ScanActionBars; macros count by the spell they show.
function Book.ScanActionBars()
  bound = {}
  for slot = 1, 120 do
    local kind, id = GetActionInfo(slot)
    local name
    if kind == "spell" and id then
      name = GetSpellInfo(id)
    elseif kind == "macro" and id then
      name = GetMacroSpell(id)
    end
    if name then bound[name:lower()] = true end
  end
end

function Book.IsBound(name)
  if not bound then Book.ScanActionBars() end
  return bound[name:lower()] == true
end

function Book.ForgetBars() bound = nil end

-- Cards ----------------------------------------------------------------------------------------------------------

local function buildCard(slot)
  local card = CreateFrame("Button", nil, Book.root)
  card:SetSize(GRID.cardW, GRID.cardH)
  card:SetFrameLevel(Book.Level("content"))
  card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  card:Hide()
  local well = CreateFrame("Frame", nil, card)
  well:SetSize(GRID.iconButton, GRID.iconButton)
  well:SetPoint("LEFT", card, "LEFT", 0, 0)
  card.well = well
  card.plate = Book.Sheet(card, "BACKGROUND", "spellbook-item-backplate")
  card.plate:SetSize(256, 64)
  card.plate:SetPoint("CENTER", card, "CENTER", 5, -5)
  card.halo = Book.Sheet(card, "BORDER", "spellbook-item-needtrainer-shadow")
  card.halo:SetSize(56 * GROW, 56 * GROW)
  card.halo:SetPoint("CENTER", well, "CENTER", 0, 0)
  card.icon = card:CreateTexture(nil, "OVERLAY")
  card.icon:SetSize(GRID.iconSize, GRID.iconSize)
  card.icon:SetPoint("CENTER", well, "CENTER", 0, 0)
  card.name = Book.InkLabel(card, "OVERLAY", "GameFontHighlightLarge", 16)
  card.name:SetWidth(TEXT_W)
  card.name:SetPoint("TOPLEFT", well, "TOPRIGHT", 10, -1)
  card.sub = Book.InkLabel(card, "OVERLAY", "GameFontNormalSmall", 13)
  card.sub:SetWidth(TEXT_W)
  card.sub:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -2)
  card.sweep = CreateFrame("Cooldown", nil, card)
  card.sweep:SetFrameLevel(Book.Level("cardSweep"))
  card.sweep:SetPoint("TOPLEFT", card.icon, "TOPLEFT", 2 * GROW, -2 * GROW)
  card.sweep:SetPoint("BOTTOMRIGHT", card.icon, "BOTTOMRIGHT", -2 * GROW, 2 * GROW)
  local rings = CreateFrame("Frame", nil, card)
  rings:SetFrameLevel(Book.Level("cardRing"))
  rings:SetAllPoints(card)
  card.ring = rings:CreateTexture(nil, "ARTWORK")
  card.corners = Book.Sheet(rings, "OVERLAY", "spellbook-item-petautocast-corners")
  card.corners:SetPoint("TOPLEFT", card.icon, "TOPLEFT", 0, -1.5 * GROW)
  card.corners:SetPoint("BOTTOMRIGHT", card.icon, "BOTTOMRIGHT", -1.5 * GROW, 1 * GROW)
  local shine = CreateFrame("Frame", nil, card)
  shine:SetFrameLevel(Book.Level("cardGlow"))
  shine:SetAllPoints(card)
  card.glow = Book.Sheet(shine, "ARTWORK", "spellbook-item-unassigned-glow")
  card.glow:SetPoint("TOPLEFT", well, "TOPLEFT", -4 * GROW, 3 * GROW)
  card.glow:SetPoint("BOTTOMRIGHT", well, "BOTTOMRIGHT", 3 * GROW, -3 * GROW)
  card.glow:SetBlendMode("ADD")
  card.hover = Book.Sheet(shine, "OVERLAY", "spellbook-item-iconframe-hover")
  card.hover:SetBlendMode("ADD")
  onWell(card.hover, well, SQUARE)
  card:SetScript("OnEnter", function(self) Book.CardEnter(self) end)
  card:SetScript("OnLeave", function(self) Book.CardLeave(self) end)
  card:SetScript("OnClick", function(self) Book.CardClick(self) end)
  cards[slot] = card
  return card
end

local function paintHover(card)
  local live = card.entry ~= nil and not card.entry.unlearned
  card.plate:SetAlpha(live and card.over and 1 or 0.25)
  local level = 0
  if live and (card.selected or card.pressed) then
    level = 0.65
  elseif live and card.over then
    level = 0.35
  end
  card.hover:SetAlpha(level)
end

function Book.SetCardPointer(card, over, pressed)
  card.over, card.pressed = over, pressed
  paintHover(card)
end

-- Passives keep the square frame: DragonUI's round ring is NewEra talent art, not Blizzard's.
local function paintIcon(card, path)
  if not path then return end
  card.icon:SetTexture(path)
  card.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

local function subtitle(entry)
  if entry.unlearned then
    return entry.level and SPELLBOOK_AVAILABLE_AT:format(entry.level) or entry.sub
  end
  if entry.sub == "" and entry.passive then return SPELL_PASSIVE end
  return entry.sub
end

local function paintStates(card, jobs)
  local entry = card.entry
  if entry.unlearned then return end
  local fresh = holds(entry)
  if jobs.cooldown and fresh then
    local start, duration, enable = GetSpellCooldown(entry.index, entry.book)
    CooldownFrame_SetTimer(card.sweep, start or 0, duration or 0, enable or 0)
    local shade = enable == 0 and 0.4 or 1
    card.icon:SetVertexColor(shade, shade, shade)
  end
  if jobs.icons and fresh then paintIcon(card, GetSpellBookItemTexture(entry.index, entry.book)) end
  if jobs.selection then
    card.selected = fresh and IsSelectedSpellBookItem(entry.index, entry.book) and true or false
    paintHover(card)
  end
  if jobs.autocast and entry.book == BOOKTYPE_PET and fresh then
    local allowed, enabled = GetSpellAutocast(entry.index, entry.book)
    card.autocasting = enabled and true or false
    SpellbookUI.Show(card.corners, allowed and true or false)
    card.corners:SetAlpha(1)
    if enabled then Book.Animate("glow", glowStep) end
  end
  if jobs.glow then
    local lonely = Book.Option("highlightUnbound") and entry.book == BOOKTYPE_SPELL and entry.action == "spell"
      and not Book.IsBound(entry.name)
    SpellbookUI.Show(card.glow, lonely and true or false)
    if lonely then Book.Animate("glow", glowStep) end
  end
end

local EVERYTHING = { cooldown = true, icons = true, selection = true, autocast = true, glow = true }

function Book.PaintCard(card, entry)
  card.entry = entry
  local grey = entry.unlearned
  SpellbookUI.SetAtlas(card.ring, grey and "spellbook-item-iconframe-inactive" or "spellbook-item-iconframe")
  onWell(card.ring, card.well, grey and INACTIVE or SQUARE)
  card.halo:Hide()
  paintIcon(card, entry.icon)
  card.icon:SetVertexColor(1, 1, 1)
  card.icon:SetDesaturated(grey and true or false)
  local alpha = grey and 0.6 or 1
  card.icon:SetAlpha(alpha)
  card.name:SetAlpha(alpha)
  card.sub:SetAlpha(alpha)
  card.name:SetText(entry.name)
  card.sub:SetText(subtitle(entry))
  card.sweep:Hide()
  card.corners:Hide()
  card.glow:Hide()
  card.autocasting, card.selected = false, false
  paintStates(card, EVERYTHING)
  paintHover(card)
end

function Book.RefreshVisible(jobs)
  if jobs.glow then Book.ForgetBars() end
  for _, card in ipairs(cards) do
    if card:IsShown() and card.entry then paintStates(card, jobs) end
  end
end

-- Headers --------------------------------------------------------------------------------------------------------

local function buildHeader()
  local header = CreateFrame("Frame", nil, Book.root)
  header:SetSize(GRID.viewW, GRID.headerH)
  -- A header's plate reaches up over the previous row, so headers sit a level below the cards.
  header:SetFrameLevel(Book.Level("header"))
  local plate = Book.Sheet(header, "BACKGROUND", "spellbook-list-backplate")
  plate:SetSize(416, 106)
  plate:SetPoint("LEFT", header, "LEFT", -85, 10)
  plate:SetAlpha(0.65)
  local rule = Book.Sheet(header, "BORDER", "spellbook-divider")
  rule:SetHeight(11)
  rule:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", -32, 0)
  rule:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -60, 0)
  header.title = Book.InkLabel(header, "ARTWORK", "GameFontNormalHuge", 24)
  header.title:SetPoint("TOPLEFT", header, "TOPLEFT", -8, 0)
  header.title:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -60, 0)
  header.title:SetJustifyV("MIDDLE")
  headers[#headers + 1] = header
  return header
end

-- Built up front: they are children of the protected root, so none is created mid-fight.
function Book.BuildCards()
  animator = CreateFrame("Frame", nil, Book.root)
  animator:Hide()
  animator:SetScript("OnUpdate", animate)
  for slot = 1, Book.SLOTS do buildCard(slot) end
  for _ = 1, 4 do buildHeader() end
end

function Book.DrawSpread(cat, page)
  local model = Book.models[cat]
  local spread = model and model.spreads[page]
  local root = Book.root
  for slot, card in ipairs(cards) do
    local cell = spread and spread.cards[slot]
    if cell then
      card:ClearAllPoints()
      card:SetPoint("TOPLEFT", root, "TOPLEFT", cell.x, cell.y)
      Book.PaintCard(card, cell.entry)
      card:Show()
    else
      card:Hide()
      card.entry, card.over, card.pressed = nil, false, false
    end
  end
  for number, banner in ipairs(headers) do
    local item = spread and spread.headers[number]
    if item then
      banner:ClearAllPoints()
      banner:SetPoint("TOPLEFT", root, "TOPLEFT", item.x, item.y)
      banner.title:SetText(item.title)
      banner:Show()
    else
      banner:Hide()
    end
  end
end

-- Paging swaps the spell under a pointer that has not moved; hover and tooltip follow the new card.
function Book.RefreshHover()
  for _, card in ipairs(cards) do
    if card:IsShown() and card.over then
      if card.entry then Book.CardEnter(card) else Book.CardLeave(card) end
    end
  end
end

-- Tooltips and clicks --------------------------------------------------------------------------------------------

function Book.CardEnter(card)
  local entry = card.entry
  if not entry then return end
  Book.SetCardPointer(card, true, card.pressed)
  GameTooltip:SetOwner(card, "ANCHOR_RIGHT")
  if holds(entry) then
    -- The result only asks for refreshes (cooldowns), as in SpellButton_OnEnter; the tooltip is filled either way.
    card.UpdateTooltip = GameTooltip:SetSpellBookItem(entry.index, entry.book) and Book.CardEnter or nil
  else
    GameTooltip:SetText(entry.name)
    card.UpdateTooltip = nil
  end
  GameTooltip:Show()
end

function Book.CardLeave(card)
  Book.SetCardPointer(card, false, false)
  if GameTooltip:IsOwned(card) then GameTooltip:Hide() end
end

-- SpellButton_OnModifiedClick's chat link, out of a fresh slot only.
function Book.InsertLink(entry)
  if not holds(entry) then return end
  local link, tradeLink = GetSpellLink(entry.index, entry.book)
  ChatEdit_InsertLink(tradeLink or link or entry.name)
end

function Book.CardClick(card)
  if card.entry and IsModifiedClick("CHATLINK") then Book.InsertLink(card.entry) end
end

local function seatCard(seat) return cards[seat:GetID()] end

-- The slot's "modifiers" give chat-link and pickup clicks no secure action; they land here instead.
function Book.SlotPostClick(seat)
  local card = seatCard(seat)
  if card and card.entry and IsModifiedClick("CHATLINK") then
    Book.InsertLink(card.entry)
  elseif card and IsModifiedClick("PICKUPACTION") then
    Book.SlotDragged(seat)
  end
  Book.Queue("selection")
end

function Book.SlotEnter(seat)
  local card = seatCard(seat)
  if card and card:IsShown() then Book.CardEnter(card) end
end

function Book.SlotLeave(seat)
  local card = seatCard(seat)
  if card then Book.CardLeave(card) end
end

function Book.SlotPress(seat)
  local card = seatCard(seat)
  if card and card.entry then Book.SetCardPointer(card, card.over, true) end
end

function Book.SlotRelease(seat)
  local card = seatCard(seat)
  if card and card.entry then Book.SetCardPointer(card, card.over, false) end
end

-- Out of combat the pickup is Blizzard's own SpellButton_OnDrag call; in combat the secure snippet picks up.
function Book.SlotDragged(seat)
  local card = seatCard(seat)
  local entry = card and card.entry
  if not entry or entry.unlearned or entry.passive or Book.Locked() or GetCursorInfo() then return end
  if holds(entry) then PickupSpellBookItem(entry.index, entry.book) end
end
