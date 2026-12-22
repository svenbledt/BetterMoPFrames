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
  defaults = { options = { font = "", barTexture = "" } } })
ns.Settings:Register("media", {
  { key = "options.font", kind = "select", label = "Font", choices = Media.Choices("font", "Default (each text's own)"),
    group = "text", scope = "look" },
  { key = "options.barTexture", kind = "select", label = "Bar texture (GCD, personal resource, tooltip)",
    choices = Media.Choices("statusbar", "Default"), group = "color", scope = "look" },
})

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
