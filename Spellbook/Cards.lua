local _, ns = ...

-- SpellButton1..12 drawn as DragonUI's spell cards (modules/spellbook/book_slots.lua, MIT, (c) NeticSoul).
-- The buttons are protected: textures added, stock art hidden by alpha; points, scripts and fields stay Blizzard's.
local SpellbookUI = ns.SpellbookUI
local Cards = {}
SpellbookUI.Cards = Cards

local NUM_BUTTONS = 12
-- DragonUI measures its art on a 48 px well holding a 41 px icon; Blizzard's icon fills its 37 px button.
local ICON = 37
local WELL = ICON * 48 / 41
local GROW, PAD, K = WELL / 40, (WELL - ICON) / 2, WELL / 48
local SHAPES = {
  learned = { ring = "spellbook-item-iconframe", -11, 1, 1, -7 },
  future = { ring = "spellbook-item-iconframe-inactive", -10, 1, 2, -5 },
}
local SQUARE = SHAPES.learned
local OFF_SPEC = { 0.38, 0.34, 0.3 }
local PLATE_REST, PLATE_HOVER = 0.25, 1

local cards, bound, placed = {}, nil, nil
local ACTION_SLOTS = 120
local driver, glowClock = nil, 0

local function onWell(tex, button, shape)
  tex:ClearAllPoints()
  tex:SetPoint("TOPLEFT", button, "TOPLEFT", -PAD + shape[1] * GROW, PAD + shape[2] * GROW)
  tex:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", PAD + shape[3] * GROW, -PAD + shape[4] * GROW)
end

local function art(button, layer, sub, atlas)
  local t = button:CreateTexture(nil, layer)
  t:SetDrawLayer(layer, sub)
  if atlas then SpellbookUI.SetAtlas(t, atlas) end
  t:Hide()
  return t
end

local function stockParts(button)
  local name = button:GetName()
  return { button.EmptySlot, button.TextBackground, button.TextBackground2, _G[name .. "SlotFrame"],
    button.UnlearnedFrame, button.TrainFrame, button.TrainTextBackground, button.TrainBook, button.IconTextureBg,
    button:GetHighlightTexture() }
end

local function build(button)
  local card = { button = button }
  card.plate = art(button, "BACKGROUND", 1, "spellbook-item-backplate")
  card.plate:SetSize(256 * K, 64 * K)
  card.plate:SetPoint("CENTER", button, "LEFT", -PAD + 216 * K / 2 + 5 * K, -5 * K)
  card.halo = art(button, "BORDER", 0, "spellbook-item-needtrainer-shadow")
  card.halo:SetSize(56 * GROW, 56 * GROW)
  card.halo:SetPoint("CENTER", button, "CENTER", 0, 0)
  card.scroll = art(button, "BORDER", 1, "spellbook-item-needtrainer-iconframe-backplate")
  onWell(card.scroll, button, SQUARE)
  card.ring = art(button, "OVERLAY", -2)
  card.hover = art(button, "HIGHLIGHT", 0, "spellbook-item-iconframe-hover")
  card.hover:SetBlendMode("ADD")
  card.hover:SetAlpha(0.35)
  onWell(card.hover, button, SQUARE)
  card.glow = art(button, "OVERLAY", 3, "spellbook-item-unassigned-glow")
  card.glow:SetBlendMode("ADD")
  card.glow:SetPoint("TOPLEFT", button, "TOPLEFT", -PAD - 4 * GROW, PAD + 3 * GROW)
  card.glow:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", PAD + 3 * GROW, -PAD - 3 * GROW)
  cards[button] = card
  return card
end

local function hideCard(card)
  card.state = nil
  for _, key in ipairs({ "plate", "halo", "scroll", "ring", "hover", "glow" }) do card[key]:Hide() end
end

local function conceal(card, on)
  for _, r in ipairs(stockParts(card.button)) do
    if on then SpellbookUI.Conceal(r) else SpellbookUI.Reveal(r) end
  end
  card.concealed = on
end

-- What Blizzard's SpellButton_UpdateButton just showed: no icon, the trainer frame, the unlearned look, or a spell.
local function stateOf(button)
  if not _G[button:GetName() .. "IconTexture"]:IsShown() then return nil end
  if button.TrainFrame:IsShown() then return "trainer" end
  if button.UnlearnedFrame:IsShown() or button.IconTextureBg:IsShown() then return "future" end
  return "learned"
