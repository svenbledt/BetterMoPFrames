-- Addon minimap buttons dressed like DragonUI's (modules/minimap.lua BuildAddonIconLayout, ShowAddonIconLayout,
-- UnskinAddonButton; MIT, (c) NeticSoul): stock border hidden, backing disk and icon inset under a ring.
-- Addon buttons wear DragonUI's thin border_buttons ring (Blizzard art via pretty_minimap); the collector
-- toggle keeps DragonflightUI's gold minimap-trackingborder, cut to the ring itself.
local _, ns = ...

local Rings = { skinned = {} }
ns.MinimapRings = Rings

local RING = "Minimap\\minimap-trackingborder"
local BUTTON_RING = "Minimap\\border_buttons.tga"
local RING_COORDS = { 4 / 64, 36 / 64, 3 / 64, 35 / 64 }
local DECORATION = { "Border", "Background", "AlphaMask" }
-- Round backing disks stay, laid under the icon: WIM tints its disk and prints the unread count on it.
local DISC = { "background", "alphamask" }
-- DragonUI's collector size (NormalizeSkinned: 21 button, 25 ring). A square icon inset 2 keeps its corners
-- under the ring's band; DragonUI's edge-to-edge stateful icons stuck out of it.
local SIDE, INSET = 21, 2
Rings.SIDE, Rings.RING_SIZE, Rings.BUTTON_RING_SIZE = SIDE, 25, 23

-- Saved looks live here, keyed weakly, rather than as fields on other addons' textures.
local saved = setmetatable({}, { __mode = "k" })
local applying = false

local function on()
  return ns.MinimapUI.border ~= nil and ns.MinimapUI:Active() and ns.UF:Get("minimap", "options.buttonRing")
end

local function isTexture(region)
  return region ~= nil and region:GetObjectType() == "Texture"
end

-- The client may hand paths back in any case, so the words match lower-cased.
local function decoration(region)
  local path = tostring(region:GetTexture() or ""):lower()
  for _, word in ipairs(DECORATION) do
    if path:find(word:lower(), 1, true) then return true end
  end
  return false
end

local function disc(region)
  local path = tostring(region:GetTexture() or ""):lower()
  for _, word in ipairs(DISC) do
    if path:find(word, 1, true) then return true end
  end
  return false
end

-- LibDBIcon and WIM name their icon: then every other texture is backing art and hides.
local function namedIcon(button)
  local icon = rawget(button, "icon")
  return isTexture(icon) and icon:GetParent() == button and icon or nil
end

local function snapshot(region)
  local points = {}
  for i = 1, region:GetNumPoints() do points[i] = { region:GetPoint(i) } end
  local w, h = region:GetSize()
  saved[region] = { points = points, w = w, h = h, layer = region:GetDrawLayer(), alpha = region:GetAlpha(),
    coords = { region:GetTexCoord() } }
end

local function crop(region)
  local s = saved[region]
  if s and s.stateful and #s.coords > 0 then
    region:SetTexCoord(unpack(s.coords))
  else
    region:SetTexCoord(0.1, 0.9, 0.1, 0.9)
  end
end

-- LibDBIcon re-crops its icon on every press and drag; a skinned icon gets our crop back.
local function guardCrop(region)
  hooksecurefunc(region, "SetTexCoord", function(self)
    local s = saved[self]
    if applying or not (s and s.active) then return end
    applying = true
    crop(self)
    applying = false
  end)
end

function Rings.Ring(frame)
  local ring = frame:CreateTexture(nil, "OVERLAY")
  ring:SetTexture(ns.UF.Media(RING))
  ring:SetTexCoord(unpack(RING_COORDS))
  ring:SetPoint("CENTER", frame, "CENTER", 0, 0)
  ring:SetSize(Rings.RING_SIZE, Rings.RING_SIZE)
  return ring
end

