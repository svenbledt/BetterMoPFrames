-- Retail's NavBarTemplate over the map: World > Continent > Zone > Floor, each crumb zooming the map out
-- to it and its arrow listing the places one level down. DragonUI's modules/worldmap/navbar.lua (MIT,
-- (c) NeticSoul) on 5.4.8's map calls (WorldMapFrame.lua build 18414 drives its dropdowns with the same ones).
local _, ns = ...

local UI = ns.WorldMapUI
local Nav = { crumbs = {} }
UI.nav = Nav

local BAR_H, BAR_X, BAR_Y, BAR_RIGHT = 34, 60, -24, -186
local CONTENT_X, CRUMB_H = 3, 24
local TEXT_PAD_HOME, TEXT_PAD = 12, 26
local HOME_PAD, PLAIN_PAD, ARROW_PAD = 25, 34, 56
local WIDTH_BUFFER, OVERFLOW_W, ENDCAP_W, BANNER_W = 20, 44, 21, 128

local NAV, TILE, SQUARE = ns.UF.Media("WorldMap\\navbar"), ns.UF.Media("WorldMap\\navbar-tile"),
  ns.UF.Media("WorldMap\\squarebuttons")
-- DragonUI utils/atlas.lua: { file, width, height, left, right, top, bottom }.
local ATLAS = {
  buttonTile = { TILE, 128, 30, 0, 1, 0.06250000, 0.12109375 },
  barTile = { TILE, 128, 34, 0, 1, 0.18750000, 0.25390625 },
  overlayTile = { TILE, 128, 34, 0, 1, 0.25781250, 0.32421875 },
  endcap = { NAV, 21, 30, 0.88867188, 0.92968750, 0.29687500, 0.53125000 },
  overflowUp = { NAV, 44, 30, 0.54296875, 0.62890625, 0.75781250, 0.99218750 },
  overflowDown = { NAV, 44, 30, 0.45312500, 0.53906250, 0.75781250, 0.99218750 },
  home = { NAV, 128, 30, 0.45312500, 0.70312500, 0.00781250, 0.24218750 },
  selected = { NAV, 128, 34, 0.00195313, 0.25195313, 0.37500000, 0.64062500 },
  hover = { NAV, 128, 34, 0.00195313, 0.25195313, 0.65625000, 0.92187500 },
  arrow = { SQUARE, 12, 12, 0.45312500, 0.64062500, 0.20312500, 0.01562500 },
}

local function set(tex, key, useSize, tile)
  local e = ATLAS[key]
  tex:SetTexture(e[1])
  tex:SetTexCoord(e[4], e[5], e[6], e[7])
  if tile then tex:SetHorizTile(true) end
  if useSize then tex:SetSize(e[2], e[3]) end
end

local function continents() return { GetMapContinents() } end
local function zones(c)
  if not c or c <= 0 then return {} end
  return { GetMapZones(c) }
end

local function floorLabel(index)
  local mapName = strupper(GetMapInfo() or "")
  local floor = DungeonUsesTerrainMap() and index - 1 or index
  return _G["DUNGEON_FLOOR_" .. mapName .. floor] or format(FLOOR_NUMBER, index)
end

