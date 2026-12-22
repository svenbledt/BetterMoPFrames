-- Pixel-border frames, ported from BetterBlizzFrames (noPortrait.lua pixel mode, pixelBorderLayout.lua), used with
-- permission: frame art off, flat bars in 1 px black boxes on a dark background, the round portrait kept with a
-- thin ring. Rebuilt on our skins; target and focus mirror the player. docs/2026-12-23-bbf-retail-parity.md
local _, ns = ...

local UF = ns.UF
local FLAT = "Interface\\TargetingFrame\\UI-StatusBar"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local BG_ALPHA = 0.45

-- BBF's group sizes and gaps (pixelBorderLayout.lua GROUPS / DEFAULTS); "$i" is the party slot.
local MAIN = { width = 130, health = 22, power = 8, gap = 1 }
local SMALL = { width = 65, health = 15, power = 7, gap = 3 }
local PARTY = { width = 100, health = 22, power = 8, gap = 4 }
local FRAMES = {
  player = { portrait = "PlayerPortrait", health = "PlayerFrameHealthBar", power = "PlayerFrameManaBar",
    hide = { "PlayerStatusTexture", "PlayerFrameFlash" }, size = MAIN },
  target = { portrait = "TargetFramePortrait", health = "TargetFrameHealthBar", power = "TargetFrameManaBar",
    hide = { "TargetFrameNameBackground", "TargetFrameFlash" }, mirror = true, size = MAIN },
  focus = { portrait = "FocusFramePortrait", health = "FocusFrameHealthBar", power = "FocusFrameManaBar",
    hide = { "FocusFrameNameBackground", "FocusFrameFlash" }, mirror = true, size = MAIN },
  targettarget = { portrait = "TargetFrameToTPortrait", health = "TargetFrameToTHealthBar",
    power = "TargetFrameToTManaBar", hide = {}, size = SMALL },
  focustarget = { portrait = "FocusFrameToTPortrait", health = "FocusFrameToTHealthBar",
    power = "FocusFrameToTManaBar", hide = {}, size = SMALL },
  pet = { portrait = "PetPortrait", health = "PetFrameHealthBar", power = "PetFrameManaBar",
    hide = { "PetFrameFlash" }, size = SMALL },
  party = { portrait = "PartyMemberFrame$iPortrait", health = "PartyMemberFrame$iHealthBar",
    power = "PartyMemberFrame$iManaBar", hide = { "PartyMemberFrame$iFlash" }, size = PARTY },
}
local function named(name, index) return _G[(name:gsub("%$i", tostring(index or "")))] end
local STYLES = { { value = "retail", label = "Retail art" }, { value = "pixel", label = "Pixel border" } }

local boxes, rings = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
UF.PixelBoxes, UF.PixelRings = boxes, rings

local function opt(key, name) return UF:Get(key, "options." .. name) end

function UF.PixelLook(skin)
  return FRAMES[skin.key] ~= nil and opt(skin.key, "style") == "pixel"
end

local function box(bar)
  local b = boxes[bar]
  if b then return b end
  b = CreateFrame("Frame", nil, bar)
  b:SetFrameLevel(bar:GetFrameLevel() + 2)
  b.edges = {}
  for i = 1, 4 do
    local e = b:CreateTexture(nil, "OVERLAY")
    e:SetTexture(0, 0, 0, 1)
    b.edges[i] = e
  end
  b.bg = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
  b.bg:SetTexture(0, 0, 0, BG_ALPHA)
  b.bg:SetAllPoints(bar)
  boxes[bar] = b
  return b
end

