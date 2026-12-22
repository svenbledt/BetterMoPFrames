local _, ns = ...

-- 5.4.8's own SpellBookFrame in DragonUI's spellbook look (modules/spellbook/, MIT, (c) NeticSoul): retail chrome,
-- evergreen paper, retail tabs, spell cards. Restyled, not replaced (taint): docs/2026-12-22-spellbook.md.
local SpellbookUI = ns:NewModule("SpellbookUI", { enabled = true })
ns.SpellbookUI = SpellbookUI

local BLOCKERS = { "ElvUI", "Tukui", "Aurora" }
function SpellbookUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function SpellbookUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

-- DragonUI's spellbook settings (database.lua) that have a 5.4.8 meaning; the rest are rulings in the doc.
-- book* and the filters belong to DragonUI's own book (Book*.lua, docs/2026-12-23-spellbook-book.md).
ns.UF:RegisterSkin({ key = "spellbook", module = "SpellbookUI", label = "Spellbook",
  defaults = { options = { scale = 1, highlightUnbound = false, book = true, bookScale = 0.8, onePage = false,
    hidePassives = false, hideUnlearned = false } } })
ns.Settings:Register("spellbook", {
  { key = "options.book", kind = "check", label = "Use the DragonUI book (search, filters, two pages)",
    group = "features", scope = "look" },
  { key = "options.bookScale", kind = "slider", label = "Book scale", min = 0.5, max = 1.2, step = 0.05,
    group = "size", scope = "look" },
  { key = "options.onePage", kind = "check", label = "Book: one page instead of two", group = "features",
    scope = "look" },
  { key = "options.hidePassives", kind = "check", label = "Book: hide passive spells", group = "features",
    scope = "look" },
  { key = "options.hideUnlearned", kind = "check", label = "Book: hide spells not learned yet", group = "features",
    scope = "look" },
  { key = "options.scale", kind = "slider", label = "Blizzard book scale", min = 0.5, max = 1.2, step = 0.05,
    group = "size", scope = "look" },
  { key = "options.highlightUnbound", kind = "check", label = "Glow on spells that sit on no action bar",
    group = "features", scope = "look" },
})
function SpellbookUI.Option(key) return ns.UF:Get("spellbook", "options." .. key) end

local function media(file) return ns.UF.Media("Spellbook\\" .. file) end
local BG, BG_R, ELEMENTS = media("spellbook-background"), media("spellbook-background_r"), media("spellbookelements")
local RIBBON = media("spellbook-ribbon")
local function px(v, size) return v / size end

-- { file, width, height, left, right, top, bottom }: DragonUI's utils/atlas.lua spellbook cells.
local ATLAS = {
  ["spellbook-header-left-half"] = { BG, 807, 58, px(4, 1024), px(811, 1024), px(4, 1024), px(62, 1024) },
  ["spellbook-header-right-half"] = { BG_R, 807, 58, px(43, 1024), px(850, 1024), px(4, 1024), px(62, 1024) },
  ["spellbook-background-evergreen-right"] = { BG, 807, 805, px(4, 1024), px(811, 1024), px(68, 1024), px(873, 1024) },
  ["spellbook-background-evergreen-ribbon"] = { RIBBON, 102, 557, 0, px(102, 128), 0, px(557, 1024) },
  ["spellbook-background-evergreen-left"] = { BG_R, 806, 805, px(156, 1024), px(962, 1024), px(68, 1024), px(873, 1024) },
  ["spellbook-item-backplate"] = { BG_R, 256, 64, px(224, 1024), px(480, 1024), px(880, 1024), px(944, 1024) },
  -- First of the 4 x 2 flipbook frames of spellbook-corner-flipbook-evergreen (600 x 310).
  ["spellbook-corner"] = { ELEMENTS, 150, 155, px(4, 1024), px(154, 1024), px(4, 512), px(159, 512) },
  ["spellbook-item-needtrainer-shadow"] = { ELEMENTS, 270, 270, px(608, 1024), px(878, 1024), px(4, 512), px(274, 512) },
  ["spellbook-item-iconframe"] = { ELEMENTS, 138, 131, px(884, 1024), px(1022, 1024), px(4, 512), px(135, 512) },
  ["spellbook-item-needtrainer-iconframe-backplate"] = { ELEMENTS, 137, 131, px(4, 1024), px(141, 1024), px(320, 512),
    px(451, 512) },
  ["spellbook-item-iconframe-inactive"] = { ELEMENTS, 136, 127, px(148, 1024), px(284, 1024), px(320, 512),
    px(447, 512) },
  ["spellbook-item-iconframe-hover"] = { ELEMENTS, 132, 125, px(288, 1024), px(420, 1024), px(320, 512), px(445, 512) },
  ["spellbook-item-unassigned-glow"] = { ELEMENTS, 127, 127, px(424, 1024), px(551, 1024), px(320, 512), px(447, 512) },
  ["spellbook-divider"] = { BG, 657, 11, px(8, 1024), px(665, 1024), px(880, 1024), px(891, 1024) },
  ["spellbook-list-backplate"] = { BG, 316, 106, px(672, 1024), px(988, 1024), px(880, 1024), px(986, 1024) },
  ["spellbook-corner-flipbook-evergreen"] = { ELEMENTS, 600, 310, px(4, 1024), px(604, 1024), px(4, 512),
    px(314, 512) },
  ["spellbook-item-petautocast-corners"] = { ELEMENTS, 90, 90, px(904, 1024), px(994, 1024), px(320, 512),
    px(410, 512) },
}
SpellbookUI.ATLAS = ATLAS
SpellbookUI.INK = { 0.1804, 0.1059, 0.0588 }

