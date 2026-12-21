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

local function castbarSkin(key, f, w, h, icon, point, placeHooks)
  return {
    key = key,
    frame = f,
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
          texcoord = { 0.0009765625, 0.4130859375, 0.3671875, 0.41796875 }, size = { w + 2, h + 2 },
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
          size = { w + 4, h + 4 }, point = { "CENTER", "$parent", "CENTER", 0, 0 },
        },
        [f .. "Flash"] = {
          texture = ART, texcoord = { 0.0009765625, 0.4169921875, 0.2421875, 0.30078125 },
          size = { w + 2, h + 2 }, point = { "CENTER", "$parent", "CENTER", 0, 0 },
        },
        [f .. "Spark"] = {
          texture = ART, texcoord = { 0.076171875, 0.0859375, 0.796875, 0.9140625 }, size = { 6, h + 4 },
        },
        [f .. "Icon"] = { size = { icon, icon }, point = { "RIGHT", "$parent", "LEFT", -7, 0 } },
        [f .. "BorderShield"] = {
          texture = ART, texcoord = { 0.000976562, 0.0742188, 0.796875, 0.970703 },
          size = { icon * 1.25, icon * 1.43 }, point = { "CENTER", f .. "Icon", "CENTER", 0, -2.25 },
        },
      },
      bars = { [f] = { texture = "Castbar\\CastingBarStandard2", color = { 1, 1, 1 } } },
      texts = { [f .. "Text"] = { point = { "TOP", "$parent", "BOTTOM", 0, -2 } } },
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
