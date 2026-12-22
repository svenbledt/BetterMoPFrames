local _, ns = ...

local ART = "Castbar\\uicastingbar2x"

-- 5.4.8 castbar flags: channeling/casting while active; a failed cast fades with
-- flash unset, a finished one fades with flash set.
local function castState(bar)
  if bar.channeling then return "channel" end
  if bar.casting then return nil end
  if bar.fadeOut and not bar.flash then return "failed" end
  return nil
end

-- A name with "$i" makes one skin over four numbered bars (the party castbars).
local function castbarSkin(key, f, w, h, icon, point, placeHooks)
  local instances = f:find("$i", 1, true) and { pattern = (f:gsub("%$i", "%%d")), count = 4 } or nil
  return {
    key = key,
    frame = not instances and f or nil,
    instances = instances,
    hooks = { "CastingBarFrame_OnEvent" },
    placeHooks = placeHooks,
    pinned = true,
    select = castState,
    defaults = {
      size = { w, h },
      point = point,
      pieces = {
        background = {
          layer = "BACKGROUND", sublevel = 1, texture = ART,
          texcoord = { 0.0009765625, 0.4130859375, 0.3671875, 0.41796875 }, grow = { 2, 2 },
          point = { "CENTER", "$parent", "CENTER", 0, 0 },
        },
      },
      variants = {
        channel = { bars = { [f] = { texture = "Castbar\\CastingBarChannel" } } },
        failed = { bars = { [f] = { texture = "Castbar\\CastingBarInterrupted2" } } },
      },
      regions = {
        [f .. "Border"] = {
          texture = ART, texcoord = { 0.412109375, 0.828125, 0.001953125, 0.060546875 },
          grow = { 4, 4 }, point = { "CENTER", "$parent", "CENTER", 0, 0 },
        },
        [f .. "Flash"] = {
          texture = ART, texcoord = { 0.0009765625, 0.4169921875, 0.2421875, 0.30078125 },
          grow = { 2, 2 }, point = { "CENTER", "$parent", "CENTER", 0, 0 },
        },
        [f .. "Spark"] = {
          texture = ART, texcoord = { 0.076171875, 0.0859375, 0.796875, 0.9140625 }, size = { 6, h + 4 },
        },
        [f .. "Icon"] = { size = { icon, icon }, point = { "RIGHT", "$parent", "LEFT", -7, 0 }, hidden = false },
        [f .. "BorderShield"] = {
          texture = ART, texcoord = { 0.000976562, 0.0742188, 0.796875, 0.970703 },
          size = { icon * 1.25, icon * 1.43 }, point = { "CENTER", f .. "Icon", "CENTER", 0, -2.25 },
        },
      },
      bars = { [f] = { texture = "Castbar\\CastingBarStandard2", color = { 1, 1, 1 } } },
      texts = { [f .. "Text"] = { point = { "TOP", "$parent", "BOTTOM", 0, -2 } } },
      options = { timer = true },
    },
  }
end

-- Blizzard re-anchors the player and pet castbars from these (vehicle: under the player frame).
local bottom = { "CENTER", "UIParent", "BOTTOM", 0, 245 }
local moved = { "UIParent_ManageFramePositions", "PlayerFrame_AttachCastBar", "PlayerFrame_DetachCastBar" }
ns.Settings:RegisterMovable(castbarSkin("castbar", "CastingBarFrame", 256, 16, 20, bottom, moved), "screen", "Player castbar")
ns.Settings:RegisterMovable(castbarSkin("petcastbar", "PetCastingBarFrame", 256, 16, 20, bottom, moved), "screen", "Pet castbar")

-- Target_Spellbar_AdjustPosition moves these under the auras on every aura update.
ns.Settings:RegisterMovable(castbarSkin("targetcastbar", "TargetFrameSpellBar", 150, 10, 20,
  { "TOPLEFT", "TargetFrame", "BOTTOMLEFT", 5, -20 }, { "Target_Spellbar_AdjustPosition" }), "attached", "Target castbar")
