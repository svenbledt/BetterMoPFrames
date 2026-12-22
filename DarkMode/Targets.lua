-- What dark mode tints, mapped from DragonUI's Darken* functions to the art this addon draws on 5.4.8.
local _, ns = ...

local Register = ns.DarkMode.Register

local function regions(frame, keep)
  if not (frame and frame.GetRegions) then return end
  for _, region in ipairs({ frame:GetRegions() }) do
    if region:GetObjectType() == "Texture" and keep(region) then ns.DarkMode.Paint(region) end
  end
end

-- Every piece a skin built (frame borders, backgrounds, corner and elite art); its regions are Blizzard's.
local function pieces(key, paint, unitFrame)
  local skin = ns.UF.byKey[key]
  for _, built in pairs(skin and skin.built or {}) do
    for _, tex in pairs(built) do paint(tex, unitFrame) end
  end
end

-- DarkenUnitFrameBorders: player, target, focus, their targets, pet, party, party pets, boss.
local UNIT = { "player", "target", "focus", "targettarget", "focustarget", "pet", "party", "partypet", "boss" }
for _, key in ipairs(UNIT) do
  Register({ key }, function(paint) pieces(key, paint, true) end)
end

-- DarkenCastbarBorders: border, background and shield, never the fill, spark, flash or icon.
local CASTBARS = { castbar = "CastingBarFrame", petcastbar = "PetCastingBarFrame",
  targetcastbar = "TargetFrameSpellBar", focuscastbar = "FocusFrameSpellBar" }
for key, name in pairs(CASTBARS) do
  Register({ key }, function(paint)
    pieces(key, paint)
    paint(_G[name .. "Border"])
    paint(_G[name .. "BorderShield"])
  end)
end

-- DarkenMainBarArt: the gryphon caps.
Register({ "mainbarart" }, function(paint) pieces("mainbarart", paint) end)

-- DarkenXPRepBorders: the retail frame over each bar (OVERLAY), not its track or fill.
local function xpFrame(region)
  local path = region:GetTexture()
  return type(path) == "string" and path:lower():find("uiexperiencebar", 1, true) ~= nil
    and region:GetDrawLayer() == "OVERLAY"
end
Register({ "xpbar", "repbar" }, function()
  for _, name in ipairs({ "MainMenuExpBar", "ReputationWatchBar", "ReputationWatchStatusBar" }) do
    regions(_G[name], xpFrame)
  end
end)

-- DarkenActionButtonBorders / Stance / Pet: our border and slot art (ActionBars/Buttons.lua), not the icon.
local function buttonArt(paint)
  for _, art in pairs(ns.Buttons and ns.Buttons.art or {}) do
    paint(art.frame)
    paint(art.slot)
  end
end
Register({ "buttons", "mainbar", "bottomleft", "bottomright", "right", "right2", "stancebar", "petbar" }, buttonArt)
if ns.Buttons then
  hooksecurefunc(ns.Buttons, "Refresh", function() if ns.DarkMode.applied then buttonArt(ns.DarkMode.Paint) end end)
end

-- DarkenMicroMenuBorders: the button backgrounds (ActionBars/MicroArt.lua), never the icon states.
local MICRO = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton",
  "QuestLogMicroButton", "GuildMicroButton", "PVPMicroButton", "LFDMicroButton", "CompanionsMicroButton",
  "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton" }
Register({ "micromenu" }, function(paint)
  for _, name in ipairs(MICRO) do
    local button = _G[name]
    if button then paint(button.bmfBG) end
  end
end)

-- DarkenBagBorders: each bag slot's ring and background. The backpack's border is baked into its icon.
local BAGS = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }
Register({ "bags" }, function(paint)
  for _, name in ipairs(BAGS) do
    local slot = _G[name]
    if slot then
      paint(slot.bmfBG)
      paint(slot.bmfRing)
    end
  end
end)

