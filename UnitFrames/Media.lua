-- ns.Media: fonts and bar textures through LibSharedMedia-3.0 (Libs/, a verbatim copy, LGPL 2.1), so every
-- addon's registered media is offered here. Settings store media names; the file paths the first short
-- lists stored still resolve, so saved profiles and shared strings need no migration.
local _, ns = ...

local LSM = LibStub("LibSharedMedia-3.0")
local Media = { LSM = LSM, listeners = {} }
ns.Media = Media

local LEGACY = {
  font = { ["Fonts\\FRIZQT__.TTF"] = true, ["Fonts\\ARIALN.TTF"] = true, ["Fonts\\MORPHEUS.ttf"] = true,
    ["Fonts\\skurri.ttf"] = true },
  statusbar = { ["Interface\\TargetingFrame\\UI-StatusBar"] = true,
    ["Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar"] = true },
}

-- A name no addon registered is refused: SetFont with a missing file leaves the text unable to draw.
function Media.Valid(kind, value)
  if value == "" then return true end
  if type(value) ~= "string" then return false end
  return LEGACY[kind][value] == true or LSM:IsValid(kind, value) == true
end

function Media.Path(kind, value)
  if type(value) ~= "string" or value == "" then return nil end
  if LEGACY[kind][value] then return value end
  return LSM:Fetch(kind, value, true)
end

-- Re-read on every open, so media another addon registers later shows up.
function Media.Choices(kind, first)
  return function()
    local out = { { value = "", label = first } }
    local field = kind == "font" and "font" or "bar"
    for _, name in ipairs(LSM:List(kind)) do
      out[#out + 1] = { value = name, label = name, [field] = LSM:Fetch(kind, name, true) }
    end
    return out
  end
end

ns.UF:RegisterSkin({ key = "media", module = "Media", label = "Fonts and textures",
  defaults = { options = { font = "", barTexture = "",
    customReaction = false, reactionFriendly = { 0, 1, 0 }, reactionNeutral = { 1, 1, 0 }, reactionHostile = { 1, 0, 0 },
    npcColors = false, npcBoss = { 1, 0.5, 0 }, npcRare = { 0.8, 0.4, 1 }, npcElite = { 1, 0.82, 0 },
    npcMinus = { 0.6, 0.6, 0.6 }, oneClassColor = false, classColor = { 0.3, 0.6, 1 },
    onePowerColor = false, powerColor = { 0, 0.5, 1 },
    raidBackground = false, raidBackgroundColor = { 0.1, 0.1, 0.1 } } } })
ns.Settings:Register("media", {
  { key = "options.font", kind = "select", label = "Font", choices = Media.Choices("font", "Default (each text's own)"),
    group = "text", scope = "look" },
  { key = "options.barTexture", kind = "select", label = "Bar texture (GCD, personal resource, tooltip)",
    choices = Media.Choices("statusbar", "Default"), group = "color", scope = "look" },
})

-- BBF healthbarColor.lua (from BetterBlizzFrames): own colours for bars set to Class or Reaction colour.
local function check(key, label) return { key = "options." .. key, kind = "check", label = label, group = "colors", scope = "look" } end
local function swatch(key, label) return { key = "options." .. key, kind = "color", label = label, group = "colors", scope = "look" } end
ns.Settings:Register("media", {
  check("customReaction", "Own reaction colours"), swatch("reactionFriendly", "Friendly"),
  swatch("reactionNeutral", "Neutral"), swatch("reactionHostile", "Hostile"),
  check("npcColors", "Colour NPCs by rank"), swatch("npcBoss", "Boss"), swatch("npcRare", "Rare elite"),
  swatch("npcElite", "Elite"), swatch("npcMinus", "Minor"),
  check("oneClassColor", "One colour for every class"), swatch("classColor", "Class colour"),
  check("onePowerColor", "One colour for every power (flat textures)"), swatch("powerColor", "Power colour"),
  check("raidBackground", "Raid-style frame background colour"), swatch("raidBackgroundColor", "Background"),
})

local function colorOpt(key)
  local c = ns.UF:Get("media", "options." .. key)
  return type(c) == "table" and { c[1], c[2], c[3] } or nil
end
local function colorsOn(key) return ns.UF.db ~= nil and ns.UF:Get("media", "options." .. key) == true end
local RANK = { worldboss = "npcBoss", rareelite = "npcRare", elite = "npcElite", minus = "npcMinus" }

ns.UF.CustomColors = {
  class = function() if colorsOn("oneClassColor") then return colorOpt("classColor") end end,
  reaction = function(unit)
    if not unit then return nil end
    if colorsOn("npcColors") and not UnitIsPlayer(unit) then
      local rank = RANK[UnitClassification(unit) or ""]
      if rank then return colorOpt(rank) end
    end
    if not colorsOn("customReaction") then return nil end
    local reaction = UnitReaction(unit, "player")
    if not reaction then return nil end
    return colorOpt(reaction >= 5 and "reactionFriendly" or reaction == 4 and "reactionNeutral" or "reactionHostile")
  end,
  power = function() if colorsOn("onePowerColor") then return colorOpt("powerColor") end end,
  raidBackground = function() if colorsOn("raidBackground") then return colorOpt("raidBackgroundColor") end end,
}

function Media.Font(fallback)
  return Media.Path("font", ns.UF:Get("media", "options.font")) or fallback
end

function Media.Bar(fallback)
  return Media.Path("statusbar", ns.UF:Get("media", "options.barTexture")) or fallback
end

-- fn runs now (once the profile is bound) and after every change to the addon-wide media.
function Media.Use(fn)
  Media.listeners[#Media.listeners + 1] = fn
  if ns.UF.db then fn() end
end

local function changed()
  for _, fn in ipairs(Media.listeners) do fn() end
  for _, key in ipairs(ns.Settings:Keys()) do
    if key ~= "media" then ns.UF:Restyle(key) end
  end
end

hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "media" then changed() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() changed() end)
-- A saved name whose addon registers its media late becomes valid then; bursts collapse into one pass.
local later = CreateFrame("Frame")
later:Hide()
later:SetScript("OnUpdate", function(self)
  self:Hide()
  changed()
end)
ns:RegisterEvent("PLAYER_LOGIN", function()
  Media.loggedIn = true
  for _, fn in ipairs(Media.listeners) do fn() end
end)
LSM.RegisterCallback(Media, "LibSharedMedia_Registered", function()
  if Media.loggedIn then later:Show() end
end)
