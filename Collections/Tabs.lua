-- ns.RetailTabs: retail's bottom tab art on any CharacterFrameTabButtonTemplate tab (5.4.8 names its regions
-- $parentLeft/Middle/Right and their *Disabled selected twins). DragonUI's modules/characterpanel/tabs.lua
-- (MIT, (c) NeticSoul): its uiframetabs cells, overhangs and widths. Restore puts the stock art back.
local _, ns = ...

local Tabs = {}
ns.RetailTabs = Tabs

local SHEET = ns.UF.Media("Windows\\uiframetabs")
local TAB_H, CAP, ACTIVE_L, ACTIVE_R, TEXT_PAD, MIN_W = 32, 5, 4, 6, 30, 62
local CAPS = {
  { key = "Left", w = 35, h = 36, tc = { 0.015625, 0.5625, 0.816406, 0.957031 }, p = "TOPLEFT", x = -CAP },
  { key = "Right", w = 37, h = 36, tc = { 0.015625, 0.59375, 0.667969, 0.808594 }, p = "TOPRIGHT", x = CAP },
  { key = "LeftDisabled", w = 35, h = 42, tc = { 0.015625, 0.5625, 0.496094, 0.660156 }, p = "TOPLEFT", x = -ACTIVE_L },
  { key = "RightDisabled", w = 37, h = 42, tc = { 0.015625, 0.59375, 0.324219, 0.488281 }, p = "TOPRIGHT", x = ACTIVE_R },
}
local MIDDLES = {
  { key = "Middle", cap = "", h = 36, tc = { 0, 0.015625, 0.175781, 0.316406 } },
  { key = "MiddleDisabled", cap = "Disabled", h = 42, tc = { 0, 0.015625, 0.00390625, 0.16796875 } },
}
-- The hover glow is the inactive art again, additive, cut to its solid 30 rows (the last six are a shadow).
local GLOW_H, GLOW_ALPHA = 30, 0.4
local GLOW_CAPS = {
  { key = "Left", w = 35, tc = { 0.015625, 0.5625, 0.816406, 0.933594 }, p = "TOPLEFT", x = -CAP },
  { key = "Right", w = 37, tc = { 0.015625, 0.59375, 0.667969, 0.785156 }, p = "TOPRIGHT", x = CAP },
}
local GLOW_MIDDLE = { 0, 0.015625, 0.175781, 0.292969 }
local PARTS = { "Left", "Right", "LeftDisabled", "RightDisabled", "Middle", "MiddleDisabled" }

local saved = setmetatable({}, { __mode = "k" })
local glows = setmetatable({}, { __mode = "k" })

local function points(region)
  local out = {}
  for i = 1, region:GetNumPoints() do out[i] = { region:GetPoint(i) } end
  return out
end

local function load(region, list)
  region:ClearAllPoints()
  for _, p in ipairs(list) do region:SetPoint(unpack(p)) end
end

local function region(tab, key) return _G[tab:GetName() .. key] end

function Tabs.IsSkinned(tab) return saved[tab] ~= nil end

local function glowPiece(tab, tc)
  local t = tab:CreateTexture(nil, "HIGHLIGHT")
  t:SetTexture(SHEET)
  t:SetTexCoord(unpack(tc))
  t:SetHeight(GLOW_H)
  t:SetBlendMode("ADD")
  return t
end

local function buildGlow(tab)
  local set = {}
  for i, c in ipairs(GLOW_CAPS) do
    set[i] = glowPiece(tab, c.tc)
    set[i]:SetWidth(c.w)
    set[i]:SetPoint(c.p, tab, c.p, c.x, 0)
  end
  local middle = glowPiece(tab, GLOW_MIDDLE)
  middle:SetHorizTile(true)
  middle:SetPoint("TOPLEFT", set[1], "TOPRIGHT")
  middle:SetPoint("TOPRIGHT", set[2], "TOPLEFT")
  set[3] = middle
  return set
end

