-- The settings each skin offers, declared once. The options window and the editor's
-- per-frame panel both build their rows from this list; values live in UF:Get/UF:Set.
local _, ns = ...

local Settings = { entries = {}, order = {} }
ns.Settings = Settings

function Settings:Register(skinKey, entries)
  assert(ns.UF.byKey[skinKey], "settings for unknown skin " .. tostring(skinKey))
  local list = self.entries[skinKey]
  if not list then
    list = {}
    self.entries[skinKey] = list
    self.order[#self.order + 1] = skinKey
  end
  for _, entry in ipairs(entries) do
    assert(ns.UF:Default(skinKey, entry.key) ~= nil, "setting " .. skinKey .. "." .. tostring(entry.key) .. " has no default")
    list[#list + 1] = entry
  end
end

function Settings:For(skinKey)
  return self.entries[skinKey] or {}
end

function Settings:Keys()
  return self.order
end

-- entry.index edits one element of a list value (size, point offsets);
-- entry.invert shows a "hidden" flag as "Show ...".
function Settings:Read(skinKey, entry)
  local value = ns.UF:Get(skinKey, entry.key)
  if entry.index and type(value) == "table" then value = value[entry.index] end
  if entry.invert then value = not value end
  return value
end

function Settings:Write(skinKey, entry, value)
  if entry.invert then value = not value end
  if entry.index then
    local list = {}
    for i, v in ipairs(ns.UF:Get(skinKey, entry.key)) do list[i] = v end
    list[entry.index] = value
    value = list
  end
  ns.UF:Set(skinKey, entry.key, value, entry.scope)
end

-- Marks a skin as an editor box ("screen", "attached" or "group"), gives it a
-- scale default and registers the position settings once it is registered.
local KINDS = { screen = true, attached = true, group = true }

function Settings.Movable(skin, kind, label)
  assert(KINDS[kind] and type(label) == "string", "skin " .. tostring(skin.key) .. ": movable needs a kind and a label")
  skin.movable, skin.label = kind, label
  skin.defaults = skin.defaults or {}
  if skin.defaults.scale == nil then skin.defaults.scale = 1 end
  if kind == "group" and skin.defaults.groupPoint == nil then skin.defaults.groupPoint = false end
  return skin
end

function Settings:RegisterMovable(skin, kind, label)
  ns.UF:RegisterSkin(self.Movable(skin, kind, label))
  self:Register(skin.key, self.PositionEntries())
end

local function ensure(tbl, key)
  tbl[key] = tbl[key] or {}
  return tbl[key]
end

-- texts = { health, power, name, level } (Blizzard font string names, any may be nil).
-- Fills the defaults the entries need, then registers them.
function Settings:RegisterText(skinKey, texts)
  local d = ns.UF.byKey[skinKey].defaults
  d.texts, d.options = d.texts or {}, d.options or {}
  if d.options.fontSize == nil then d.options.fontSize = 0 end
  if d.options.font == nil then d.options.font = "" end
  local choices = {}
  for i, f in ipairs(ns.UF.TEXT_FORMATS) do choices[i] = { value = f[1], label = f[2] } end
  local entries = {}
  for _, which in ipairs({ { "health", "Health text" }, { "power", "Power text" } }) do
    local name = texts[which[1]]
    if name then
      local t = ensure(d.texts, name)
      t.format = t.format or "short"
      entries[#entries + 1] = { key = "texts." .. name .. ".format", kind = "select", label = which[2],
        choices = choices, group = "text", scope = "look" }
    end
  end
  for _, which in ipairs({ { "name", "Hide name" }, { "level", "Hide level" } }) do
    local name = texts[which[1]]
    if name then
      local t = ensure(d.texts, name)
      if t.hidden == nil then t.hidden = false end
      entries[#entries + 1] = { key = "texts." .. name .. ".hidden", kind = "check", label = which[2],
        group = "text", scope = "look" }
    end
  end
  entries[#entries + 1] = { key = "options.fontSize", kind = "slider", label = "Text size", min = 0, max = 18,
    step = 1, zeroLabel = "Default", group = "text", scope = "look" }
  entries[#entries + 1] = { key = "options.font", kind = "select", label = "Font", choices = ns.Media.Choices("font", "Default"),
    group = "text", scope = "look" }
  self:Register(skinKey, entries)
end

local NAME_LAYOUTS = {
  { value = "default", label = "Default" }, { value = "center", label = "Centred" },
  { value = "mirror", label = "Mirrored" },
}
local OTHER = { LEFT = "RIGHT", RIGHT = "LEFT" }

local function edgePoint(side, bar, x)
  return { "BOTTOM" .. side, bar, "TOP" .. side, side == "LEFT" and x or -x, 1 }
end

-- spec = { name, level, bar, outer = bar end away from the portrait }; centred keeps the level at
-- the outer end, mirrored swaps sides. Only `name` given: just "Hide realm".
function Settings:RegisterNames(skinKey, spec)
  local skin = ns.UF.byKey[skinKey]
  local d = skin.defaults
  d.options = d.options or {}
  local entries = {}
  if spec.bar then
    local inner = OTHER[spec.outer]
    spec.layouts = {
      center = { [spec.name] = { point = { "BOTTOM", spec.bar, "TOP", 0, 1 }, justify = "CENTER" } },
      mirror = {
        [spec.name] = { point = edgePoint(spec.outer, spec.bar, 2), justify = spec.outer },
        [spec.level] = { point = edgePoint(inner, spec.bar, 5) },
      },
    }
    -- Owner 2026-12-22 asked for centred names; other frames keep the stock spot.
    local centred = skinKey == "player" or skinKey == "target" or skinKey == "focus"
    d.options.nameLayout, d.options.nameX, d.options.nameY = centred and "center" or "default", 0, 0
    entries[#entries + 1] = { key = "options.nameLayout", kind = "select", label = "Name position",
      choices = NAME_LAYOUTS, group = "text", scope = "look" }
    entries[#entries + 1] = { key = "options.nameX", kind = "slider", label = "Name offset X", min = -40, max = 40,
      step = 1, group = "text", scope = "look" }
    entries[#entries + 1] = { key = "options.nameY", kind = "slider", label = "Name offset Y", min = -20, max = 20,
      step = 1, group = "text", scope = "look" }
  end
  if spec.level then
    d.options.hideMaxLevel = false
    entries[#entries + 1] = { key = "options.hideMaxLevel", kind = "check", label = "Hide level at max level",
      group = "text", scope = "look" }
  end
  d.options.hideRealm = true
  entries[#entries + 1] = { key = "options.hideRealm", kind = "check", label = "Hide realm", group = "text", scope = "look" }
  skin.names = spec
  self:Register(skinKey, entries)
end

local COLOR_MODES = {
  { value = "fixed", label = "Default" }, { value = "class", label = "Class" },
  { value = "reaction", label = "Reaction" },
}

local OWNER_MODE = { value = "owner", label = "Player's class" }

-- owner: also offer the player's class colour (pet frames).
function Settings:RegisterColor(skinKey, healthBar, nameText, owner)
  local d = ns.UF.byKey[skinKey].defaults
  local entries = {}
  if healthBar then
    local bar = ensure(ensure(d, "bars"), healthBar)
    bar.colorMode = bar.colorMode or "fixed"
    local choices = COLOR_MODES
    if owner then
      choices = {}
      for i, c in ipairs(COLOR_MODES) do choices[i] = c end
      choices[#choices + 1] = OWNER_MODE
    end
    entries[#entries + 1] = { key = "bars." .. healthBar .. ".colorMode", kind = "select", label = "Health colour",
      choices = choices, group = "color", scope = "look" }
    d.options = d.options or {}
    if d.options.barTexture == nil then d.options.barTexture = "" end
    entries[#entries + 1] = { key = "options.barTexture", kind = "select", label = "Bar texture",
      choices = ns.Media.Choices("statusbar", "Frame art"), group = "color", scope = "look" }
  end
  if nameText then
    local t = ensure(ensure(d, "texts"), nameText)
    if t.classColor == nil then t.classColor = false end
    entries[#entries + 1] = { key = "texts." .. nameText .. ".classColor", kind = "check", label = "Class-coloured name",
      group = "color", scope = "look" }
  end
  self:Register(skinKey, entries)
end

local HIDES = {
  { "pvp", "hidePvP", "Hide PvP icon" },
  { "restCombat", "hideRestCombat", "Hide rest/combat icons" },
  { "statusGlow", "hideStatusGlow", "Hide portrait glow" },
  { "group", "hideGroup", "Hide group number" },
  { "leader", "hideLeader", "Hide leader and guide icons" },
  { "nameBackground", "hideNameBackground", "Hide name background" },
  { "combatGlow", "hideCombatGlow", "Hide combat glow" },
  { "debuffs", "hideDebuffs", "Hide debuffs" },
  { "role", "hideRoles", "Hide role icons" },
  { "aggro", "hideAggro", "Hide aggro highlight" },
}

local FRAME_HIDES = {
  { "hideAlways", "Hide these frames" }, { "hideInRaid", "Hide in raid" }, { "hideInArena", "Hide in arena" },
}

-- spec = { pvp = {names}, restCombat = {names}, statusGlow = {names}, role = {names}, aggro = {names},
-- elite = {piece keys}, hideAlways/hideInRaid/hideInArena = true }. Every unit frame also gets "Fade out of combat".
function Settings:RegisterVisibility(skinKey, spec)
  local skin = ns.UF.byKey[skinKey]
  local d = skin.defaults
  d.options = d.options or {}
  local known = {}
  for _, n in ipairs(ns.Names:Expand()) do known[n] = true end
  local entries = {}
  for _, h in ipairs(HIDES) do
    local names = spec[h[1]]
    if names then
      for _, n in ipairs(names) do
        assert(known[n:gsub("%$i", "1")], "skin " .. skinKey .. ": unregistered name " .. n)
      end
      skin.optionHides = skin.optionHides or {}
      skin.optionHides[h[2]] = names
      if d.options[h[2]] == nil then d.options[h[2]] = false end
      entries[#entries + 1] = { key = "options." .. h[2], kind = "check", label = h[3], group = "visibility", scope = "look" }
    end
  end
  if spec.elite then
    skin.optionPieces = { hideElite = spec.elite }
    d.options.hideElite = false
    entries[#entries + 1] = { key = "options.hideElite", kind = "check", label = "Hide elite dragon",
      group = "visibility", scope = "look" }
  end
  for _, h in ipairs(FRAME_HIDES) do
    if spec[h[1]] then
      if d.options[h[1]] == nil then d.options[h[1]] = false end
      entries[#entries + 1] = { key = "options." .. h[1], kind = "check", label = h[2], group = "visibility",
        scope = "place" }
    end
  end
  if d.options.fadeOutOfCombat == nil then d.options.fadeOutOfCombat = false end
  entries[#entries + 1] = { key = "options.fadeOutOfCombat", kind = "check", label = "Fade out of combat",
    group = "visibility", scope = "look" }
  self:Register(skinKey, entries)
end

-- Buttons per row and the gap between buttons, for `layout` skins.
function Settings:RegisterLayout(skinKey, maxColumns)
  self:Register(skinKey, {
    { key = "layout.columns", kind = "slider", label = "Buttons per row", min = 1, max = maxColumns, step = 1,
      group = "position", scope = "place" },
    { key = "layout.spacing", kind = "slider", label = "Spacing", min = 0, max = 10, step = 1,
      group = "position", scope = "place" },
  })
end

function Settings.PositionEntries()
  return {
    { key = "scale", kind = "slider", label = "Scale", min = 0.5, max = 2, step = 0.05,
      group = "position", scope = "place" },
  }
end
