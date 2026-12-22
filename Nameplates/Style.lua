local _, ns = ...

-- Restyles each plate Plates.lua finds: Blizzard's bars keep their values, their art becomes retail.
-- Pads and margins follow DragonUI's retail_chrome.lua (MIT).
local Style = {}
ns.PlateStyle = Style
local A = ns.PlateAtlas

local BG_PAD = { 2, 3, 6, 6 }
local SEL_PAD, CAST_PAD = 4, 3
local MOUSEOVER_ALPHA = 0.25
local MARK = { elite = "Nameplates\\elite-icon", rare = "Nameplates\\rare-icon" }
local MARK_SIZE, MARK_GAP = 16, 4
local CAST_GAP, CAST_FONT = 3, 9
local STOCK_BAR_Y = -9.18
local FONT = "Fonts\\FRIZQT__.TTF"

-- Settings-only skins (no frame): one page each in the options' Nameplates section.
local SHARED = { size = { width = 150, height = 9 }, text = { name = 12 }, options = { level = false } }
local function page(key, label, extra)
  local defaults = { size = { width = SHARED.size.width, height = SHARED.size.height }, text = { name = SHARED.text.name },
    options = { level = SHARED.options.level } }
  for k, v in pairs(extra) do defaults.options[k] = v end
  ns.UF:RegisterSkin({ key = key, module = "Nameplates", label = label, defaults = defaults })
  ns.Settings:Register(key, {
    { key = "size.width", kind = "slider", label = "Width", min = 60, max = 250, step = 1, group = "size", scope = "look" },
    { key = "size.height", kind = "slider", label = "Height", min = 4, max = 24, step = 1, group = "size", scope = "look" },
    { key = "text.name", kind = "slider", label = "Name size", min = 6, max = 20, step = 1, group = "text", scope = "look" },
    { key = "options.level", kind = "check", label = "Show level", group = "visibility", scope = "look" },
  })
end
page("plateEnemy", "Enemy", { threat = "auto" })
page("plateFriendly", "Friendly", { nameOnly = false })
ns.UF:RegisterSkin({ key = "plateCast", module = "Nameplates", label = "Cast bar",
  defaults = { size = { height = 9 }, options = { show = true } } })
ns.Settings:Register("plateEnemy", {
  { key = "options.threat", kind = "select", label = "Threat colours", group = "color", scope = "look",
    choices = { { value = "auto", label = "By spec" }, { value = "tank", label = "Tank" }, { value = "dps", label = "Damage or healer" },
      { value = "off", label = "Off" } } },
})
ns.Settings:Register("plateFriendly", {
  { key = "options.nameOnly", kind = "check", label = "Name only (no bar)", group = "visibility", scope = "look" },
})
ns.Settings:Register("plateCast", {
  { key = "size.height", kind = "slider", label = "Height", min = 4, max = 24, step = 1, group = "size", scope = "look" },
  { key = "options.show", kind = "check", label = "Show cast bars", group = "visibility", scope = "look" },
})
local PLATE_KEYS = { plateEnemy = true, plateFriendly = true, plateCast = true }
local function get(key, path) return ns.UF:Get(key, path) end

-- The sync pass calls this too: the client may change a reused plate's range or value without
-- OnValueChanged, which drew full health as empty. Unchanged input returns at once.
local function layoutFill(p)
  local health = p.health
  local lo, hi = health:GetMinMaxValues()
  local value = health:GetValue() or 0
  local w, h = health:GetWidth(), health:GetHeight()
  if p.fillValue == value and p.fillLo == lo and p.fillHi == hi and p.fillW == w and p.fillH == h then return end
  p.fillValue, p.fillLo, p.fillHi, p.fillW, p.fillH = value, lo, hi, w, h
  local fraction = (hi and lo and hi > lo) and (value - lo) / (hi - lo) or 1
  local fw = w * math.max(0, math.min(1, fraction))
  if not A.ResizeSlice(p.fill, "barFill", health, fw, h, 0, 0, 0, 0) then
    A.LayoutSlice(p.fill, "barFill", health, fw, h, 0, 0, 0, 0)
  end
end

-- 5.4.8 plates carry no unit: the client's own bar colour says what the plate is.
local function near(x, y) return math.abs(x - y) < 0.05 end
function Style.Kind(p)
  local r, g, b = p.health:GetStatusBarColor()
  if near(r, 1) and near(g, 0) and near(b, 0) then return "hostile" end
  if near(r, 1) and near(g, 1) and near(b, 0) then return "neutral" end
  if near(r, 0) and near(g, 1) and near(b, 0) then return "friendly" end
  if near(r, 0) and near(g, 0) and near(b, 1) then return "friendlyPlayer" end
  if near(r, g) and near(g, b) then return "tapped" end
  return "enemyPlayer"
