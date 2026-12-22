-- Pixel-border frames, ported from BetterBlizzFrames (noPortrait.lua pixel mode, pixelBorderLayout.lua), used with
-- permission: frame art off, flat bars in 1 px black boxes on a dark background, the round portrait kept with a
-- thin ring. Rebuilt on our skins; target and focus mirror the player. docs/2026-12-23-bbf-retail-parity.md
local _, ns = ...

local UF = ns.UF
local FLAT = "Interface\\TargetingFrame\\UI-StatusBar"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GAP, BG_ALPHA = 1, 0.45

-- BBF's Main group sizes (pixelBorderLayout.lua DEFAULTS).
local FRAMES = {
  player = { portrait = "PlayerPortrait", health = "PlayerFrameHealthBar", power = "PlayerFrameManaBar",
    hide = { "PlayerStatusTexture", "PlayerFrameFlash" } },
  target = { portrait = "TargetFramePortrait", health = "TargetFrameHealthBar", power = "TargetFrameManaBar",
    hide = { "TargetFrameNameBackground", "TargetFrameFlash" }, mirror = true },
  focus = { portrait = "FocusFramePortrait", health = "FocusFrameHealthBar", power = "FocusFrameManaBar",
    hide = { "FocusFrameNameBackground", "FocusFrameFlash" }, mirror = true },
}
local DEFAULTS = { style = "retail", pixelWidth = 130, pixelHealth = 22, pixelPower = 8, pixelEdge = 1 }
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

local function layout(skin, frame, spec)
  local key = skin.key
  local health, power, portrait = _G[spec.health], _G[spec.power], _G[spec.portrait]
  if not (health and power and portrait) then return end
  local w, hh, ph = opt(key, "pixelWidth"), opt(key, "pixelHealth"), opt(key, "pixelPower")
  local px = opt(key, "pixelEdge")
  local total = hh + (ph > 0 and GAP + ph or 0)
  local side, outer = spec.mirror and "TOPRIGHT" or "TOPLEFT", spec.mirror and "LEFT" or "RIGHT"
  health:ClearAllPoints()
  health:SetPoint(side, portrait, outer, spec.mirror and -6 or 6, total / 2)
  health:SetSize(w, hh)
  power:ClearAllPoints()
  power:SetPoint(side, health, spec.mirror and "BOTTOMRIGHT" or "BOTTOMLEFT", 0, -GAP)
  power:SetSize(w, math.max(ph, 1))
  placeBox(box(health), health, px)
  showBox(health, true)
  placeBox(box(power), power, px)
  showBox(power, ph > 0)
  if ph > 0 then power:SetAlpha(1) else power:SetAlpha(0) end
  ring(portrait, true, px)
end

local function restore(spec)
  local health, power, portrait = _G[spec.health], _G[spec.power], _G[spec.portrait]
  if health then showBox(health, false) end
  if power then
    showBox(power, false)
    power:SetAlpha(1)
  end
  if portrait then ring(portrait, false) end
end

UF.restylers[#UF.restylers + 1] = function(skin, frame)
  local spec = FRAMES[skin.key]
  if not spec then return end
  local on = UF.PixelLook(skin)
  for _, tex in pairs(skin.built and skin.built[frame] or {}) do
    if on then tex:Hide() end
  end
  for _, name in ipairs(spec.hide) do
    if _G[name] then hideRegion(_G[name], on) end
  end
  if on then layout(skin, frame, spec) else restore(spec) end
end

function UF.PixelBarTexture()
  return ns.Media.Bar(FLAT)
end

for key in pairs(FRAMES) do
  local d = UF.byKey[key] and UF.byKey[key].defaults
  if d then
    d.options = d.options or {}
    for k, v in pairs(DEFAULTS) do d.options[k] = v end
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