local function continentList()
  local out = {}
  for i, name in ipairs(continents()) do out[#out + 1] = { text = name, func = function() SetMapZoom(i) end } end
  return out
end

local function zoneList(c)
  local out = {}
  for i, name in ipairs(zones(c)) do out[#out + 1] = { text = name, func = function() SetMapZoom(c, i) end } end
  return out
end

local function floorList()
  local out = {}
  for i = 1, GetNumDungeonMapLevels() do
    out[#out + 1] = { text = floorLabel(i), func = function() SetDungeonMapLevel(i) end,
      checked = i == GetCurrentMapDungeonLevel() }
  end
  return out
end

function Nav:Trail()
  local trail = { { name = "World", onClick = function() SetMapZoom(WORLDMAP_WORLD_ID) end, list = continentList } }
  local c, z = GetCurrentMapContinent(), GetCurrentMapZone()
  local cName = c > 0 and continents()[c]
  if cName then
    trail[#trail + 1] = { name = cName, onClick = function() SetMapZoom(c) end, list = function() return zoneList(c) end }
    local zName = z > 0 and zones(c)[z]
    if zName then trail[#trail + 1] = { name = zName, onClick = function() SetMapZoom(c, z) end } end
  elseif GetNumDungeonMapLevels() > 0 or IsInInstance() then
    trail[#trail + 1] = { name = GetRealZoneText() }
  end
  if GetNumDungeonMapLevels() > 1 then
    trail[#trail + 1] = { name = floorLabel(GetCurrentMapDungeonLevel()), list = floorList }
  end
  return trail
end

function Nav:Entries(index)
  local entry = self:Trail()[index]
  return entry and entry.list and entry.list() or {}
end

-- A plain list under the arrow; not UIDropDownMenu, whose shared state an addon would taint for the map's own menus.
local menu
local function openMenu(anchor, entries)
  if not menu then
    menu = CreateFrame("Frame", "BetterMoPFramesWorldMapNavMenu", UIParent)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
    menu:SetBackdropColor(0, 0, 0, 0.9)
    menu:EnableMouse(true)
    menu.rows = {}
    tinsert(UISpecialFrames, "BetterMoPFramesWorldMapNavMenu")
  end
  if menu:IsShown() and menu.anchor == anchor then
    menu:Hide()
    return
  end
  local width = 80
  for i, entry in ipairs(entries) do
    local row = menu.rows[i]
    if not row then
      row = CreateFrame("Button", nil, menu)
      row:SetHeight(16)
      row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      row.text:SetPoint("LEFT", row, "LEFT", 4, 0)
      row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
      row:SetScript("OnClick", function(self)
        menu:Hide()
        if self.func then self.func() end
      end)
      menu.rows[i] = row
    end
    row.func = entry.func
    row.text:SetText(entry.text)
    if entry.checked then row.text:SetTextColor(1, 0.82, 0) else row.text:SetTextColor(1, 1, 1) end
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", menu, "TOPLEFT", 8, -8 - (i - 1) * 16)
    row:SetPoint("RIGHT", menu, "RIGHT", -8, 0)
    row:Show()
    width = math.max(width, row.text:GetStringWidth() + 24)
  end
  for i = #entries + 1, #menu.rows do menu.rows[i]:Hide() end
  menu.anchor = anchor
  menu:SetSize(width, #entries * 16 + 16)
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, 0)
  menu:Show()
end
Nav.OpenMenu = openMenu

local function crumbWidth(isHome, hasArrow, textWidth)
  local pad = isHome and HOME_PAD or PLAIN_PAD
  if hasArrow then pad = pad + ARROW_PAD - PLAIN_PAD end
  return textWidth + pad
end

local function cropBanner(tex, width)
  width = math.min(width, BANNER_W)
  local e = ATLAS.home
  tex:SetTexCoord(e[5] - (e[5] - e[4]) * (width / BANNER_W), e[5], e[6], e[7])
  tex:SetWidth(width)
end

local function newArrow(bar)
  local arrow = CreateFrame("Button", nil, bar)
  arrow:SetSize(27, 31)
  arrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
  arrow.glyph = arrow:CreateTexture(nil, "OVERLAY")
  set(arrow.glyph, "arrow", true)
  arrow.glyph:SetPoint("CENTER", arrow, "CENTER", 0, -1)
  arrow:SetScript("OnClick", function(self)
    if self.list then openMenu(self, self.list()) end
  end)
  return arrow
end

local function crumb(index)
  local c = Nav.crumbs[index]
  if c then return c end
  c = CreateFrame("Button", nil, Nav.bar)
  c:SetHeight(CRUMB_H)
  c.isHome = index == 1
  c.bg = c:CreateTexture(nil, "BACKGROUND")
  c.bg:SetHeight(30)
  c.selected = c:CreateTexture(nil, "ARTWORK", nil, 0)
  set(c.selected, "selected")
  c.selected:SetPoint("TOPLEFT", c, "TOPLEFT", -2, 4)
  c.selected:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, -4)
  c.hover = c:CreateTexture(nil, "ARTWORK", nil, 1)
  set(c.hover, "hover")
  c.hover:SetPoint("TOPLEFT", c, "TOPLEFT", -2, 4)
  c.hover:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 0, -4)
  c.hover:SetBlendMode("ADD")
  c.hover:Hide()
  c.endcap = c:CreateTexture(nil, "ARTWORK", nil, 2)
  set(c.endcap, "endcap", true)
  c.endcap:SetPoint("LEFT", c, "RIGHT", 0, 0)
  c.text = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  c.text:SetPoint("LEFT", c, "LEFT", c.isHome and TEXT_PAD_HOME or TEXT_PAD, 0)
  c:SetScript("OnEnter", function(self)
    self.text:SetTextColor(1, 1, 0.6)
    self.hover:Show()
  end)
  c:SetScript("OnLeave", function(self)
    if self.isLast then self.text:SetTextColor(1, 1, 1) else self.text:SetTextColor(1, 0.82, 0) end
    self.hover:Hide()
  end)
  c:SetScript("OnClick", function(self)
    PlaySound("igMainMenuOptionCheckBoxOn")
    if self.onClick then self.onClick() end
  end)
  c.arrow = newArrow(Nav.bar)
  Nav.crumbs[index] = c
  return c
end

local function overflow()
  if Nav.overflow then return Nav.overflow end
  local b = CreateFrame("Button", nil, Nav.bar)
  b:SetSize(OVERFLOW_W, 30)
  b:SetNormalTexture(NAV)
  set(b:GetNormalTexture(), "overflowUp")
  b:SetPushedTexture(NAV)
  set(b:GetPushedTexture(), "overflowDown")
  -- The art is a 22 px body plus its own end cap: the button starts past the home banner's end cap, and the
  -- strip under that cap gets the crumbs' tile, as each crumb's own tile runs under the cap before it.
  b.under = b:CreateTexture(nil, "BACKGROUND")
  set(b.under, "buttonTile", false, true)
  b.under:SetSize(ENDCAP_W + 2, 30)
  b.under:SetPoint("RIGHT", b, "LEFT", 2, 0)
  b:SetScript("OnClick", function(self)
    local list = {}
    for _, e in ipairs(self.hidden) do list[#list + 1] = { text = e.name, func = e.onClick } end
    openMenu(self, list)
  end)
  Nav.overflow = b
  return b
end

local function place(index, entry, previous, level, isLast)
  local c = Nav.crumbs[index]
  c.isLast, c.onClick = isLast, entry.onClick
  c:SetFrameLevel(level)
  c:ClearAllPoints()
  if previous then c:SetPoint("LEFT", previous, "RIGHT", 0, 0) else c:SetPoint("LEFT", Nav.bar, "LEFT", CONTENT_X, 0) end
  c:SetWidth(c.width)
  c.bg:ClearAllPoints()
  if c.isHome then
    set(c.bg, "home")
    c.bg:SetPoint("RIGHT", c, "RIGHT", ENDCAP_W, 0)
    cropBanner(c.bg, c.width + ENDCAP_W + 1)
    c.endcap:Hide()
  else
    set(c.bg, "buttonTile", false, true)
    c.bg:SetSize(c.width, 30)
    c.bg:SetPoint("CENTER", c, "CENTER", 0, 0)
    c.endcap:Show()
  end
  if isLast and not c.isHome then c.selected:Show() else c.selected:Hide() end
  if isLast then c.text:SetTextColor(1, 1, 1) else c.text:SetTextColor(1, 0.82, 0) end
  c.arrow.list = entry.list
  if entry.list then
    c.arrow:ClearAllPoints()
    c.arrow:SetPoint("RIGHT", c, "RIGHT", -6, 1)
    c.arrow:SetFrameLevel(level + 1)
    c.arrow:Show()
  else
    c.arrow:Hide()
  end
  c:Show()
  return c
end

local function hide(c)
  c:Hide()
  c.arrow:Hide()
end

-- Home and the current crumb never fold; the middle ones fold deepest-first into the overflow button.
function Nav:Refresh()
  local bar = self.bar
  if not (bar and bar:IsShown()) then return end
  local entries = self:Trail()
  local width = bar:GetWidth()
  if width <= 0 then width = 400 end
  local available = width - WIDTH_BUFFER
  local total = 0
  for i, e in ipairs(entries) do
    local c = crumb(i)
    c.text:SetText(e.name)
    c.width = crumbWidth(i == 1, e.list ~= nil, c.text:GetStringWidth())
    total = total + c.width
  end
  local first = #entries
  local budget = available - self.crumbs[1].width - (total > available and OVERFLOW_W + ENDCAP_W or 0)
  local run = 0
  for i = #entries, 2, -1 do
    run = run + self.crumbs[i].width
    if run > budget then break end
    first = i
  end
  first = math.max(first, 2)
  local folded = first > 2 and first <= #entries
  local level = bar:GetFrameLevel() + 3 + #entries
  local previous = place(1, entries[1], nil, level, #entries == 1)
  if folded then
    local o = overflow()
    o.hidden = {}
    for i = 2, first - 1 do o.hidden[#o.hidden + 1] = entries[i] end
    level = level - 1
    o:SetFrameLevel(level)
    o:ClearAllPoints()
    o:SetPoint("LEFT", previous, "RIGHT", ENDCAP_W, 0)
    o:Show()
    previous = o
  elseif self.overflow then
    self.overflow:Hide()
  end
  for i = math.max(first, 2), #entries do
    level = level - 1
    previous = place(i, entries[i], previous, level, i == #entries)
  end
  for i = 2, #self.crumbs do
    if i < first or i > #entries then hide(self.crumbs[i]) end
  end
end

local function build(ui)
  local bar = CreateFrame("Frame", "BetterMoPFramesWorldMapNavBar", ui.border)
  bar:SetHeight(BAR_H)
  bar:SetFrameLevel(ui.border:GetFrameLevel() + 3)
  bar:SetPoint("TOPLEFT", ui.border, "TOPLEFT", BAR_X, BAR_Y)
  bar:SetPoint("TOPRIGHT", ui.border, "TOPRIGHT", BAR_RIGHT, BAR_Y)
  bar.bg = bar:CreateTexture(nil, "BACKGROUND")
  set(bar.bg, "barTile", false, true)
  bar.bg:SetAllPoints(bar)
  local rim = CreateFrame("Frame", nil, bar)
  rim:SetFrameLevel(bar:GetFrameLevel() + 30)
  rim:EnableMouse(false)
  rim:SetAllPoints(bar)
  bar.sheen = rim:CreateTexture(nil, "OVERLAY")
  set(bar.sheen, "overlayTile", false, true)
  bar.sheen:SetAllPoints(bar)
  ns.Chrome.ApplyLayout(rim, "InsetFrameTemplate")
  bar:SetScript("OnShow", function() Nav:Refresh() end)
  bar:SetScript("OnSizeChanged", function() Nav:Refresh() end)
  Nav.bar = bar
  hooksecurefunc("WorldMapFrame_Update", function() Nav:Refresh() end)
end

local function restyle(ui)
  if not Nav.bar then return end
  if UI.Opt("navbar") and UI.IsWindowed() then
    Nav.bar:Show()
    Nav:Refresh()
  else
    Nav.bar:Hide()
    if menu then menu:Hide() end
  end
end

UI:AddPart({ Build = build, Restyle = restyle, Layout = restyle })