end

-- Threat steps from the stock glow's colour (DragonUI's buckets): 3 aggro, 2 losing, 1 gaining.
local function threatStatus(glow)
  if not glow or not glow:IsShown() then return 0 end
  local r, g = glow:GetVertexColor()
  if not r or r == 0 then return 0 end
  if g < 0.5 then return 3 end
  if g < 0.9 then return 2 end
  return 1
end

local THREAT = {
  tank = { [3] = { 0, 1, 0 }, [2] = { 1, 1, 0 } },
  other = { [3] = { 1, 0.6, 0 }, [2] = { 1, 1, 0.4667 }, [1] = { 1, 1, 0.4667 } },
}

local function isTank()
  local mode = get("plateEnemy", "options.threat")
  if mode ~= "auto" then return mode == "tank" end
  local spec = GetSpecialization()
  return spec ~= nil and GetSpecializationRole(spec) == "TANK"
end

local function threatColor(p)
  local kind = Style.Kind(p)
  if kind ~= "hostile" and kind ~= "neutral" or get("plateEnemy", "options.threat") == "off" then return nil end
  local set = isTank() and THREAT.tank or THREAT.other
  local c = set[threatStatus(p.threat)]
  if c then return c[1], c[2], c[3] end
end

-- The stock fill tied with ours on ARTWORK (either drew on top) and the client resets its alpha:
-- sink it under the capsule and zero it again each pass.
local function hideStockFill(p)
  local stock = p.health:GetStatusBarTexture()
  if stock:GetDrawLayer() ~= "BACKGROUND" then stock:SetDrawLayer("BACKGROUND", -8) end
  if stock:GetAlpha() ~= 0 then stock:SetAlpha(0) end
end

local function colorFill(p)
  hideStockFill(p)
  local r, g, b = threatColor(p)
  if not r then r, g, b = p.health:GetStatusBarColor() end
  if r ~= p.r or g ~= p.g or b ~= p.b then
    p.r, p.g, p.b = r, g, b
    A.ColorSlice(p.fill, r, g, b)
  end
end

-- DragonUI's modern plate: icon 1.2x the bar height under its left end, the spell name running from it;
-- an uninterruptible cast's shield takes the icon's slot (castFill hides the icon meanwhile).
local function castIcon(p)
  local icon, spell, cast = p.icon, p.spell, p.cast
  if not icon then return end
  local size = math.max(6, math.floor(cast:GetHeight() * 1.2 + 0.5))
  icon:ClearAllPoints()
  icon:SetPoint("TOPLEFT", cast, "BOTTOMLEFT", 0, -CAST_GAP)
  icon:SetSize(size, size)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  if p.shield then
    p.shield:ClearAllPoints()
    p.shield:SetPoint("RIGHT", icon, "RIGHT", 0, 0)
    p.shield:SetSize(math.max(5, math.floor(size * 10 / 12 + 0.5)), size)
  end
  if not spell then return end
  spell:ClearAllPoints()
  spell:SetPoint("LEFT", icon, "RIGHT", 2, 0)
  spell:SetPoint("RIGHT", cast, "RIGHT", -4, 0)
  spell:SetJustifyH("LEFT")
  spell:SetFont(ns.Media.Font(FONT), CAST_FONT, "OUTLINE")
end

local function castFill(p)
  local shielded = p.shield:IsShown()
  if p.icon then p.icon:SetAlpha(shielded and 0 or 1) end
  local fill = shielded and A.CAST_FILL.uninterruptible
    or p.channeling and A.CAST_FILL.channel or A.CAST_FILL.standard
  if p.castFill ~= fill then
    p.castFill = fill
    p.cast:SetStatusBarTexture(A.Media(fill))
  end
end

local function castState(p)
  castIcon(p)
  castFill(p)
end

-- The client's plate never says cast or channel: a channel counts down (DragonUI tells it the same way).
-- The fill is cropped to the progress and kept white (the client tints it), as DragonUI does.
local function castProgress(p, value)
  local lo, hi = p.cast:GetMinMaxValues()
  if not (value and lo and hi and hi > lo) then return end
  if p.castLast and value ~= p.castLast then p.channeling = value < p.castLast or nil end
  p.castLast = value
  castFill(p)
  local r, g, b = p.cast:GetStatusBarColor()
  if r ~= 1 or g ~= 1 or b ~= 1 then p.cast:SetStatusBarColor(1, 1, 1) end
  local right = math.max(0.01, math.min(1, (value - lo) / (hi - lo)))
  p.cast:GetStatusBarTexture():SetTexCoord(0, right, 0, 1)