end

local function offSpec(button)
  return SpellBookFrame.bookType == BOOKTYPE_SPELL and (button.offSpecID or 0) ~= 0
end

-- Spells on a bar, for both books: DragonUI's ScanActionBars (book_bars.lua) without ranks -----------------------

local FAMILIES = { "CAST", "USE", "CASTRANDOM", "USERANDOM", "CASTSEQUENCE" }
local LISTED = { CASTRANDOM = true, USERANDOM = true, CASTSEQUENCE = true }

local function castVerbs()
  local verbs = {}
  for _, family in ipairs(FAMILIES) do
    local n = 1
    while _G["SLASH_" .. family .. n] do
      verbs[_G["SLASH_" .. family .. n]:lower()] = family
      n = n + 1
    end
  end
  return verbs
end

local function noteTyped(text)
  local name = text:match("^[%s!]*(.-)%s*%(.-%)%s*$") or text:match("^[%s!]*(.-)%s*$")
  if name ~= "" then bound[name:lower()] = true end
end

-- Every spell a macro can cast, not only the one its conditions pick right now.
local function noteMacro(id, verbs)
  local shown = GetMacroSpell(id)
  if shown then bound[shown:lower()] = true end
  local _, _, body = GetMacroInfo(id)
  for line in (body or ""):gmatch("[^\r\n]+") do
    local word, rest = line:match("^%s*(%S+)%s*(.*)$")
    word = word and word:lower() or ""
    local family = word:sub(1, 5) == "#show" and "CAST" or verbs[word]
    if family then
      rest = rest:gsub("%b[]", "")
      if family == "CASTSEQUENCE" then rest = rest:gsub("reset=%S+", "") end
      for piece in rest:gmatch(LISTED[family] and "[^;,]+" or "[^;]+") do noteTyped(piece) end
    end
  end
end

local function slotKey(slot)
  local kind, id = GetActionInfo(slot)
  return kind and kind .. ":" .. tostring(id) or nil
end

-- Forms, presences and stances count as placed: the stance bar always shows them (owner, 2026-12-24).
local function scanBars()
  bound, placed = {}, {}
  local verbs = castVerbs()
  for slot = 1, ACTION_SLOTS do
    placed[slot] = slotKey(slot)
    local kind, id = GetActionInfo(slot)
    if kind == "spell" and id then
      bound[id] = true
      local name = GetSpellInfo(id)
      if name then bound[name:lower()] = true end
    elseif kind == "macro" and id then
      noteMacro(id, verbs)
    end
  end
  for form = 1, GetNumShapeshiftForms() do
    local _, name = GetShapeshiftFormInfo(form)
    if name then bound[name:lower()] = true end
  end
end

-- By id as well as name: a talent can rename the book's spell while the bar still holds the same id.
function SpellbookUI.IsOnBar(name, id)
  if not bound then scanBars() end
  return bound[name:lower()] == true or (id ~= nil and bound[id] == true)
end

function SpellbookUI.ForgetBars() bound = nil end

local function wantsGlow(card)
  local button = card.button
  if not (SpellbookUI.Option("highlightUnbound") and card.state == "learned") then return false end
  if SpellBookFrame.bookType ~= BOOKTYPE_SPELL or offSpec(button) then return false end
  local slot, slotType = SpellBook_GetSpellBookSlot(button)
  if not slot or slotType ~= "SPELL" or IsPassiveSpell(slot, BOOKTYPE_SPELL) then return false end
  local name = button.SpellName:GetText()
  if not name then return false end
  local _, id = GetSpellBookItemInfo(slot, BOOKTYPE_SPELL)
  return not SpellbookUI.IsOnBar(name, id)
end

-- DragonUI's glowStep: alpha eases 1 -> 0.5 -> 1 once a second.
local function pulse(_, elapsed)
  glowClock = (glowClock + elapsed) % 1
  local u = glowClock < 0.5 and 1 - glowClock / 0.5 or (glowClock - 0.5) / 0.5
  local alpha, any = 1 - 0.5 * u * u, false
  for _, card in pairs(cards) do
    if card.glow:IsShown() then
      card.glow:SetAlpha(alpha)
      any = true
    end
  end
  if not any or not SpellBookFrame:IsVisible() then driver:Hide() end