local function build(button)
  local normal, pushed, hover = button:GetNormalTexture(), button:GetPushedTexture(), button:GetHighlightTexture()
  local stateful = isTexture(normal) and isTexture(pushed) and normal:GetTexture() and pushed:GetTexture() and true
    or false
  local state = { stateful = stateful, icons = {}, highlights = {}, decorations = {}, primary = {}, extra = {},
    discs = {} }
  local w, h = button:GetSize()
  state.w, state.h = w, h
  local taken = {}
  local named = namedIcon(button)
  local function adopt(region, list)
    if taken[region] then return end
    taken[region] = true
    snapshot(region)
    saved[region].stateful = stateful
    list[#list + 1] = region
  end
  for _, region in ipairs({ button:GetRegions() }) do
    if isTexture(region) then
      if region == hover or region:GetDrawLayer() == "HIGHLIGHT" then
        adopt(region, state.highlights)
      elseif disc(region) then
        adopt(region, state.discs)
      elseif decoration(region) or (named and region ~= named) then
        taken[region] = true
        state.decorations[#state.decorations + 1] = { region = region, alpha = region:GetAlpha() }
      else
        adopt(region, state.icons)
      end
    end
  end
  if isTexture(normal) then adopt(normal, state.icons) end
  if isTexture(pushed) then adopt(pushed, state.icons) end
  if isTexture(hover) then adopt(hover, state.highlights) end
  if named then
    state.primary = { named }
    for _, region in ipairs(state.icons) do
      if region ~= named then state.extra[#state.extra + 1] = region end
    end
  elseif stateful then
    state.primary = { normal, isTexture(pushed) and pushed or nil }
    for _, region in ipairs(state.icons) do
      if region ~= normal and region ~= pushed then state.extra[#state.extra + 1] = region end
    end
  else
    state.primary = state.icons
  end
  for _, region in ipairs(state.primary) do guardCrop(region) end
  state.ring = Rings.Ring(button)
  state.ring:SetTexture(ns.UF.Media(BUTTON_RING))
  state.ring:SetTexCoord(0, 1, 0, 1)
  Rings.skinned[button] = state
  return state
end

function Rings:Skin(button)
  local state = self.skinned[button] or build(button)
  local inset, side = INSET, SIDE
  button:SetSize(side, side)
  for _, d in ipairs(state.decorations) do d.region:SetAlpha(0) end
  for _, region in ipairs(state.extra) do region:SetAlpha(0) end
  applying = true
  for _, region in ipairs(state.primary) do
    saved[region].active = true
    region:SetAlpha(1)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
    region:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
    crop(region)
    region:SetDrawLayer("ARTWORK")
  end
  applying = false
  for _, region in ipairs(state.discs) do
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
    region:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
    region:SetDrawLayer("BACKGROUND")
  end
  for _, region in ipairs(state.highlights) do
    region:ClearAllPoints()
    region:SetAllPoints(button)
  end
  state.ring:SetSize(Rings.BUTTON_RING_SIZE, Rings.BUTTON_RING_SIZE)
  state.ring:Show()
  state.active = true
end

local function put(region)
  local s = saved[region]
  region:ClearAllPoints()
  if #s.points > 0 then
    for _, p in ipairs(s.points) do region:SetPoint(unpack(p)) end
  else
    region:SetAllPoints(region:GetParent())
  end
  if s.w then region:SetSize(s.w, s.h) end
end

function Rings:Unskin(button)
  local state = self.skinned[button]
  if not (state and state.active) then return end
  state.active = false
  button:SetSize(state.w, state.h)
  for _, d in ipairs(state.decorations) do d.region:SetAlpha(d.alpha) end
  applying = true
  for _, region in ipairs(state.icons) do
    local s = saved[region]
    s.active = false
    region:SetAlpha(s.alpha)
    if #s.coords > 0 then region:SetTexCoord(unpack(s.coords)) else region:SetTexCoord(0, 1, 0, 1) end
    if s.layer then region:SetDrawLayer(s.layer) end
    put(region)
  end
  applying = false
  for _, region in ipairs(state.highlights) do put(region) end
  for _, region in ipairs(state.discs) do
    put(region)
    if saved[region].layer then region:SetDrawLayer(saved[region].layer) end
  end
  state.ring:Hide()
end

function Rings:Refresh()
  if on() then
    for _, button in ipairs(ns.MinimapCollector:Launchers()) do self:Skin(button) end
  else
    for button in pairs(self.skinned) do self:Unskin(button) end
  end
end

hooksecurefunc(ns.MinimapCollector, "Refresh", function() Rings:Refresh() end)