end

local function friendly(p)
  local kind = Style.Kind(p)
  return kind == "friendly" or kind == "friendlyPlayer"
end

-- The client dims its bars (0.502 while moving, per-frame probe): only an alpha we set is ours to undo.
local function hide(bar, on, wasHidden)
  if on then
    if bar:GetAlpha() ~= 0 then bar:SetAlpha(0) end
  elseif wasHidden then
    bar:SetAlpha(1)
  end
  return on or nil
end

-- The client reports sizes with float noise (149.9999 for 150); an exact compare re-anchored every pass.
local function off(x, y) return math.abs(x - y) > 0.5 end

-- Sizes per plate kind; re-checked each pass, since a plate is reused for any unit and the client
-- may re-anchor its bars.
function Style.Size(plate, p)
  local key = friendly(p) and "plateFriendly" or "plateEnemy"
  local w, h = get(key, "size.width"), get(key, "size.height")
  local castH = get("plateCast", "size.height")
  local health, cast = p.health, p.cast
  local resized = off(health:GetWidth(), w) or off(health:GetHeight(), h) or off(cast:GetHeight(), castH)
  if resized then
    health:ClearAllPoints()
    health:SetPoint("CENTER", plate, "CENTER", p.cx, p.cy)
    health:SetSize(w, h)
    cast:ClearAllPoints()
    cast:SetPoint("TOP", health, "BOTTOM", 0, -CAST_GAP)
    cast:SetSize(w, castH)
  end
  local face = ns.Media.Font(p.font or FONT)
  if p.sizeKey ~= key or p.face ~= face or resized then
    p.sizeKey, p.face = key, face
    p.name:SetFont(face, get(key, "text.name"), p.fontFlags)
    local level = get(key, "options.level")
    if p.level then
      p.level:SetWidth(level and p.levelWidth or 0.001)
      p.level:SetAlpha(level and 1 or 0)
    end
  end
  local totem = ns.PlateExtras and ns.PlateExtras:Totem(p)
  local hideBar = (key == "plateFriendly" and get(key, "options.nameOnly")) or totem ~= nil
  p.barHidden = hide(health, hideBar, p.barHidden)
  if hideBar then p.art:Hide() else p.art:Show() end
  p.castHidden = hide(cast, hideBar or not get("plateCast", "options.show"), p.castHidden)
  return resized
end

function Style.Layout(p)
  local health, cast = p.health, p.cast
  local w, h = health:GetWidth(), health:GetHeight()
  A.LayoutSlice(p.bg, "barBg", health, w, h, BG_PAD[1], BG_PAD[2], BG_PAD[3], BG_PAD[4])
  A.LayoutSlice(p.selected, "selected", health, w, h, SEL_PAD, SEL_PAD, SEL_PAD, SEL_PAD)
  A.LayoutSlice(p.castFrame, "castFrame", cast, cast:GetWidth(), cast:GetHeight(), CAST_PAD, CAST_PAD, CAST_PAD, CAST_PAD)
  layoutFill(p)
  colorFill(p)
  castState(p)
end

-- The client re-lays its cast bar (spot, size, shield) after OnShow, which showed for one frame: every
-- value tick checks ours is still in place, and only re-lays what the client moved.
local function castGuard(p)
  local cast, health, icon, shield = p.cast, p.health, p.icon, p.shield
  local _, rel = cast:GetPoint(1)
  local castH = get("plateCast", "size.height")
  if cast:GetNumPoints() ~= 1 or rel ~= health or off(cast:GetWidth(), health:GetWidth())
    or off(cast:GetHeight(), castH) then
    cast:ClearAllPoints()
    cast:SetPoint("TOP", health, "BOTTOM", 0, -CAST_GAP)
    cast:SetSize(health:GetWidth(), castH)
    A.LayoutSlice(p.castFrame, "castFrame", cast, cast:GetWidth(), castH, CAST_PAD, CAST_PAD, CAST_PAD, CAST_PAD)
    castIcon(p)
    return
  end
  if not (icon and shield) then return end
  local _, iconRel = icon:GetPoint(1)
  local _, shieldRel = shield:GetPoint(1)
  if iconRel ~= cast or shieldRel ~= icon or off(shield:GetHeight(), icon:GetHeight()) then castIcon(p) end
end

