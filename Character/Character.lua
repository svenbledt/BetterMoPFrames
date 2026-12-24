-- DragonUI's character panel (modules/characterpanel/, MIT, (c) NeticSoul) on 5.4.8's own CharacterFrame.
-- 5.4.8 already has the Cata+ stats pane, sidebar tabs, titles, equipment manager and spec portrait that DragonUI
-- rebuilds for 3.3.5, so this restyles them instead; the frame chrome follows DragonflightUI's MoP treatment
-- (ChangeCharacterFrameCata, MIT, (c) Karl-Heinz Schneider). Notes and rulings: docs/2026-12-22-character.md
local _, ns = ...

local CharacterUI = ns:NewModule("CharacterUI", { enabled = true })
ns.CharacterUI = CharacterUI

local BLOCKERS = { "ElvUI", "Tukui", "Aurora" }
function CharacterUI:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function CharacterUI:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.UF:RegisterSkin({ key = "character", module = "CharacterUI", label = "Character window",
  defaults = { options = { portrait = "spec", dark = false, greyModel = true, modelControls = "show", quality = true,
    minQuality = 2, itemLevel = true } } })
ns.Settings:Register("character", {
  { key = "options.portrait", kind = "select", label = "Portrait", group = "features", scope = "look",
    choices = { { value = "spec", label = "Specialization icon" }, { value = "class", label = "Class icon" },
      { value = "character", label = "Character face" } } },
  { key = "options.dark", kind = "check", label = "Dark background", group = "color", scope = "look" },
  { key = "options.greyModel", kind = "check", label = "Grey backdrop behind the model", group = "color",
    scope = "look" },
  { key = "options.modelControls", kind = "select", label = "Model controls", group = "visibility", scope = "look",
    choices = { { value = "show", label = "All" }, { value = "reset", label = "Reset only" },
      { value = "hide", label = "None" } } },
  { key = "options.itemLevel", kind = "check", label = "Item level above the stats", group = "features",
    scope = "look" },
  { key = "options.quality", kind = "check", label = "Item quality borders on slots", group = "features",
    scope = "look" },
  { key = "options.minQuality", kind = "slider", label = "Lowest quality bordered (0 grey, 2 green, 4 epic)", min = 0,
    max = 4, step = 1, group = "features", scope = "look" },
})

function CharacterUI.Opt(key) return ns.UF:Get("character", "options." .. key) end
function CharacterUI.Media(file) return ns.UF.Media("Character\\" .. file) end

-- Each file adds parts: install runs once when its Blizzard addon (nil = FrameXML) is loaded, refresh on settings.
local parts = {}
function CharacterUI.AddPart(part) parts[#parts + 1] = part end

function CharacterUI:Install(addon)
  for _, part in ipairs(parts) do
    if part.addon == addon and not part.done then
      part.done = true
      part.install()
      if part.refresh then part.refresh() end
    end
  end
end

function CharacterUI:Refresh()
  if not self.ready then return end
  for _, part in ipairs(parts) do
    if part.done and part.refresh then part.refresh() end
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if not CharacterUI:Active() or not CharacterFrame then return end
  CharacterUI.ready = true
  CharacterUI:Install(nil)
  if IsAddOnLoaded("Blizzard_TokenUI") then CharacterUI:Install("Blizzard_TokenUI") end
end)
ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if CharacterUI.ready then CharacterUI:Install(addon) end
end)
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "character" then CharacterUI:Refresh() end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() CharacterUI:Refresh() end)

-- Body tint of DragonUI's dark_background: the rock darkens, the streaks fade; insets keep their own ground.
local DARK = { body = 0.45, streak = 0.35 }

local function tint()
  local dark = CharacterUI.Opt("dark")
  local body = dark and DARK.body or 1
  CharacterFrameBg:SetVertexColor(body, body, body)
  CharacterFrameTopTileStreaks:SetAlpha(dark and DARK.streak or 1)
end

-- "spec" is 5.4.8's own CharacterFrame_UpdatePortrait; the other two are drawn after it.
local function portrait()
  local style, p = CharacterUI.Opt("portrait"), CharacterFramePortrait
  if style == "class" then
    local _, class = UnitClass("player")
    local coords = CLASS_ICON_TCOORDS[class]
    if not coords then return end
    p:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
    p:SetTexCoord(unpack(coords))
  elseif style == "character" then
    p:SetTexCoord(0, 1, 0, 1)
    SetPortraitTexture(p, "player")
  end
end

CharacterUI.AddPart({
  install = function()
    ns.Chrome.Apply(CharacterFrame, "PortraitFrameTemplate")
    hooksecurefunc("CharacterFrame_UpdatePortrait", portrait)
  end,
  refresh = function()
    tint()
    CharacterFrame_UpdatePortrait()
  end,
})
