-- Class or spec portraits and mirrored portraits on the unit-frame skins. Blizzard redraws
-- every portrait through UnitFramePortrait_Update (FrameXML-18414 UnitFrame.lua), so we follow it.
local _, ns = ...

local UF = ns.UF
local CIRCLES = "Interface\\TargetingFrame\\UI-Classes-Circles"

local CLASS = { { value = "default", label = "Default" }, { value = "class", label = "Class icon" } }
local SPEC = { CLASS[1], CLASS[2], { value = "spec", label = "Spec icon" } }

local owners = setmetatable({}, { __mode = "k" })
local drawn = setmetatable({}, { __mode = "k" })

local function specIcon()
  local spec = GetSpecialization()
  if not spec then return nil end
  local _, _, _, icon = GetSpecializationInfo(spec)
  return icon
end

-- Returns texcoords when it drew our own art, nil when the unit keeps Blizzard's portrait.
local function drawArt(tex, unit, mode)
  if mode == "default" or not UnitIsPlayer(unit) then return nil end
  local icon = mode == "spec" and UnitIsUnit(unit, "player") and specIcon()
  if icon then
    SetPortraitToTexture(tex, icon)
    return 0, 1, 0, 1
  end
  local _, class = UnitClass(unit)
  local c = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
  if not c then return nil end
  tex:SetTexture(CIRCLES)
  return c[1], c[2], c[3], c[4]
end

local function update(skin, frame)
  local tex, unit = frame.portrait, frame.unit
  local mode = UF:Get(skin.key, "options.portrait")
  if not (tex and unit and mode) then return end
  local flip = UF:Get(skin.key, "options.flipPortrait") == true
  local l, r, t, b = drawArt(tex, unit, mode)
  local ours = l ~= nil
  if not ours then
    if drawn[tex] == "art" then SetPortraitTexture(tex, unit) end
    l, r, t, b = 0, 1, 0, 1
  end
  if flip then l, r = r, l end
  if ours or flip or drawn[tex] then tex:SetTexCoord(l, r, t, b) end
  drawn[tex] = (ours and "art") or (flip and "flip") or nil
end

local hooked = false
UF.restylers[#UF.restylers + 1] = function(skin, frame)
  if UF:Default(skin.key, "options.portrait") == nil then return end
  owners[frame] = skin
  if not hooked and type(UnitFramePortrait_Update) == "function" then
    hooked = true
    hooksecurefunc("UnitFramePortrait_Update", function(f)
      if owners[f] then update(owners[f], f) end
    end)
  end
  update(skin, frame)
end

ns:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED", function()
  if UF.enabled then UF:Restyle("player") end
end)

local FLIPPABLE = { target = true, focus = true, targettarget = true, focustarget = true }

for _, key in ipairs({ "player", "target", "focus", "targettarget", "focustarget", "party" }) do
  local d = UF.byKey[key].defaults
  d.options = d.options or {}
  d.options.portrait = "default"
  local entries = { { key = "options.portrait", kind = "select", label = "Portrait",
    choices = key == "player" and SPEC or CLASS, group = "features", scope = "look" } }
  if FLIPPABLE[key] then
    d.options.flipPortrait = false
    entries[2] = { key = "options.flipPortrait", kind = "check", label = "Flip portrait", group = "features", scope = "look" }
  end
  ns.Settings:Register(key, entries)
end