local function placeBox(b, bar, px)
  b:ClearAllPoints()
  b:SetAllPoints(bar)
  local top, right, bottom, left = b.edges[1], b.edges[2], b.edges[3], b.edges[4]
  for _, e in ipairs(b.edges) do e:ClearAllPoints() end
  top:SetPoint("BOTTOMLEFT", b, "TOPLEFT", -px, 0)
  top:SetPoint("BOTTOMRIGHT", b, "TOPRIGHT", px, 0)
  top:SetHeight(px)
  bottom:SetPoint("TOPLEFT", b, "BOTTOMLEFT", -px, 0)
  bottom:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", px, 0)
  bottom:SetHeight(px)
  left:SetPoint("TOPRIGHT", b, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", 0, 0)
  left:SetWidth(px)
  right:SetPoint("TOPLEFT", b, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMLEFT", b, "BOTTOMRIGHT", 0, 0)
  right:SetWidth(px)
end

local function showBox(bar, on)
  local b = boxes[bar]
  if not b then return end
  if on then b:Show() b.bg:Show() else b:Hide() b.bg:Hide() end
end

local function ring(portrait, on, px)
  local r = rings[portrait]
  if not r and not on then return end
  if not r then
    r = portrait:GetParent():CreateTexture(nil, "BACKGROUND", nil, -8)
    SetPortraitToTexture(r, WHITE)
    r:SetVertexColor(0, 0, 0, 1)
    rings[portrait] = r
  end
  if not on then r:Hide() return end
  r:ClearAllPoints()
  r:SetPoint("CENTER", portrait, "CENTER", 0, 0)
  r:SetSize(portrait:GetWidth() + 2 * px, portrait:GetHeight() + 2 * px)
  r:Show()
end

local hidden = setmetatable({}, { __mode = "k" })

local function hideRegion(region, on)
  if on then
    hidden[region] = true
    region:SetAlpha(0)
  elseif hidden[region] then
    hidden[region] = nil
    region:SetAlpha(1)
  end
end

local function layout(skin, spec, index)
  local key = skin.key
  local health, power, portrait = named(spec.health, index), named(spec.power, index), named(spec.portrait, index)
  if not (health and power and portrait) then return end
  local w, hh, ph = opt(key, "pixelWidth"), opt(key, "pixelHealth"), opt(key, "pixelPower")
  local px = opt(key, "pixelEdge")
  local gap = spec.size.gap
  local total = hh + (ph > 0 and gap + ph or 0)
  local side, outer = spec.mirror and "TOPRIGHT" or "TOPLEFT", spec.mirror and "LEFT" or "RIGHT"
  health:ClearAllPoints()
  health:SetPoint(side, portrait, outer, spec.mirror and -6 or 6, total / 2)
  health:SetSize(w, hh)
  power:ClearAllPoints()
  power:SetPoint(side, health, spec.mirror and "BOTTOMRIGHT" or "BOTTOMLEFT", 0, -gap)
  power:SetSize(w, math.max(ph, 1))
  placeBox(box(health), health, px)
  showBox(health, true)
  placeBox(box(power), power, px)
  showBox(power, ph > 0)
  if ph > 0 then power:SetAlpha(1) else power:SetAlpha(0) end
  ring(portrait, true, px)
end

local function restore(spec, index)
  local health, power, portrait = named(spec.health, index), named(spec.power, index), named(spec.portrait, index)
  if health then showBox(health, false) end
  if power then
    showBox(power, false)
    power:SetAlpha(1)
  end
  if portrait then ring(portrait, false) end
end

UF.restylers[#UF.restylers + 1] = function(skin, frame, index)
  local spec = FRAMES[skin.key]
  if not spec then return end
  local on = UF.PixelLook(skin)
  for _, tex in pairs(skin.built and skin.built[frame] or {}) do
    if on then tex:Hide() end
  end
  for _, name in ipairs(spec.hide) do
    local region = named(name, index)
    if region then hideRegion(region, on) end
  end
  if on then layout(skin, spec, index) else restore(spec, index) end
end

function UF.PixelBarTexture()
  return ns.Media.Bar(FLAT)
end

for key, spec in pairs(FRAMES) do
  local d = UF.byKey[key] and UF.byKey[key].defaults
  if d then
    d.options = d.options or {}
    d.options.style, d.options.pixelEdge = "retail", 1
    d.options.pixelWidth, d.options.pixelHealth, d.options.pixelPower = spec.size.width, spec.size.health, spec.size.power
    ns.Settings:Register(key, {
      { key = "options.style", kind = "select", label = "Frame style", choices = STYLES, group = "style", scope = "look" },
      { key = "options.pixelWidth", kind = "slider", label = "Pixel: bar width", min = 60, max = 260, step = 1,
        group = "style", scope = "look" },
      { key = "options.pixelHealth", kind = "slider", label = "Pixel: health height", min = 6, max = 50, step = 1,
        group = "style", scope = "look" },
      { key = "options.pixelPower", kind = "slider", label = "Pixel: power height (0 hides)", min = 0, max = 30, step = 1,
        group = "style", scope = "look" },
      { key = "options.pixelEdge", kind = "slider", label = "Pixel: border size", min = 1, max = 3, step = 1,
        group = "style", scope = "look" },
    })
  end
end
