-- Professions layout: DragonUI's crafting page (prof_list.lua, prof_details.lua, prof_model.lua; MIT, (c) NeticSoul)
-- drawn over 5.4.8's own TradeSkillFrame widgets instead of DragonUI's own list: the backdrop, retail header and
-- recipe rows on TradeSkillSkill1..8, the details card, the product ring, reagent frames and recipe favourites.
-- Blizzard's rows, scroll frames and Create buttons keep every script; why the window keeps its size and what was
-- left out: docs/2026-12-22-professions-layout.md.
local _, ns = ...

local P = ns.ProfessionsUI
local Art = ns.ProfessionsArt
local Layout = {}
P.layout = Layout

local stash = Art.Stash()
local show = Art.Show

function Layout.On()
  return P:Active() and P.Opt("layout") and true or false
end

-- Favourites: 5.4.8 has none, so they are kept per character and profession, by recipe name, as in DragonUI.
local function favorites(create)
  local line = GetTradeSkillLine()
  if not line or IsTradeSkillLinked() then return nil end
  local realm, me = GetRealmName() or "", UnitName("player") or ""
  local root = ns.db.recipeFavorites
  if not create then
    local set = root and root[realm] and root[realm][me]
    return set and set[line]
  end
  root = root or {}
  ns.db.recipeFavorites = root
  root[realm] = root[realm] or {}
  root[realm][me] = root[realm][me] or {}
  root[realm][me][line] = root[realm][me][line] or {}
  return root[realm][me][line]
end

function Layout.IsFavorite(name)
  local set = name and favorites(false)
  return set ~= nil and set[name] == true
end

function Layout.SetFavorite(name, on)
  local set = name and favorites(true)
  if not set then return end
  set[name] = on and true or nil
  Layout.Update()
end

local function isRecipe(kind) return kind ~= nil and kind ~= "header" and kind ~= "subheader" end

-- Backdrop --------------------------------------------------------------------------------------------------

-- bg-crafting cut to the window's inner 334 x 401, so the art keeps its proportions instead of being squeezed.
local INNER_W, INNER_H = 334, 401