ns.Settings:RegisterMovable(castbarSkin("focuscastbar", "FocusFrameSpellBar", 150, 10, 20,
  { "TOPLEFT", "FocusFrame", "BOTTOMLEFT", 5, -20 }, { "Target_Spellbar_AdjustPosition" }), "attached", "Focus castbar")

-- 5.4.8 party frames have no castbar: one per member from Blizzard's own small castbar
-- template, driven by its CastingBarFrame code, so it behaves like the target castbar.
local PARTY = "BetterMoPFramesPartyCastbar"
local party = castbarSkin("partycastbar", PARTY .. "$i", 120, 10, 16,
  { "LEFT", "PartyMemberFrame$i", "RIGHT", 24, 0 })
party.defaults.options.timer = false
ns.Settings:RegisterMovable(party, "attached", "Party castbars")

local PLAYER_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED" }

ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if addon ~= "BetterMoPFrames" or _G[PARTY .. 1] then return end
  for i = 1, 4 do
    local bar = CreateFrame("StatusBar", PARTY .. i, _G["PartyMemberFrame" .. i] or UIParent, "SmallCastingBarFrameTemplate")
    for _, event in ipairs(PLAYER_EVENTS) do bar:UnregisterEvent(event) end
    CastingBarFrame_OnLoad(bar, "party" .. i, false, true)
    bar.showCastbar = false
    bar:Hide()
  end
end)

local function castbarEntries(key, f, attached)
  local entries = {
    { key = "size", index = 1, kind = "slider", label = "Width", min = 100, max = 400, step = 1, group = "castbar", scope = "place" },
    { key = "size", index = 2, kind = "slider", label = "Height", min = 8, max = 30, step = 1, group = "castbar", scope = "place" },
    { key = "regions." .. f .. "Icon.hidden", invert = true, kind = "check", label = "Show icon", group = "castbar", scope = "look" },
    { key = "options.timer", kind = "check", label = "Show timer", group = "castbar", scope = "look" },
  }
  if attached then
    entries[#entries + 1] = { key = "point", index = 4, kind = "slider", label = "Offset X", min = -100, max = 100, step = 1,
      group = "castbar", scope = "place" }
    entries[#entries + 1] = { key = "point", index = 5, kind = "slider", label = "Offset Y", min = -100, max = 50, step = 1,
      group = "castbar", scope = "place" }
  end
  ns.Settings:Register(key, entries)
end

local CASTBARS = {
  castbar = "CastingBarFrame", petcastbar = "PetCastingBarFrame",
  targetcastbar = "TargetFrameSpellBar", focuscastbar = "FocusFrameSpellBar",
}
for key, f in pairs(CASTBARS) do castbarEntries(key, f, key == "targetcastbar" or key == "focuscastbar") end
castbarEntries("partycastbar", PARTY .. "$i", true)

-- Remaining cast time, right-aligned in the bar; 5.4.8 bars keep value/maxValue on the frame.
local timers = {}

function ns.UF.CastbarTimer(bar)
  return timers[bar]
end

local function addTimer(key, bar)
  local text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  text:SetPoint("RIGHT", bar, "RIGHT", -4, 0)
  timers[bar] = text
  bar:HookScript("OnUpdate", function(self)
    local left
    if ns.UF:Get(key, "options.timer") then
      if self.casting and self.maxValue and self.value then
        left = self.maxValue - self.value
      elseif self.channeling and self.value then
        left = self.value
      end
    end
    text:SetText(left and string.format("%.1f", left) or "")
  end)
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  for key, f in pairs(CASTBARS) do
    local bar = _G[f]
    if bar and not timers[bar] then addTimer(key, bar) end
  end
  for i = 1, 4 do
    local bar = _G[PARTY .. i]
    if bar and not timers[bar] then addTimer("partycastbar", bar) end
  end
end)