function Style.Apply(plate, p)
  for _, region in ipairs({ p.threat, p.border, p.highlight, p.castBorder }) do
    if region then region:SetTexture(nil) end
  end
  -- The client holds some health bars at 0.502 alpha (dummies, no Lua caller): our art sits on its own frame.
  p.art = CreateFrame("Frame", nil, p.bars)
  p.art:SetAllPoints(p.health)
  p.art:SetFrameLevel(p.bars:GetFrameLevel() + 2)
  p.bg = A.CreateSlice(p.art, "BACKGROUND")
  p.fill = A.CreateSlice(p.art, "ARTWORK")
  p.selected = A.CreateSlice(p.art, "OVERLAY")
  p.castFrame = A.CreateSlice(p.cast, "OVERLAY")
  A.ShowSlice(p.bg, true)
  A.ShowSlice(p.fill, true)
  A.ShowSlice(p.castFrame, true)
  A.ShowSlice(p.selected, false)
  if p.shield then
    A.Apply(p.shield, "castShield")
    p.shield:SetSize(10, 12)
  end
  for _, region in ipairs({ p.skull, p.elite }) do
    if region then region:SetAlpha(0) end
  end
  -- The client resets the level's alpha; a near-zero width (TidyPlates' 5.4.8 trick) leaves nothing to draw.
  if p.level then p.levelWidth = p.level:GetWidth() end
  p.font, _, p.fontFlags = p.name:GetFont()
  -- Centred across: the stock bar's 9 px left shift only made room for the level we hide. A new plate's
  -- layout is stale (owner dump 2026-12-22: 500-1300 px), so the stock height is fixed, not measured.
  p.cx, p.cy = 0, STOCK_BAR_Y
  p.mark = p.art:CreateTexture(nil, "OVERLAY")
  p.mark:SetSize(MARK_SIZE, MARK_SIZE)
  p.mark:SetPoint("RIGHT", p.health, "LEFT", -MARK_GAP, 0)
  p.mark:Hide()
  p.mouse = p.art:CreateTexture(nil, "OVERLAY")
  p.mouse:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-BarFill")
  p.mouse:SetAllPoints(p.health)
  p.mouse:SetAlpha(MOUSEOVER_ALPHA)
  p.mouse:Hide()
  p.health:HookScript("OnValueChanged", function() layoutFill(p) end)
  p.cast:HookScript("OnShow", function()
    p.castLast, p.channeling = nil, nil
    castState(p)
    castGuard(p)
  end)
  p.cast:HookScript("OnValueChanged", function(_, value)
    castGuard(p)
    castProgress(p, value)
  end)
  plate:HookScript("OnShow", function()
    Style.Size(plate, p)
    Style.Layout(p)
  end)
  Style.Size(plate, p)
  Style.Layout(p)
end

-- The stock dragon stays hidden but still tells elite (and, by its file, rare) apart.
function Style.Mark(p)
  local stock, kind = p.elite, Style.Kind(p)
  if not stock or not stock:IsShown() or kind == "friendly" or kind == "friendlyPlayer" then
    p.mark:Hide()
    return
  end
  local file = tostring(stock:GetTexture() or "")
  p.mark:SetTexture(A.Media(file:find("[Rr]are") and MARK.rare or MARK.elite))
  p.mark:Show()
end

-- Target and mouseover have no event per plate in 5.4.8: the target is the one full-alpha plate
-- carrying the target's name (an off-screen target can leave all at full alpha).
local function findTarget()
  if not UnitExists("target") then return nil end
  local name, found = UnitName("target"), nil
  for plate, p in pairs(ns.Nameplates.plates) do
    if plate:IsShown() and plate:GetAlpha() > 0.99 and p.name:GetText() == name then
      if found then return nil end
      found = plate
    end
  end
  return found
end

-- Read ten times a second; Style.target is shared with the aura and extras passes.
function Style:Sync()
  local target = findTarget()
  Style.target = target
  ns.Nameplates:Each(function(plate, p)
    if p.bg and plate:IsShown() then
      A.ShowSlice(p.selected, plate == target)
      if p.highlight:IsShown() then p.mouse:Show() else p.mouse:Hide() end
      if Style.Size(plate, p) then Style.Layout(p) end
      layoutFill(p)
      colorFill(p)
      Style.Mark(p)
    end
  end)
end

local ticker, elapsed = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, dt)
  elapsed = elapsed + dt
  if elapsed < 0.1 then return end
  elapsed = 0
  if ns.Nameplates.active then Style:Sync() end
end)

ns.Nameplates:OnPlate(function(plate, p) Style.Apply(plate, p) end)

function Style:Refresh()
  ns.Nameplates:Each(function(plate, p)
    if p.bg then
      p.sizeKey, p.r = nil, nil
      Style.Size(plate, p)
      Style.Layout(p)
    end
  end)
end
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if PLATE_KEYS[key] then Style:Refresh() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() Style:Refresh() end)