-- Selected art is 42 tall against 36, both hung from the top, so the label drops with it (DragonUI's numbers).
local function sync(tab)
  local active = region(tab, "MiddleDisabled")
  local selected = active and active:IsShown()
  local text = region(tab, "Text")
  if text then
    text:ClearAllPoints()
    text:SetPoint("CENTER", tab, "CENTER", -2, selected and -7 or 0)
  end
  for _, t in ipairs(glows[tab] or {}) do t:SetAlpha(selected and 0 or GLOW_ALPHA) end
  local owner = tab:GetParent()
  if owner then tab:SetFrameLevel(owner:GetFrameLevel() + (selected and 4 or 1)) end
end

local function resize(tab)
  local text = region(tab, "Text")
  if not text then return end
  text:SetWidth(0)
  tab:SetWidth(math.floor(math.max(MIN_W, text:GetStringWidth() + TEXT_PAD) + 0.5))
  tab:SetHeight(TAB_H)
  sync(tab)
end

-- PanelTemplates re-size and re-select every tab; only skinned ones are put back to retail's numbers.
local hooked
local function hook()
  if hooked then return end
  hooked = true
  hooksecurefunc("PanelTemplates_TabResize", function(tab) if saved[tab] then resize(tab) end end)
  hooksecurefunc("PanelTemplates_SelectTab", function(tab) if saved[tab] then sync(tab) end end)
  hooksecurefunc("PanelTemplates_DeselectTab", function(tab) if saved[tab] then sync(tab) end end)
end

function Tabs.Skin(tab)
  if not tab or saved[tab] then return end
  hook()
  local s = { width = tab:GetWidth(), height = tab:GetHeight(), parts = {} }
  for _, key in ipairs(PARTS) do
    local r = region(tab, key)
    if r then
      s.parts[key] = { r, r:GetTexture(), { r:GetTexCoord() }, r:GetWidth(), r:GetHeight(), points(r) }
    end
  end
  local text = region(tab, "Text")
  if text then s.text = points(text) end
  saved[tab] = s
  for _, c in ipairs(CAPS) do
    local r = region(tab, c.key)
    if r then
      r:ClearAllPoints()
      r:SetTexture(SHEET)
      r:SetTexCoord(unpack(c.tc))
      r:SetSize(c.w, c.h)
      r:SetPoint(c.p, tab, c.p, c.x, 0)
    end
  end
  for _, m in ipairs(MIDDLES) do
    local r, left, right = region(tab, m.key), region(tab, "Left" .. m.cap), region(tab, "Right" .. m.cap)
    if r and left and right then
      r:ClearAllPoints()
      r:SetTexture(SHEET)
      r:SetTexCoord(unpack(m.tc))
      r:SetHorizTile(true)
      r:SetHeight(m.h)
      r:SetPoint("TOPLEFT", left, "TOPRIGHT")
      r:SetPoint("TOPRIGHT", right, "TOPLEFT")
    end
  end
  -- The template's own highlight is a blue rectangle sized for the stock tab.
  local stock = tab:GetHighlightTexture()
  if stock then
    s.stock, s.stockAlpha = stock, stock:GetAlpha()
    stock:SetAlpha(0)
  end
  glows[tab] = glows[tab] or buildGlow(tab)
  for _, t in ipairs(glows[tab]) do t:Show() end
  resize(tab)
end

function Tabs.Restore(tab)
  local s = tab and saved[tab]
  if not s then return end
  saved[tab] = nil
  for _, p in pairs(s.parts) do
    local r, tex, tc, w, h, pts = unpack(p)
    r:SetTexture(tex)
    if #tc > 0 then r:SetTexCoord(unpack(tc)) else r:SetTexCoord(0, 1, 0, 1) end
    r:SetHorizTile(false)
    r:SetSize(w, h)
    load(r, pts)
  end
  if s.stock then s.stock:SetAlpha(s.stockAlpha) end
  for _, t in ipairs(glows[tab] or {}) do t:Hide() end
  local text = region(tab, "Text")
  if text and s.text then load(text, s.text) end
  tab:SetSize(s.width, s.height)
end

-- Retail hangs the strip off the window's bottom edge, 1 px apart; Blizzard overlapped them by 16.
function Tabs.Chain(tabs, owner, x, y)
  local prev
  for _, tab in ipairs(tabs) do
    if tab:IsShown() then
      tab:ClearAllPoints()
      if prev then tab:SetPoint("TOPLEFT", prev, "TOPRIGHT", 1, 0) else tab:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", x or 11, y or 2) end
      prev = tab
    end
  end
end


-- A window's whole strip: skinned and chained, re-chained after each named Blizzard re-layout and whenever a tab
-- shows or hides (Mail's trial tab, Talents' pet tab). Detach puts the stock art and anchors back.
local strips = setmetatable({}, { __mode = "k" })

function Tabs.Attach(owner, list, after)
  local s = strips[owner]
  if not s then
    s = { anchors = {}, hooked = {}, watched = {} }
    strips[owner] = s
  end
  s.list, s.on = list, true
  local function rechain()
    if s.on then Tabs.Chain(s.list, owner) end
  end
  for _, tab in ipairs(list) do
    if not saved[tab] then s.anchors[tab] = points(tab) end
    Tabs.Skin(tab)
    if not s.watched[tab] then
      s.watched[tab] = true
      tab:HookScript("OnShow", rechain)
      tab:HookScript("OnHide", rechain)
    end
  end
  Tabs.Chain(list, owner)
  for _, name in ipairs(after or {}) do
    if not s.hooked[name] and _G[name] then
      s.hooked[name] = true
      hooksecurefunc(name, rechain)
    end
  end
end

function Tabs.Detach(owner)
  local s = strips[owner]
  if not (s and s.on) then return end
  s.on = false
  for _, tab in ipairs(s.list) do
    Tabs.Restore(tab)
    if s.anchors[tab] then load(tab, s.anchors[tab]) end
  end
end
