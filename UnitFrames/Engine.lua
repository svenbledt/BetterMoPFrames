local _, ns = ...

local UF = ns:NewModule("UnitFrames", { overrides = {} })
ns.UF = UF

local MEDIA_ROOT = "Interface\\AddOns\\BetterMoPFrames\\Media\\"
local PIECE_FIELDS = { "layer", "sublevel", "texture", "texcoord", "size", "point", "hidden", "grow" }

UF.skins, UF.byKey = {}, {}
local hookedSkins, placeHookedSkins = {}, {}
local registry

function UF.Media(rel)
  return MEDIA_ROOT .. rel
end

function UF:Skins()
  return self.skins
end

-- Split once per path: nameplates read settings many times a pass, and gmatch allocates each call.
local PARTS = {}
local function lookup(tbl, path)
  local parts = PARTS[path]
  if not parts then
    parts = {}
    for part in path:gmatch("[^%.]+") do parts[#parts + 1] = part end
    PARTS[path] = parts
  end
  for i = 1, #parts do
    if type(tbl) ~= "table" then return nil end
    tbl = tbl[parts[i]]
  end
  return tbl
end

local function deepEqual(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do
    if not deepEqual(v, b[k]) then return false end
  end
  for k in pairs(b) do
    if a[k] == nil then return false end
  end
  return true
end

-- A list override (point, size, texcoord...) must match its default's length and
-- element types; imported data is untrusted and a bad shape would error every update.
local POINT_TYPES = { "string", "string", "string", "number", "number" }

local function sameShape(value, default)
  -- A `false` default means "Blizzard places it"; the override is then a full point.
  if default == false and type(value) == "table" then
    for i = 1, #POINT_TYPES do
      if type(value[i]) ~= POINT_TYPES[i] then return false end
    end
    return #value == #POINT_TYPES
  end
  if type(value) ~= type(default) then return false end
  if type(default) ~= "table" or #default == 0 then return true end
  if #value ~= #default then return false end
  for i = 1, #default do
    if type(value[i]) ~= type(default[i]) then return false end
  end
  return true
end

local ANCHORS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true,
  RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local SCALE_MIN, SCALE_MAX = 0.25, 4

-- Right type, bad value: SetScale(0), an unknown anchor or a frame anchored to itself errors.
local RANGES = { scale = { SCALE_MIN, SCALE_MAX }, ["layout.columns"] = { 1, 12 }, ["layout.spacing"] = { 0, 10 },
  ["text.hotkeySize"] = { 8, 20 }, ["text.countSize"] = { 8, 20 },
  ["cooldown.min"] = { 0, 10 }, ["cooldown.size"] = { 10, 24 },
  ["options.nameX"] = { -40, 40 }, ["options.nameY"] = { -20, 20 } }

-- Font faces and flat bar textures the client ships (FrameXML-18414 Fonts.xml, PlayerFrame.xml, PaperDollFrame.xml).
UF.FONTS = {
  { value = "", label = "Default" }, { value = "Fonts\\FRIZQT__.TTF", label = "Friz Quadrata" },
  { value = "Fonts\\ARIALN.TTF", label = "Arial Narrow" }, { value = "Fonts\\MORPHEUS.ttf", label = "Morpheus" },
  { value = "Fonts\\skurri.ttf", label = "Skurri" },
}
UF.BAR_TEXTURES = {
  { value = "", label = "Frame art" }, { value = "Interface\\TargetingFrame\\UI-StatusBar", label = "Blizzard" },
  { value = "Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar", label = "Skill bar" },
}
local CHOICES = { ["options.font"] = UF.FONTS, ["options.barTexture"] = UF.BAR_TEXTURES }

local function saneValue(skin, path, value)
  local choices = CHOICES[path]
  if choices then
    for _, c in ipairs(choices) do if c.value == value then return true end end
    return false
  end
  local range = RANGES[path]
  if range then return value >= range[1] and value <= range[2] end
  if (path == "point" or path == "groupPoint") and type(value) == "table" then
    if not (ANCHORS[value[1]] and ANCHORS[value[3]]) then return false end
    return value[2] ~= skin.frame
  end
  return true
end

function UF:Get(skinKey, path)
  local skin = self.byKey[skinKey]
  local default = skin and lookup(skin.defaults, path)
  local override = self.db and self.db.overrides[skinKey .. "." .. path]
  if override ~= nil and sameShape(override, default) and saneValue(skin, path, override) then
    return override
  end
  return default
end

function UF:Default(skinKey, path)
  local skin = self.byKey[skinKey]
  return skin and lookup(skin.defaults, path)
end

-- scope: "look" restyles only, "place" places only, nil/"both" does both.
function UF:Set(skinKey, path, value, scope)
  local key = skinKey .. "." .. path
  if value == nil or deepEqual(value, lookup(self.byKey[skinKey].defaults, path)) then
    self.db.overrides[key] = nil
  else
    self.db.overrides[key] = value
  end
  if scope == "look" then
    self:Restyle(skinKey)
  elseif scope == "place" then
    self:Place(skinKey)
  else
    self:Apply(skinKey)
  end
end

function UF:IsChanged(skinKey)
  local prefix = skinKey .. "."
  for key in pairs(self.db.overrides) do
    if key:sub(1, #prefix) == prefix then return true end
  end
  return false
end

function UF:Reset(skinKey)
  local prefix = skinKey .. "."
  for key in pairs(self.db.overrides) do
    if key:sub(1, #prefix) == prefix then self.db.overrides[key] = nil end
  end
  self:Apply(skinKey)
end

-- Clears only where the frame sits and its scale; the editor's "Reset all positions".
local POSITION_PATHS = { "point", "groupPoint", "scale" }

function UF:ResetPosition(skinKey)
  for _, path in ipairs(POSITION_PATHS) do self.db.overrides[skinKey .. "." .. path] = nil end
  self:Place(skinKey)
end

local function instanceIndexes(skin)
  if not skin.instances then return { false } end
  local out = {}
  for i = 1, skin.instances.count do out[i] = i end
  return out
end

-- "$prev" names the previous instance; the first instance has none (nil).
local function concrete(name, index)
  if not index then return name end
  if name:find("$prev", 1, true) then
    if index <= 1 then return nil end
    name = name:gsub("%$prev", index - 1)
  end
  return (name:gsub("%$i", index))
end

local function frameName(skin, index)
  if index then return skin.instances.pattern:format(index) end
  return skin.frame
end

-- The skin's frames that exist, in instance order.
function UF:Frames(skinKey)
  local skin, out = self.byKey[skinKey], {}
  -- `span` names the first and last of a row that is not instances (micro menu, bags).
  if skin.span then
    for _, name in ipairs(skin.span) do
      if _G[name] then out[#out + 1] = _G[name] end
    end
    return out
  end
  for _, index in ipairs(instanceIndexes(skin)) do
    local frame = _G[frameName(skin, index)]
    if frame then out[#out + 1] = frame end
  end
  return out
end

local function namesUsed(skin)
  local names = {}
  local function addPoint(point)
    local rel = point and point[2]
    if type(rel) == "string" and rel ~= "$parent" and rel ~= "UIParent" then names[#names + 1] = rel end
  end
  for _, list in ipairs({ skin.hide or {}, skin.hooks or {}, skin.placeHooks or {}, skin.hideWith or {} }) do
    for _, n in ipairs(list) do names[#names + 1] = n end
  end
  local d = skin.defaults or {}
  for n, bar in pairs(d.bars or {}) do names[#names + 1] = n addPoint(bar.point) end
  for n, text in pairs(d.texts or {}) do names[#names + 1] = n addPoint(text.point) end
  for n, region in pairs(d.regions or {}) do names[#names + 1] = n addPoint(region.point) end
  for _, piece in pairs(d.pieces or {}) do addPoint(piece.point) end
  addPoint(d.point)
  return names
end

local function validate(skin)
  if not registry then
    registry = {}
    for _, n in ipairs(ns.Names:Expand()) do registry[n] = true end
  end
  -- No frame and no instances: a holder for settings that span many frames (`buttons`).
  if not skin.frame and not skin.instances then return end
  for _, index in ipairs(instanceIndexes(skin)) do
    local fname = frameName(skin, index)
    assert(registry[fname], "skin " .. skin.key .. ": unregistered frame " .. tostring(fname))
    for _, n in ipairs(namesUsed(skin)) do
      local c = concrete(n, index)
      assert(c == nil or registry[c], "skin " .. skin.key .. ": unregistered name " .. tostring(c))
    end
  end
end

function UF:RegisterSkin(skin)
  assert(type(skin.key) == "string" and not self.byKey[skin.key], "duplicate or missing skin key")
  validate(skin)
  skin.defaults = skin.defaults or {}
  skin.built = {}
  self.skins[#self.skins + 1] = skin
  self.byKey[skin.key] = skin
  if self.enabled then self:Apply(skin.key) end
end

local function resolvePoint(point, frame, index)
  local p, rel, rp, x, y = point[1], point[2], point[3], point[4], point[5]
  if rel == "$parent" then
    rel = frame
  elseif type(rel) == "string" then
    local name = concrete(rel, index)
    if not name then return nil end
    rel = _G[name]
  end
  return p, rel, rp, x, y
end

local function setPoint(region, point, frame, index)
  if type(point) ~= "table" then return end
  local p, rel, rp, x, y = resolvePoint(point, frame, index)
  if not p then return end
  region:ClearAllPoints()
  region:SetPoint(p, rel, rp, x, y)
end

-- `grow = { dw, dh }` sizes art from the skin's own (player-adjustable) size.
local function grownSize(skin, size, grow)
  local base = grow and UF:Get(skin.key, "size")
  if base then return { base[1] + grow[1], base[2] + grow[2] } end
  return size
end

local function pieceValue(skin, state, pieceKey, field)
  local variantPath = "variants." .. tostring(state) .. ".pieces." .. pieceKey .. "." .. field
  if state and lookup(skin.defaults, variantPath) ~= nil then
    return UF:Get(skin.key, variantPath)
  end
  return UF:Get(skin.key, "pieces." .. pieceKey .. "." .. field)
end

local function applyPieces(skin, frame, index, state)
  local built = skin.built[frame]
  if not built then
    built = {}
    skin.built[frame] = built
  end
  for pieceKey in pairs(skin.defaults.pieces or {}) do
    local v = {}
    for _, field in ipairs(PIECE_FIELDS) do v[field] = pieceValue(skin, state, pieceKey, field) end
    local tex = built[pieceKey]
    if not tex then
      tex = frame:CreateTexture(nil, v.layer or "ARTWORK", nil, v.sublevel)
      built[pieceKey] = tex
    end
    tex:SetDrawLayer(v.layer or "ARTWORK", v.sublevel)
    tex:SetTexture(UF.Media(v.texture))
    if v.texcoord then tex:SetTexCoord(unpack(v.texcoord)) end
    local size = grownSize(skin, v.size, v.grow)
    if size then tex:SetSize(size[1], size[2]) end
    setPoint(tex, v.point, frame, index)
    if v.hidden then tex:Hide() else tex:Show() end
  end
end

local formattedTexts = setmetatable({}, { __mode = "k" })
local coloredBars = setmetatable({}, { __mode = "k" })
local sharedHooked = {}

local function hookOnce(fname, fn)
  if sharedHooked[fname] or type(_G[fname]) ~= "function" then return end
  sharedHooked[fname] = true
  hooksecurefunc(fname, fn)
end

-- Blizzard rewrites status text and re-tints health bars on every value change;
-- undo that only for the font strings and bars a skin owns.
local function installSharedHooks()
  hookOnce("TextStatusBar_UpdateTextStringWithValues", function(bar, textString, value, _, max)
    local format = formattedTexts[textString]
    if not format then return end
    if bar.unit and UnitIsDeadOrGhost(bar.unit) then
      textString:SetText("")
      return
    end
    local text = UF.StatusText(value, max, format)
    if text then textString:SetText(text) end
  end)
  hookOnce("HealthBar_OnValueChanged", function(bar)
    local resolve = coloredBars[bar]
    local color = resolve and resolve()
    if color then bar:SetStatusBarColor(color[1], color[2], color[3]) end
  end)
end

local function barTexture(skin, name, index, state)
  local variant = "variants." .. tostring(state) .. ".bars." .. name .. ".texture"
  if state and lookup(skin.defaults, variant) ~= nil then return UF:Get(skin.key, variant) end
  local base = "bars." .. name .. "."
  local unit = UF:Get(skin.key, base .. "powerUnit")
  if not unit then return UF:Get(skin.key, base .. "texture") end
  local _, token = UnitPowerType(concrete(unit, index))
  local texture = token and token ~= "" and UF:Get(skin.key, base .. "powerTextures." .. token)
  if type(texture) == "string" then return texture end
  return UF:Get(skin.key, base .. "powerTextures.MANA")
end

local function classColor(unit)
  if not unit or not UnitIsPlayer(unit) then return nil end
  local _, class = UnitClass(unit)
  local c = class and RAID_CLASS_COLORS[class]
  return c and { c.r, c.g, c.b }
end

local function reactionColor(unit)
  local reaction = unit and UnitReaction(unit, "player")
  local c = reaction and FACTION_BAR_COLORS[reaction]
  return c and { c.r, c.g, c.b }
end

local TINTED = { class = true, reaction = true, owner = true }
local FLAT_HEALTH = { 0, 1, 0 }

-- A flat texture has no colour of its own: health goes green, power takes its type's colour.
local function flatColor(skin, name, index)
  local unit = UF:Get(skin.key, "bars." .. name .. ".powerUnit")
  if not unit then return FLAT_HEALTH end
  local _, token = UnitPowerType(concrete(unit, index))
  local c = token and PowerBarColor and PowerBarColor[token]
  return c and { c.r, c.g, c.b } or { 0, 0, 1 }
end

local function flatTexture(skin)
  local flat = UF:Get(skin.key, "options.barTexture")
  return flat ~= nil and flat ~= "" and flat or nil
end

-- colorMode "class" (NPCs fall back to reaction), "reaction" or "owner" (the player's class, for pets).
local function barColor(skin, name, bar, frame, index)
  local base = "bars." .. name .. "."
  local mode, fixed = UF:Get(skin.key, base .. "colorMode"), UF:Get(skin.key, base .. "color")
  local unit = bar.unit or frame.unit
  local color
  if mode == "class" then color = classColor(unit) or reactionColor(unit) end
  if mode == "reaction" then color = reactionColor(unit) end
  if mode == "owner" then color = classColor("player") end
  if not color and flatTexture(skin) then color = flatColor(skin, name, index) end
  return color or fixed, TINTED[mode] == true
end

local originalTextColors = setmetatable({}, { __mode = "k" })

local function applyNameColor(text, on, unit)
  if not originalTextColors[text] then originalTextColors[text] = { text:GetTextColor() } end
  local c = on and classColor(unit) or originalTextColors[text]
  text:SetTextColor(c[1], c[2], c[3])
end

-- A variant may restyle a region too (`variants.<state>.regions.<name>.<field>`).
local function restyleRegion(skin, name, region, frame, index, state)
  local function get(field)
    local variantPath = "variants." .. tostring(state) .. ".regions." .. name .. "." .. field
    if state and lookup(skin.defaults, variantPath) ~= nil then return UF:Get(skin.key, variantPath) end
    return UF:Get(skin.key, "regions." .. name .. "." .. field)
  end
  local texture, texcoord, layer = get("texture"), get("texcoord"), get("layer")
  local size = grownSize(skin, get("size"), get("grow"))
  if texture then region:SetTexture(UF.Media(texture)) end
  if texcoord then region:SetTexCoord(unpack(texcoord)) end
  if size then region:SetSize(size[1], size[2]) end
  if layer then region:SetDrawLayer(layer, get("sublevel")) end
  setPoint(region, get("point"), frame, index)
  local hidden = get("hidden")
  if hidden ~= nil then region:SetAlpha(hidden and 0 or 1) end
end

local originalFonts = setmetatable({}, { __mode = "k" })

-- options.fontSize 0 keeps each text's own size and options.font "" its own face.
local function applyFont(text, face, size)
  if not originalFonts[text] and text:GetFont() then originalFonts[text] = { text:GetFont() } end
  local orig = originalFonts[text]
  if not orig then return end
  local path = face and face ~= "" and face or orig[1]
  text:SetFont(path, size and size > 0 and size or orig[2], orig[3])
end

-- `skin.names` (Settings:RegisterNames): the name layout moves the name, and the level when mirrored.
local justified = setmetatable({}, { __mode = "k" })

local function textPlacement(skin, name, text, frame, index)
  local point = UF:Get(skin.key, "texts." .. name .. ".point")
  local spec = skin.names
  local layout = spec and spec.layouts and spec.layouts[UF:Get(skin.key, "options.nameLayout")]
  local alt = layout and layout[name]
  if alt then point = alt.point end
  if spec and spec.layouts and name == spec.name and type(point) == "table" then
    point = { point[1], point[2], point[3], point[4] + UF:Get(skin.key, "options.nameX"),
      point[5] + UF:Get(skin.key, "options.nameY") }
    local justify = alt and alt.justify
    -- GameFontNormalSmall names are centre-justified in XML; put that back once we changed it.
    if justify or justified[text] then
      text:SetJustifyH(justify or "CENTER")
      justified[text] = justify and true or nil
    end
  end
  setPoint(text, point, frame, index)
end

local function atMaxLevel(skin, name, frame)
  local spec = skin.names
  if not (spec and spec.level == name and UF:Get(skin.key, "options.hideMaxLevel")) then return false end
  local level = frame.unit and UnitLevel(frame.unit)
  return level ~= nil and level >= GetMaxPlayerLevel()
end

local realmHooked = setmetatable({}, { __mode = "k" })
local stripping = false

local function stripRealm(text, owner)
  local skin, frame = owner[1], owner[2]
  if stripping or not UF:Get(skin.key, "options.hideRealm") then return end
  local s = text:GetText()
  if type(s) ~= "string" then return end
  local label = FOREIGN_SERVER_LABEL
  local short = s
  if label and short:sub(-#label) == label then short = short:sub(1, -#label - 1) end
  if frame.unit and UnitIsPlayer(frame.unit) then short = short:gsub("%-.*$", "") end
  if short ~= s then
    stripping = true
    text:SetText(short)
    stripping = false
  end
end

-- Blizzard sets names from GetUnitName on several paths (UNIT_NAME_UPDATE has no function to hook).
local function hideRealm(skin, text, frame)
  if not realmHooked[text] then
    realmHooked[text] = { skin, frame }
    hooksecurefunc(text, "SetText", function(self) stripRealm(self, realmHooked[self]) end)
  end
  stripRealm(text, realmHooked[text])
end

local function applyRegions(skin, frame, index, state)
  for _, name in ipairs(skin.hide or {}) do
    local region = _G[concrete(name, index)]
    if region then region:SetAlpha(0) end
  end
  for name in pairs(skin.defaults.regions or {}) do
    local region = _G[concrete(name, index)]
    if region then restyleRegion(skin, name, region, frame, index, state) end
  end
  for name in pairs(skin.defaults.bars or {}) do
    local bar = _G[concrete(name, index)]
    if bar then
      local color, tinted = barColor(skin, name, bar, frame, index)
      local texture = tinted and UF:Get(skin.key, "bars." .. name .. ".colorTexture")
        or barTexture(skin, name, index, state)
      local flat = flatTexture(skin)
      if flat then
        bar:SetStatusBarTexture(flat)
      elseif texture then
        bar:SetStatusBarTexture(UF.Media(texture))
      end
      if color then bar:SetStatusBarColor(color[1], color[2], color[3]) end
      if tinted or flat then
        coloredBars[bar] = function() return (barColor(skin, name, bar, frame, index)) end
      else
        coloredBars[bar] = color and function() return color end
      end
      local size = UF:Get(skin.key, "bars." .. name .. ".size")
      if size then bar:SetSize(size[1], size[2]) end
      setPoint(bar, UF:Get(skin.key, "bars." .. name .. ".point"), frame, index)
    end
  end
  for name in pairs(skin.defaults.texts or {}) do
    local text = _G[concrete(name, index)]
    if text then
      local font = UF:Get(skin.key, "texts." .. name .. ".font")
      if font then text:SetFont(font[1], font[2], font[3]) end
      local size, face = UF:Get(skin.key, "options.fontSize"), UF:Get(skin.key, "options.font")
      if size or face then applyFont(text, face, size) end
      local hidden = UF:Get(skin.key, "texts." .. name .. ".hidden")
      if atMaxLevel(skin, name, frame) then hidden = true end
      if hidden ~= nil then text:SetAlpha(hidden and 0 or 1) end
      local classed = UF:Get(skin.key, "texts." .. name .. ".classColor")
      if classed ~= nil then applyNameColor(text, classed, frame.unit) end
      textPlacement(skin, name, text, frame, index)
      if skin.names and skin.names.name == name then hideRealm(skin, text, frame) end
      formattedTexts[text] = UF:Get(skin.key, "texts." .. name .. ".format")
    end
  end
end

-- Option-hidden regions stay hidden even when Blizzard shows them or pulses their alpha.
local forced, guarding, forceHooked = setmetatable({}, { __mode = "k" }), false, setmetatable({}, { __mode = "k" })

local function reHide(region)
  if forced[region] and not guarding then
    guarding = true
    region:SetAlpha(0)
    guarding = false
  end
end

local function forceHide(region, on)
  if not forceHooked[region] then
    forceHooked[region] = true
    hooksecurefunc(region, "SetAlpha", reHide)
    hooksecurefunc(region, "Show", reHide)
  end
  local was = forced[region]
  forced[region] = on or nil
  if on then
    reHide(region)
  elseif was then
    region:SetAlpha(1)
  end
end

local function applyOptionPieces(skin, frame)
  local built = skin.built[frame]
  for option, keys in pairs(skin.optionPieces or {}) do
    if built and UF:Get(skin.key, "options." .. option) == true then
      for _, key in ipairs(keys) do
        if built[key] then built[key]:Hide() end
      end
    end
  end
end

local function applyOptionHides(skin, index)
  for option, names in pairs(skin.optionHides or {}) do
    local on = UF:Get(skin.key, "options." .. option) == true
    for _, name in ipairs(names) do
      local region = _G[concrete(name, index)]
      if region then forceHide(region, on) end
    end
  end
end

-- Frame alpha is only ours while an option needs it, so Blizzard's own fades
-- (party out of range) keep working otherwise.
UF.inCombat = false
local alphaTouched, mouseOff = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

function UF.InArena()
  local _, kind = IsInInstance()
  return kind == "arena"
end

local HIDE_OPTIONS = { "hideAlways", "hideInRaid", "hideInArena" }

local function hideable(skin)
  for _, option in ipairs(HIDE_OPTIONS) do
    if UF:Default(skin.key, "options." .. option) ~= nil then return true end
  end
  return false
end

local function frameHidden(skin)
  if UF:Get(skin.key, "options.hideAlways") == true then return true end
  if UF:Get(skin.key, "options.hideInRaid") == true and IsInRaid() then return true end
  return UF:Get(skin.key, "options.hideInArena") == true and UF.InArena()
end

-- Hidden frames are held at alpha 0: Blizzard sets party alpha itself (the not-present fade).
local function applyAlpha(skin, frame)
  if hideable(skin) then
    local hide = frameHidden(skin)
    forceHide(frame, hide)
    for _, name in ipairs(skin.hideWith or {}) do
      if _G[name] then forceHide(_G[name], hide) end
    end
    if hide then return end
  end
  local fade = UF:Get(skin.key, "options.fadeOutOfCombat") == true and not UF.inCombat
  local alpha = fade and 0.35 or nil
  if alpha then
    frame:SetAlpha(alpha)
    alphaTouched[frame] = true
  elseif alphaTouched[frame] then
    frame:SetAlpha(1)
    alphaTouched[frame] = nil
  end
end

local function applyMouse(skin, frame)
  if not hideable(skin) then return end
  local off = frameHidden(skin)
  if off and not mouseOff[frame] then
    frame:EnableMouse(false)
    mouseOff[frame] = true
  elseif not off and mouseOff[frame] then
    frame:EnableMouse(true)
    mouseOff[frame] = nil
  end
end

local placing = false
-- Where Blizzard had a group's first frame before we moved it, to hand it back on reset.
local blizzardPoints = setmetatable({}, { __mode = "k" })

-- A skin counts as shown while its `watch` frame (the Blizzard bar) is, else its lead.
local function stackShown(key)
  local skin = UF.byKey[key]
  if not skin or UF:Get(key, "options.hideBar") == true then return false end
  local watch = skin.watch and _G[skin.watch] or _G[frameName(skin, skin.instances and 1 or nil)]
  return watch ~= nil and watch:IsShown()
end

-- `stack` skins sit on the first shown skin in `on`, unless the player dragged them out.
local function stackPoint(skin)
  local st = skin.stack
  local own = skin.instances and ".groupPoint" or ".point"
  if not st or (UF.db and UF.db.overrides[skin.key .. own] ~= nil) then return nil end
  for _, key in ipairs(st.on) do
    local below = UF.byKey[key]
    if below and stackShown(key) then
      local p = st.point
      return { p[1], frameName(below, below.instances and 1 or nil), p[2], p[3], p[4] }
    end
  end
end

local function placeGroupLead(skin, frame)
  local stacked = stackPoint(skin)
  if stacked then return setPoint(frame, stacked, frame, 1) end
  local gp = UF:Get(skin.key, "groupPoint")
  if type(gp) == "table" then
    if not blizzardPoints[frame] and frame:GetPoint() then blizzardPoints[frame] = { frame:GetPoint() } end
    setPoint(frame, gp, frame, 1)
  elseif blizzardPoints[frame] then
    frame:ClearAllPoints()
    frame:SetPoint(unpack(blizzardPoints[frame]))
    blizzardPoints[frame] = nil
  end
end

local guarded = {}

-- Stock code (vehicle slide, layout resets) re-anchors without ClearAllPoints, which left a
-- moved frame with two anchors, stretched. Put the player's position back; pinned skins have their own.
local function guardPoint(skin, frame, index)
  if guarded[frame] or skin.pinned then return end
  guarded[frame] = true
  local lead = index == 1 and UF:Default(skin.key, "groupPoint") ~= nil
  local key = lead and "groupPoint" or "point"
  local function restore()
    placing = true
    if lead then placeGroupLead(skin, frame) else setPoint(frame, UF:Get(skin.key, "point"), frame, index) end
    placing = false
  end
  hooksecurefunc(frame, "SetPoint", function()
    if placing or not (UF.db and (skin.guardDefault or UF.db.overrides[skin.key .. "." .. key] ~= nil)) then return end
    if skin.placeWhen and not skin.placeWhen() then return end
    if frame:IsProtected() then ns.Secure:Run("guard:" .. skin.key .. tostring(index), restore) else restore() end
  end)
end

-- `layout` skins: member i follows i-1 along a row, or starts a row under i-columns.
local function layoutPoint(skin, index)
  local columns, spacing = UF:Get(skin.key, "layout.columns"), UF:Get(skin.key, "layout.spacing")
  local pattern = skin.instances.pattern
  if (index - 1) % columns == 0 then
    return { "TOP", pattern:format(index - columns), "BOTTOM", 0, -spacing }
  end
  return { "LEFT", pattern:format(index - 1), "RIGHT", spacing, 0 }
end

-- A skin of a switched-off module (action bars) is never touched.
local function moduleOn(skin)
  local m = skin.module and ns[skin.module]
  return not (m and m.Active and not m:Active())
end
UF.ModuleOn = moduleOn

local function place(skin, frame, index)
  if not moduleOn(skin) or (skin.placeWhen and not skin.placeWhen()) then return end
  guardPoint(skin, frame, index)
  local function run()
    placing = true
    local scale, point, size = UF:Get(skin.key, "scale"), UF:Get(skin.key, "point"), UF:Get(skin.key, "size")
    -- SetUserPlaced errors on an unmovable frame; Blizzard's drag code needs it movable.
    if frame:IsMovable() then frame:SetUserPlaced(false) end
    if scale then frame:SetScale(scale) end
    if size then frame:SetSize(size[1], size[2]) end
    if index == 1 and UF:Default(skin.key, "groupPoint") ~= nil then
      placeGroupLead(skin, frame)
    elseif skin.layout and index and index > 1 then
      setPoint(frame, layoutPoint(skin, index), frame, index)
    elseif not index and skin.stack then
      setPoint(frame, stackPoint(skin) or point, frame, index)
    else
      setPoint(frame, point, frame, index)
    end
    if skin.hitRect then frame:SetHitRectInsets(unpack(skin.hitRect)) end
    applyAlpha(skin, frame)
    applyMouse(skin, frame)
    placing = false
  end
  if not (skin.layout or UF:Get(skin.key, "scale") or UF:Get(skin.key, "point") or UF:Get(skin.key, "size")
    or UF:Get(skin.key, "groupPoint") or hideable(skin)) then return end
  -- Only protected frames are locked in combat; others (castbars) move at once.
  if not frame:IsProtected() then return run() end
  ns.Secure:Run("place:" .. skin.key .. tostring(index), run)
end

-- A hook's first argument is usually the frame (or a bar/child of it) Blizzard just
-- updated; anything else (nil, a boolean) means "all frames of the skin".
local function concerns(frame, only)
  if only == nil or type(only) ~= "table" or not only.GetParent then return true end
  if only == frame then return true end
  if only:GetParent() == frame then return true end
  return frame.GetParent ~= nil and frame:GetParent() == only
end

local function eachFrame(skin, fn, only)
  for _, index in ipairs(instanceIndexes(skin)) do
    local frame = _G[frameName(skin, index)]
    if frame and concerns(frame, only) then fn(frame, index or nil) end
  end
end

-- One hooksecurefunc per Blizzard function, fanned out to every skin that asked;
-- functions from load-on-demand addons are hooked on the first Apply that sees them.
local function hookAll(names, skinsByFunction, method, skinKey)
  for _, fname in ipairs(names or {}) do
    if type(_G[fname]) == "function" then
      local skins = skinsByFunction[fname]
      if not skins then
        skins = {}
        skinsByFunction[fname] = skins
        hooksecurefunc(fname, function(only)
          for key in pairs(skins) do UF[method](UF, key, only) end
        end)
      end
      skins[skinKey] = true
    end
  end
end

local function installHooks(skin)
  hookAll(skin.hooks, hookedSkins, "Restyle", skin.key)
  hookAll(skin.placeHooks, placeHookedSkins, "Place", skin.key)
end

function UF:Place(skinKey, only)
  local skin = self.byKey[skinKey]
  eachFrame(skin, function(frame, index) place(skin, frame, index) end, only)
end

-- Helpers that draw on a skinned frame (portraits, indicators) add fn(skin, frame, index) here.
UF.restylers = {}

-- Look only: what the `hooks` re-run after Blizzard repaints a frame.
function UF:Restyle(skinKey, only)
  local skin = self.byKey[skinKey]
  if not skin or not self.db or not moduleOn(skin) then return end
  eachFrame(skin, function(frame, index)
    local state = skin.select and skin.select(frame, index)
    applyRegions(skin, frame, index, state)
    applyPieces(skin, frame, index, state)
    applyOptionPieces(skin, frame)
    applyOptionHides(skin, index)
    applyAlpha(skin, frame)
    for _, fn in ipairs(UF.restylers) do fn(skin, frame, index) end
  end, only)
end

local function eachSkinWith(option, fn)
  for _, skin in ipairs(UF.skins) do
    if UF:Default(skin.key, "options." .. option) ~= nil then fn(skin) end
  end
end

local function combatChanged(inCombat)
  UF.inCombat = inCombat
  if not UF.enabled then return end
  eachSkinWith("fadeOutOfCombat", function(skin)
    eachFrame(skin, function(frame) applyAlpha(skin, frame) end)
  end)
end

ns:RegisterEvent("PLAYER_REGEN_DISABLED", function() combatChanged(true) end)
ns:RegisterEvent("PLAYER_REGEN_ENABLED", function() combatChanged(false) end)
ns:RegisterEvent("GROUP_ROSTER_UPDATE", function()
  if UF.enabled then eachSkinWith("hideInRaid", function(skin) UF:Place(skin.key) end) end
end)
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
  ns:RegisterEvent(event, function()
    if UF.enabled then eachSkinWith("hideInArena", function(skin) UF:Place(skin.key) end) end
  end)
end

-- `pinned` skins snap back whenever any code re-anchors them, since more Blizzard
-- paths move castbars and party pets than can be hooked by name.
local pinnedFrames = setmetatable({}, { __mode = "k" })
local function pin(skin)
  if not skin.pinned then return end
  eachFrame(skin, function(frame, index)
    if pinnedFrames[frame] then return end
    pinnedFrames[frame] = true
    hooksecurefunc(frame, "SetPoint", function()
      if not placing then place(skin, frame, index) end
    end)
  end)
end

function UF:Restack()
  for _, skin in ipairs(self.skins or {}) do
    if skin.stack then self:Place(skin.key) end
  end
end

-- Any watched bar showing or hiding re-stacks the bars above it.
local watched = {}
local function watchStack(skin)
  local frame = skin.watch and _G[skin.watch]
  if not frame or watched[frame] then return end
  watched[frame] = true
  local function restack() if UF.enabled then UF:Restack() end end
  frame:HookScript("OnShow", restack)
  frame:HookScript("OnHide", restack)
end

function UF:Apply(skinKey)
  local skin = self.byKey[skinKey]
  if not skin or not self.db or not moduleOn(skin) then return end
  installHooks(skin)
  installSharedHooks()
  pin(skin)
  watchStack(skin)
  self:Restyle(skinKey)
  self:Place(skinKey)
end

function UF:ApplyAll()
  for _, skin in ipairs(self.skins) do self:Apply(skin.key) end
end

-- Blizzard's unlock (right-click "Unlock Frame") would let its drag fight our placement.
local LOCKS = { "PlayerFrame_SetLocked", "TargetFrame_SetLocked", "FocusFrame_SetLock" }

local function keepLocked()
  for _, fname in ipairs(LOCKS) do
    if type(_G[fname]) == "function" then
      hooksecurefunc(fname, function(locked)
        if locked then return end
        ns.Secure:Run("relock:" .. fname, function() _G[fname](true) end)
      end)
    end
  end
end

function UF:OnEnable()
  keepLocked()
  self.inCombat = InCombatLockdown() and true or false
  self.enabled = true
  self:ApplyAll()
end

function UF:OnProfileChanged()
  if self.enabled then self:ApplyAll() end
end

ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if not UF.enabled then return end
  for _, skin in ipairs(UF.skins) do
    if skin.loadOnDemand == addon then UF:Apply(skin.key) end
  end
end)