end

local function paintGlow(card)
  local on = card.state ~= nil and wantsGlow(card)
  SpellbookUI.Show(card.glow, on)
  if on then
    driver = driver or CreateFrame("Frame")
    driver:SetScript("OnUpdate", pulse)
    driver:Show()
  end
end

local function ink(fs, color)
  fs:SetTextColor(color[1], color[2], color[3])
  fs:SetShadowOffset(0, 0)
end

function Cards.Paint(button)
  local card = cards[button]
  if not SpellbookUI.applied then
    if card then
      hideCard(card)
      if card.concealed then conceal(card, false) end
    end
    return
  end
  card = card or build(button)
  if not card.concealed then conceal(card, true) end
  card.state = stateOf(button)
  if not card.state then
    hideCard(card)
    return
  end
  local shape = card.state == "learned" and SHAPES.learned or SHAPES.future
  SpellbookUI.SetAtlas(card.ring, shape.ring)
  onWell(card.ring, button, shape)
  card.ring:Show()
  card.hover:Show()
  card.plate:SetAlpha(PLATE_REST)
  card.plate:Show()
  SpellbookUI.Show(card.halo, card.state == "trainer")
  SpellbookUI.Show(card.scroll, card.state == "trainer")
  local INK = SpellbookUI.INK
  ink(button.SpellName, offSpec(button) and OFF_SPEC or INK)
  ink(button.SpellSubName, INK)
  ink(button.SeeTrainerString, INK)
  paintGlow(card)
end

-- Reads what Blizzard last drew; never runs SpellButton_UpdateButton, whose fields would then be tainted.
function Cards.PaintAll()
  for i = 1, NUM_BUTTONS do
    local button = _G["SpellButton" .. i]
    if button then Cards.Paint(button) end
  end
end

local function repaint(self)
  self:Hide()
  if not SpellbookUI.applied then return end
  for _, card in pairs(cards) do
    if card.state then paintGlow(card) end
  end
end

-- One repaint a frame however many slots changed; a closed book only forgets and scans when next opened.
local function barsChanged()
  SpellbookUI.ForgetBars()
  if not SpellbookUI.Option("highlightUnbound") then return end
  if ns.SpellbookBook then ns.SpellbookBook.Queue("glow") end
  if SpellbookUI.applied and SpellBookFrame:IsShown() then Cards.ticker:Show() end
end

-- A macro's modifier fires the event on every key press, a stance swap for every slot: same content, no work.
local function slotChanged(_, slot)
  if bound then
    local first, last = 1, ACTION_SLOTS
    if slot and slot > 0 then first, last = slot, math.min(slot, ACTION_SLOTS) end
    local moved = false
    for i = first, last do moved = moved or placed[i] ~= slotKey(i) end
    if not moved then return end
  end
  barsChanged()
end

local function enter(button)
  local card = cards[button]
  if card and card.state == "learned" and SpellbookUI.applied then card.plate:SetAlpha(PLATE_HOVER) end
end
local function leave(button)
  local card = cards[button]
  if card then card.plate:SetAlpha(PLATE_REST) end
end

-- Hooked, never set, and out of combat: OnEnter/OnLeave stay Blizzard's handlers and feed no secure path.
local hovered = false
function Cards.HookHover()
  if hovered then return end
  ns.Secure:Run("spellbook:hover", function()
    if hovered then return end
    hovered = true
    for i = 1, NUM_BUTTONS do
      local button = _G["SpellButton" .. i]
      if button then
        button:HookScript("OnEnter", enter)
        button:HookScript("OnLeave", leave)
      end
    end
  end)
end

function Cards.Install()
  local mine = {}
  for i = 1, NUM_BUTTONS do mine[_G["SpellButton" .. i] or false] = true end
  hooksecurefunc("SpellButton_UpdateButton", function(button)
    if mine[button] then Cards.Paint(button) end
  end)
  Cards.ticker = CreateFrame("Frame")
  Cards.ticker:Hide()
  Cards.ticker:SetScript("OnUpdate", repaint)
  ns:RegisterEvent("ACTIONBAR_SLOT_CHANGED", slotChanged)
  ns:RegisterEvent("UPDATE_MACROS", barsChanged)
  ns:RegisterEvent("UPDATE_SHAPESHIFT_FORMS", barsChanged)
end