local function stockGround()
  local list = {
    TradeSkillFrameBg, TradeSkillFrameInset, TradeSkillHorizontalBarLeft, TradeSkillExpandTabLeft,
    TradeSkillExpandTabMiddle, TradeSkillExpandTabRight, TradeSkillDetailScrollFrameTop,
    TradeSkillDetailScrollFrameBottom, TradeSkillHighlight,
  }
  for _, owner in ipairs({ TradeSkillListScrollFrame, TradeSkillDetailScrollChildFrame }) do
    for _, region in ipairs({ owner:GetRegions() }) do
      if region:GetObjectType() == "Texture" then list[#list + 1] = region end
    end
  end
  -- The divider's unnamed right half (UI-ClassTrainer-HorizontalBar) beside TradeSkillHorizontalBarLeft.
  for _, region in ipairs({ TradeSkillFrame:GetRegions() }) do
    local file = region:GetObjectType() == "Texture" and region:GetTexture()
    if type(file) == "string" and file:find("HorizontalBar", 1, true) then list[#list + 1] = region end
  end
  return list
end

local function buildBackdrop()
  local bg = TradeSkillFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
  bg:SetPoint("TOPLEFT", TradeSkillFrame, "TOPLEFT", 2, -21)
  bg:SetPoint("BOTTOMRIGHT", TradeSkillFrame, "BOTTOMRIGHT", -2, 2)
  Art.SetClipped(bg, "bg-crafting", 570 * INNER_W / INNER_H, 570)
  Layout.backdrop = bg
end

-- Rows ------------------------------------------------------------------------------------------------------

local SKILL_UP = { optimal = "skill-high", medium = "skill-medium", easy = "skill-low" }
local rowState = setmetatable({}, { __mode = "k" })
local onRowClick

local function overlay(b, layer, name)
  local t = b:CreateTexture(nil, layer)
  Art.Set(t, name)
  t:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
  t:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
  return t
end

function Layout.Row(b)
  local s = rowState[b]
  if s then return s end
  s = {}
  s.header = Art.ThreeSlice(b, "BACKGROUND", "header", 8)
  s.headerHover = Art.ThreeSlice(b, "HIGHLIGHT", "header", 8)
  for _, t in ipairs(s.headerHover) do
    t:SetBlendMode("ADD")
    t:SetAlpha(0.4)
  end
  s.toggle = b:CreateTexture(nil, "ARTWORK")
  s.toggle:SetPoint("CENTER", b, "RIGHT", -12, 0)
  s.pip = b:CreateTexture(nil, "ARTWORK")
  s.pip:SetPoint("LEFT", b, "LEFT", 5, 0)
  s.selected = overlay(b, "BACKGROUND", "recipe-active")
  s.hover = overlay(b, "HIGHLIGHT", "recipe-hover")
  s.hover:SetAlpha(0.5)
  s.star = b:CreateTexture(nil, "ARTWORK")
  Art.Set(s.star, "favorite")
  s.star:SetSize(14, 13)
  s.star:SetPoint("RIGHT", b, "RIGHT", -30, 0)
  b:HookScript("OnClick", onRowClick)
  rowState[b] = s
  return s
end

-- Right-click (unmodified) favourites a recipe; Blizzard's handler ignores that button, so nothing else happens.
onRowClick = function(b, button)
  if button ~= "RightButton" or not Layout.On() or IsModifiedClick() then return end
  local name, kind = GetTradeSkillInfo(b:GetID())
  if isRecipe(kind) and not IsTradeSkillLinked() then Layout.SetFavorite(name, not Layout.IsFavorite(name)) end
end

local function styleRow(b, on, selectedIndex)
  local s = Layout.Row(b)
  local name, kind, _, expanded = GetTradeSkillInfo(b:GetID())
  local header = on and name ~= nil and not isRecipe(kind)
  local recipe = on and name ~= nil and isRecipe(kind)
  for _, t in ipairs(s.header) do show(t, header) end
  for _, t in ipairs(s.headerHover) do show(t, header) end
  if header then Art.Set(s.toggle, expanded and "header-minus" or "header-plus", true) end
  show(s.toggle, header)
  local up = recipe and SKILL_UP[kind]
  if up then Art.Set(s.pip, up, true) end
  show(s.pip, up)
  show(s.hover, recipe)
  show(s.selected, recipe and b:GetID() == selectedIndex)
  show(s.star, recipe and Layout.IsFavorite(name))
  if on then
    stash.Conceal(b:GetNormalTexture())
    stash.Conceal(b:GetHighlightTexture())
  end
end

local function rowButtons()
  local list = {}
  for i = 1, TRADE_SKILLS_DISPLAYED or 8 do
    local b = _G["TradeSkillSkill" .. i]
    if b then list[#list + 1] = b end
  end
  return list
end

-- Details card ----------------------------------------------------------------------------------------------

local OUTPUT_RINGS = { [0] = "ring-gray", [2] = "ring-green", [3] = "ring-blue", [4] = "ring-purple", [5] = "ring-orange" }
local SLOT_FRAMES = { [2] = "slot-frame-green", [3] = "slot-frame-blue", [4] = "slot-frame-epic", [5] = "slot-frame-legendary" }
-- 5.4.8 icons carry a grey bevel that would show as a second border inside the frame.
local ICON_CROP = 0.08

local function buildCard()
  local detail = TradeSkillDetailScrollFrame
  local w, h = detail:GetWidth(), detail:GetHeight()
  local base = detail:CreateTexture(nil, "BACKGROUND", nil, 1)
  base:SetAllPoints(detail)
  Art.SetClipped(base, "card-base", w, h)
  Layout.card = { base }
  for _, piece in ipairs(Art.NineSlice(detail, detail, "BORDER", "insideframe", 53, 24)) do
    Layout.card[#Layout.card + 1] = piece
  end

  local icon = TradeSkillSkillIcon
  Layout.round = icon:CreateTexture(nil, "BACKGROUND")
  Layout.round:SetPoint("CENTER", icon, "CENTER", 0, 0)
  Layout.ring = icon:CreateTexture(nil, "BORDER")
  Layout.ring:SetPoint("CENTER", icon, "CENTER", 0, 0)

  Layout.slots = {}
  for i = 1, MAX_TRADE_SKILL_REAGENTS or 8 do
    local reagent = _G["TradeSkillReagent" .. i]
    Layout.slots[i] = reagent and reagent:CreateTexture(nil, "BORDER")
  end

  local star = CreateFrame("Button", nil, TradeSkillDetailScrollChildFrame)
  star:SetSize(20, 18)
  star.normal = star:CreateTexture(nil, "ARTWORK")
  star.normal:SetAllPoints(star)
  star.lit = star:CreateTexture(nil, "HIGHLIGHT")
  star.lit:SetAllPoints(star)
  star.lit:SetBlendMode("ADD")
  star:SetScript("OnClick", function(self)
    Layout.SetFavorite(self.recipe, not Layout.IsFavorite(self.recipe))
    PlaySound("igMainMenuOptionCheckBoxOn")
  end)
  star:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(Layout.IsFavorite(self.recipe) and "Remove Favorite" or "Set Favorite", 1, 1, 1)
    GameTooltip:Show()
  end)
  star:SetScript("OnLeave", function() GameTooltip:Hide() end)
  star:Hide()
  Layout.star = star
end

local function quality(link, default)
  if not link then return default end
  return select(3, GetItemInfo(link)) or default
end

local function placeSlot(border, icon, q)
  local art = SLOT_FRAMES[q]
  Art.Set(border, art or "square-frame")
  border:ClearAllPoints()
  if art then
    border:SetPoint("TOPLEFT", icon, "TOPLEFT", -1.5, 1.5)
    border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 3.5, -3.5)
  else
    border:SetPoint("TOPLEFT", icon, "TOPLEFT", -6.5, 5.5)
    border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 5.5, -6.5)
  end
end

-- CircularGiantItemButtonMixin: a round icon in Profession-Ring-Frame, or the quality ring of what it makes.
local function styleProduct(on, index)
  local normal = TradeSkillSkillIcon:GetNormalTexture()
  local path = on and normal and normal:GetTexture()
  if path == "" then path = nil end
  if on and normal then stash.Conceal(normal) end
  if path and path ~= Layout.roundPath then SetPortraitToTexture(Layout.round, path) end
  Layout.roundPath = path
  show(Layout.round, path)
  show(Layout.ring, path)
  if not path then return end
  local link = GetTradeSkillItemLink(index)
  -- Forever reads quality 0 when a recipe makes no item (enchants), so those get the grey ring.
  local q = link and link:find("item:", 1, true) and quality(link, 1) or 0
  local ring = OUTPUT_RINGS[q]
  Art.Set(Layout.ring, ring or "ring-frame")
  Layout.ring:SetSize(ring and 47 or 45, ring and 47 or 45)
  Layout.round:SetSize(ring and 30 or 31, ring and 30 or 31)
end

local function styleReagents(on, index)
  for i, border in pairs(Layout.slots) do
    local name = "TradeSkillReagent" .. i
    local icon = _G[name .. "IconTexture"]
    if on then
      stash.Conceal(_G[name .. "NameFrame"])
      icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
      placeSlot(border, icon, quality(index > 0 and GetTradeSkillReagentItemLink(index, i), 1))
    else
      icon:SetTexCoord(0, 1, 0, 1)
    end
    show(border, on)
  end
end

local function styleStar(on, index)
  local star = Layout.star
  local name, kind = GetTradeSkillInfo(index)
  local shown = on and index > 0 and isRecipe(kind) and not IsTradeSkillLinked()
  show(star, shown)
  if not shown then return end
  local fav = Layout.IsFavorite(name)
  star.recipe = name
  Art.Set(star.normal, fav and "favorite" or "favorite-off")
  Art.Set(star.lit, fav and "favorite" or "favorite-off")
  star.lit:SetAlpha(fav and 0.2 or 0.4)
  local label = TradeSkillSkillName
  star:ClearAllPoints()
  star:SetPoint("LEFT", label, "LEFT", math.min(label:GetStringWidth(), label:GetWidth()) + 4, 1)
end

-- Lifecycle -------------------------------------------------------------------------------------------------

local function build()
  if Layout.built then return end
  Layout.built = true
  buildBackdrop()
  buildCard()
end

function Layout.Update()
  if not P.installed then return end
  local on = Layout.On()
  if on then build() end
  if not Layout.built then return end
  local index = GetTradeSkillSelectionIndex() or 0
  for _, b in ipairs(rowButtons()) do styleRow(b, on, index) end
  styleProduct(on, index)
  styleReagents(on, index)
  styleStar(on, index)
end

function Layout.Refresh()
  if not P.installed then return end
  local on = Layout.On()
  if on then
    build()
    for _, region in ipairs(stockGround()) do stash.Conceal(region) end
  else
    stash.RevealAll()
  end
  if Layout.built then
    show(Layout.backdrop, on)
    for _, t in ipairs(Layout.card) do show(t, on) end
  end
  for _, b in ipairs(rowButtons()) do
    if on then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") else b:RegisterForClicks("LeftButtonUp") end
  end
  Layout.Update()
end

P.AddPart(Layout)