function SpellbookUI.SetAtlas(tex, name)
  local e = assert(ATLAS[name], "no spellbook atlas " .. tostring(name))
  tex:SetTexture(e[1])
  tex:SetTexCoord(e[4], e[5], e[6], e[7])
end

function SpellbookUI.Show(region, on)
  if on then region:Show() else region:Hide() end
end

-- Stock regions are hidden by alpha: Blizzard Show()s them on every update but never sets their alpha.
local concealed = {}
function SpellbookUI.Conceal(region)
  if region and concealed[region] == nil then
    concealed[region] = region:GetAlpha()
    region:SetAlpha(0)
  end
end
function SpellbookUI.Reveal(region)
  if region and concealed[region] ~= nil then
    region:SetAlpha(concealed[region])
    concealed[region] = nil
  end
end

-- Paper ---------------------------------------------------------------------------------------------------------

-- DragonUI's book is 883 px tall with a 21 px band; Blizzard's is 525, so its pieces are drawn at 0.6.
local PAPER_TOP, WOOD_TOP, WOOD_H, RIBBON_W = -58, -24, 35, 61
local paper

local function sheet(f, layer, sub, atlas)
  local t = f:CreateTexture(nil, layer)
  t:SetDrawLayer(layer, sub)
  SpellbookUI.SetAtlas(t, atlas)
  paper[#paper + 1] = t
  return t
end

local function buildPaper(f)
  paper = {}
  local left = sheet(f, "BACKGROUND", 2, "spellbook-background-evergreen-left")
  left:SetPoint("TOPLEFT", f, "TOPLEFT", 2, PAPER_TOP)
  left:SetPoint("BOTTOMRIGHT", f, "BOTTOM", 0, 2)
  local right = sheet(f, "BACKGROUND", 2, "spellbook-background-evergreen-right")
  right:SetPoint("TOPLEFT", f, "TOP", 0, PAPER_TOP)
  right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
  local ribbon = sheet(f, "BORDER", 1, "spellbook-background-evergreen-ribbon")
  ribbon:SetWidth(RIBBON_W)
  ribbon:SetPoint("TOP", f, "TOP", 0, PAPER_TOP)
  ribbon:SetPoint("BOTTOM", f, "BOTTOM", 0, 2)
  local wood = sheet(f, "ARTWORK", 1, "spellbook-header-left-half")
  wood:SetHeight(WOOD_H)
  wood:SetPoint("TOPLEFT", f, "TOPLEFT", 5, WOOD_TOP)
  wood:SetPoint("TOPRIGHT", f, "TOP", 0, WOOD_TOP)
  local woodRight = sheet(f, "ARTWORK", 1, "spellbook-header-right-half")
  woodRight:SetHeight(WOOD_H)
  woodRight:SetPoint("TOPLEFT", f, "TOP", 0, WOOD_TOP)
  woodRight:SetPoint("TOPRIGHT", f, "TOPRIGHT", -5, WOOD_TOP)
  local corner = sheet(f, "ARTWORK", 2, "spellbook-corner")
  corner:SetSize(90, 93)
  corner:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
end

-- The profession tab keeps Blizzard's profession book: its rank bars and icons are laid out on that art.
local function showPaper()
  local on = SpellbookUI.applied and SpellBookFrame.bookType ~= BOOKTYPE_PROFESSION
  if paper then
    for _, t in ipairs(paper) do SpellbookUI.Show(t, on) end
  end
  for _, page in ipairs({ SpellBookPage1, SpellBookPage2 }) do
    if on then SpellbookUI.Conceal(page) else SpellbookUI.Reveal(page) end
  end
end

-- Blizzard greys its pages for an off-spec skill line (SpellBookFrame_UpdateSpells); the paper follows.
local function greyPaper()
  if not (SpellbookUI.applied and paper) then return end
  local tab = _G["SpellBookSkillLineTab" .. tostring(SpellBookFrame.selectedSkillLine)]
  local grey = SpellBookFrame.bookType == BOOKTYPE_SPELL and tab ~= nil and tab.isOffSpec and true or false
  for _, t in ipairs(paper) do t:SetDesaturated(grey) end
end

-- Tabs ----------------------------------------------------------------------------------------------------------

-- DragonflightUI's retail tab cells (Mixin/UI.mixin.lua CharacterFrameTabButtonTemplate, MIT, (c) K. Schneider).
local TABS = ns.UF.Media("Windows\\uiframetabs")
local TAB_ART = {
  Left = { 35, 36, 0.015625, 0.5625, 0.816406, 0.957031, "TOPLEFT", -3 },
  Right = { 37, 36, 0.015625, 0.59375, 0.667969, 0.808594, "TOPRIGHT", 7 },
  Middle = { 1, 36, 0, 0.015625, 0.175781, 0.316406 },
  LeftDisabled = { 35, 42, 0.015625, 0.5625, 0.496094, 0.660156, "TOPLEFT", -1 },
  RightDisabled = { 37, 42, 0.015625, 0.59375, 0.324219, 0.488281, "TOPRIGHT", 8 },
  MiddleDisabled = { 1, 42, 0, 0.015625, 0.00390625, 0.167969 },
}
local SIDES = { { "Left", "Right", "Middle" }, { "LeftDisabled", "RightDisabled", "MiddleDisabled" } }
SpellbookUI.TAB_ART, SpellbookUI.TAB_FILE = TAB_ART, TABS
local NUM_TABS, NUM_SKILL_TABS, TAB_MIN, TAB_PAD = 5, 8, 64, 32
local saved, glows, hooked = {}, {}, {}

local function points(region)
  local out = {}
  for i = 1, region:GetNumPoints() do out[i] = { region:GetPoint(i) } end
  return out
end

local function remember(region)
  if saved[region] then return end
  saved[region] = { texture = region.GetTexture and region:GetTexture(), coords = region.GetTexCoord
    and { region:GetTexCoord() }, width = region:GetWidth(), height = region:GetHeight(), points = points(region) }
end

local function putBack(region)
  local s = saved[region]
  if not s then return end
  saved[region] = nil
  if s.texture then
    region:SetTexture(s.texture)
    if s.coords and #s.coords > 0 then region:SetTexCoord(unpack(s.coords)) else region:SetTexCoord(0, 1, 0, 1) end
  end
  region:SetWidth(s.width)
  region:SetHeight(s.height)
  region:ClearAllPoints()
  for _, p in ipairs(s.points) do region:SetPoint(unpack(p)) end
end

local function cell(tex, spec)
  tex:SetTexture(TABS)
  tex:SetTexCoord(spec[3], spec[4], spec[5], spec[6])
  tex:SetSize(spec[1], spec[2])
end

local function tabPart(tab, part) return _G[tab:GetName() .. part] end

local function skinTab(tab)
  for _, side in ipairs(SIDES) do
    local left, right, middle = tabPart(tab, side[1]), tabPart(tab, side[2]), tabPart(tab, side[3])
    for _, r in ipairs({ left, right, middle }) do remember(r) end
    cell(left, TAB_ART[side[1]])
    left:ClearAllPoints()
    left:SetPoint("TOPLEFT", tab, "TOPLEFT", TAB_ART[side[1]][8], 0)
    cell(right, TAB_ART[side[2]])
    right:ClearAllPoints()
    right:SetPoint("TOPRIGHT", tab, "TOPRIGHT", TAB_ART[side[2]][8], 0)
    cell(middle, TAB_ART[side[3]])
    middle:ClearAllPoints()
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT", 0, 0)
    middle:SetPoint("TOPRIGHT", right, "TOPLEFT", 0, 0)
  end
  SpellbookUI.Conceal(tab:GetHighlightTexture())
  if not glows[tab] then
    local set = {}
    for i, key in ipairs(SIDES[1]) do
      local t = tab:CreateTexture(nil, "HIGHLIGHT")
      cell(t, TAB_ART[key])
      t:SetBlendMode("ADD")
      t:SetAlpha(0.4)
      set[i] = t
    end
    set[1]:SetPoint("TOPLEFT", tab, "TOPLEFT", TAB_ART.Left[8], 0)
    set[2]:SetPoint("TOPRIGHT", tab, "TOPRIGHT", TAB_ART.Right[8], 0)
    set[3]:SetPoint("TOPLEFT", set[1], "TOPRIGHT", 0, 0)
    set[3]:SetPoint("TOPRIGHT", set[2], "TOPLEFT", 0, 0)
    glows[tab] = set
  end
  for _, t in ipairs(glows[tab]) do t:Show() end
end

local function restoreTab(tab)
  for _, side in ipairs(SIDES) do
    for _, part in ipairs(side) do putBack(tabPart(tab, part)) end
  end
  SpellbookUI.Reveal(tab:GetHighlightTexture())
  for _, t in ipairs(glows[tab] or {}) do t:Hide() end
end

-- Blizzard sizes a tab from its Left piece (PanelTemplates_TabResize); the retail sides are wider, so text + 32.
local function sizeTab(tab)
  if not SpellbookUI.applied then return end
  local text = _G[tab:GetName() .. "Text"]
  tab:SetWidth(math.max(TAB_MIN, (text and text:GetStringWidth() or 0) + TAB_PAD))
end

local function tab(i) return _G["SpellBookFrameTabButton" .. i] end

local function skinTabs()
  for i = 1, NUM_TABS do
    local t = tab(i)
    remember(t)
    skinTab(t)
    t:ClearAllPoints()
    if i == 1 then
      t:SetPoint("TOPLEFT", SpellBookFrame, "BOTTOMLEFT", 6, 1)
    else
      t:SetPoint("TOPLEFT", tab(i - 1), "TOPRIGHT", 4, 0)
    end
    if not hooked[t] then
      hooked[t] = true
      t:HookScript("OnShow", sizeTab)
      t:HookScript("OnEvent", sizeTab)
    end
    sizeTab(t)
  end
end

local function restoreTabs()
  for i = 1, NUM_TABS do
    local t = tab(i)
    restoreTab(t)
    local s = saved[t]
    saved[t] = nil
    t:ClearAllPoints()
    for _, p in ipairs(s and s.points or {}) do t:SetPoint(unpack(p)) end
  end
end

-- The side tabs keep Blizzard's buttons; only their parchment backing becomes DragonflightUI's retail cut.
local SKILL_TAB = "interface\\spellbook\\spellbook-skilllinetab"
local sideArt = {}

local function skinSideTabs(on)
  for i = 1, NUM_SKILL_TABS do
    local t = _G["SpellBookSkillLineTab" .. i]
    for _, r in ipairs(t and { t:GetRegions() } or {}) do
      local path = r.GetTexture and r:GetTexture()
      if type(path) == "string" and path:lower():gsub("/", "\\") == SKILL_TAB then sideArt[r] = path end
    end
  end
  for r, path in pairs(sideArt) do r:SetTexture(on and media("spellbook-skilllinetab") or path) end
end

-- Install -------------------------------------------------------------------------------------------------------

local baseScale

local function scaleTo(value)
  ns.Secure:Run("spellbook:scale", function() SpellBookFrame:SetScale(value) end)
end

local function apply()
  local f = SpellBookFrame
  if not SpellbookUI.applied then
    SpellbookUI.applied = true
    baseScale = baseScale or f:GetScale()
    ns.Chrome.Apply(f, "PortraitFrameTemplate", { hide = { "$parentInset", "$parentTopTileStreaks" } })
    if not paper then buildPaper(f) end
    skinTabs()
    skinSideTabs(true)
    SpellbookUI.Cards.HookHover()
  end
  showPaper()
  greyPaper()
  scaleTo(SpellbookUI.Option("scale"))
  SpellbookUI.Cards.PaintAll()
end

local function restore()
  if not SpellbookUI.applied then return end
  SpellbookUI.applied = false
  ns.Chrome.Restore(SpellBookFrame)
  showPaper()
  restoreTabs()
  skinSideTabs(false)
  scaleTo(baseScale or 1)
  SpellbookUI.Cards.PaintAll()
end

function SpellbookUI:Refresh()
  if not self.ready or not SpellBookFrame then return end
  if self:Active() then apply() else restore() end
end

-- Post-hooks only: they run after Blizzard's own (secure) code and never call back into it or write its fields.
local function installHooks()
  hooksecurefunc("SpellBookFrame_Update", function()
    if not SpellbookUI.applied then return end
    showPaper()
    for i = 1, NUM_TABS do sizeTab(tab(i)) end
  end)
  hooksecurefunc("SpellBookFrame_UpdateSpells", greyPaper)
  SpellbookUI.Cards.Install()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if not SpellBookFrame then return end
  SpellbookUI.ready = true
  installHooks()
  SpellbookUI:Refresh()
end)

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "spellbook" then SpellbookUI:Refresh() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() SpellbookUI:Refresh() end)