-- DarkenMinimapBorders / DarkenAddonButtonBorders: the round border, the zone bar, the collector's ring.
local function background(region) return region:GetDrawLayer() == "BACKGROUND" end
Register({ "minimap" }, function(paint)
  local ui = ns.MinimapUI
  if ui then
    paint(ui.border)
    regions(ui.bar, background)
  end
  regions(_G["BetterMoPFramesMinimapCollectorToggle"], background)
end)

-- The swing timer registers its chrome with DragonUI's dark mode: background and border, not the fill.
local SWING = { swingMain = "BetterMoPFramesSwingMainHand", swingOff = "BetterMoPFramesSwingOffHand",
  swingRanged = "BetterMoPFramesSwingRanged" }
for key, name in pairs(SWING) do
  Register({ key }, function()
    local bar = _G[name]
    local fill = bar and bar.GetStatusBarTexture and bar:GetStatusBarTexture()
    regions(bar, function(region)
      local layer = region:GetDrawLayer()
      return region ~= fill and (layer == "BACKGROUND" or layer == "OVERLAY")
    end)
  end)
end


-- BetterBlizzFrames' extra dark-mode targets (package E): the same tint on art this addon or Blizzard draws.
local DarkMode = ns.DarkMode
local function painting() return DarkMode.applied end

-- Party castbars: the small castbar template's Border and BorderShield (CastingBarFrame.xml 18414).
Register({ "partycastbar" }, function(paint)
  pieces("partycastbar", paint)
  for i = 1, 4 do
    paint(_G["BetterMoPFramesPartyCastbar" .. i .. "Border"])
    paint(_G["BetterMoPFramesPartyCastbar" .. i .. "BorderShield"])
  end
end)

-- Breath, fatigue and feign-death timer bars (MirrorTimer.xml 18414).
Register(nil, function(paint)
  for i = 1, 3 do paint(_G["MirrorTimer" .. i .. "Border"]) end
end)

-- The buff collapse arrow (Buffs/) and the tracker's header art (Tracker/).
Register({ "buffs" }, function(paint)
  local toggle = _G["BetterMoPFramesBuffToggle"]
  if toggle then paint(toggle.tex) end
end)
Register({ "tracker" }, function(paint)
  if ns.TrackerUI then paint(ns.TrackerUI.header) end
end)

-- Retail buff borders on target, focus and player buffs; debuff and enchant borders carry a colour and stay.
local function auraBorders(paint)
  if not DarkMode:Opt("auras") then return end
  for button, border in pairs(ns.AuraBorders or {}) do
    local name = button:GetName() or ""
    if not name:find("Debuff", 1, true) and not name:find("TempEnchant", 1, true) then paint(border) end
  end
end
Register({ "target", "focus", "buffs" }, auraBorders)

-- Nameplate bar and castbar frames (Nameplates/ slices) and the combo points' empty sockets.
local function plate(paint, p)
  for _, slice in ipairs({ p.bg or {}, p.castFrame or {} }) do
    for i = 1, 9 do paint(slice[i]) end
  end
  for _, point in ipairs(p.combo or {}) do paint(point) end
end
local function plates(paint)
  if not DarkMode:Opt("nameplates") or not ns.Nameplates then return end
  for _, p in pairs(ns.Nameplates.plates) do plate(paint, p) end
end
Register({ "plateEnemy", "plateFriendly", "plateCast" }, plates)

ns:RegisterEvent("PLAYER_LOGIN", function()
  for _, fn in ipairs({ "TargetFrame_UpdateAuras", "BuffFrame_UpdateAllBuffAnchors" }) do
    if type(_G[fn]) == "function" then
      hooksecurefunc(fn, function() if painting() then auraBorders(DarkMode.Paint) end end)
    end
  end
  if ns.PlateStyle then
    hooksecurefunc(ns.PlateStyle, "Apply", function(_, p)
      if painting() and DarkMode:Opt("nameplates") and p then plate(DarkMode.Paint, p) end
    end)
  end
end)
