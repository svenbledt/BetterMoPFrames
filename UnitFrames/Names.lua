-- Blizzard 5.4.8 frame, region and function names the skins (unit frames, action bars) may use.
-- Skins reference Blizzard objects only through these strings; Dev/Probe.lua
-- checks each one in game. Probe 2026-12-21: 474 present; 3.3.5-only XP names dropped.
local _, ns = ...

local function each(pattern, count) return { pattern = pattern, count = count } end

local function unitRegions(prefix)
  return {
    prefix, prefix .. "HealthBar", prefix .. "ManaBar",
  }
end

local frames = {}
local function add(list)
  for _, entry in ipairs(list) do frames[#frames + 1] = entry end
end

add(unitRegions("PlayerFrame"))
add({
  "PlayerFrameTexture", "PlayerFrameBackground", "PlayerPortrait", "PlayerName",
  "PlayerLevelText", "PlayerStatusTexture", "PlayerRestIcon", "PlayerAttackIcon",
  "PlayerFrameFlash", "PlayerFrameRoleIcon", "PlayerFrameVehicleTexture", "PlayerFrameHealthBarText",
  "PlayerFrameManaBarText", "PlayerFrameAlternateManaBar", "PlayerFrameGroupIndicator",
  "PlayerPVPIcon", "TargetFrameTextureFramePVPIcon", "FocusFrameTextureFramePVPIcon", "PlayerLeaderIcon", "PlayerMasterIcon", "PlayerRestGlow", "PlayerAttackGlow",
  "PlayerStatusGlow", "PlayerAttackBackground", "PlayerGuideIcon", "PlayerPVPTimerText",
  "TargetFrameTextureFrameLeaderIcon", "FocusFrameTextureFrameLeaderIcon",
  each("TargetFrameToTDebuff%d", 4), each("FocusFrameToTDebuff%d", 4),
  "UnitFramePortrait_Update", "UnitFrameHealPredictionBars_Update",
})

for _, unit in ipairs({ "TargetFrame", "FocusFrame" }) do
  add(unitRegions(unit))
  add({
    unit .. "TextureFrameTexture", unit .. "Background", unit .. "Portrait",
    unit .. "TextureFrameName", unit .. "TextureFrameLevelText", unit .. "NameBackground",
    unit .. "Flash", unit .. "TextureFrameHealthBarText", unit .. "TextureFrameManaBarText",
    unit .. "SpellBar", unit .. "SpellBarBorder", unit .. "SpellBarIcon", unit .. "SpellBarText",
    unit .. "SpellBarBorderShield", unit .. "SpellBarFlash", unit .. "SpellBarSpark", unit .. "TextureFrameDeadText",
  })
  local tot = unit .. "ToT"
  add(unitRegions(tot))
  add({ tot .. "TextureFrameTexture", tot .. "Portrait", tot .. "TextureFrameName", tot .. "Background",
    tot .. "TextureFrameDeadText" })
end

add(unitRegions("PetFrame"))
add({ "PetFrameTexture", "PetPortrait", "PetFrameFlash", "PetName", "PetFrameHealthBarText", "PetFrameManaBarText",
  "PetAttackModeTexture" })

add({
  each("PartyMemberFrame%d", 4), each("PartyMemberFrame%dHealthBar", 4),
  each("PartyMemberFrame%dManaBar", 4), each("PartyMemberFrame%dTexture", 4),
  each("PartyMemberFrame%dPortrait", 4), each("PartyMemberFrame%dName", 4),
  each("PartyMemberFrame%dFlash", 4), each("PartyMemberFrame%dHealthBarText", 4),
  each("PartyMemberFrame%dManaBarText", 4), each("PartyMemberFrame%dPVPIcon", 4), each("PartyMemberFrame%dPetFrame", 4),
  each("PartyMemberFrame%dPetFrameHealthBar", 4), each("PartyMemberFrame%dPetFramePortrait", 4),
  each("PartyMemberFrame%dPetFrameTexture", 4),
  each("PartyMemberFrame%dPetFrameDebuff1", 4),
  each("Boss%dTargetFrame", 5), each("Boss%dTargetFrameHealthBar", 5),
  each("Boss%dTargetFrameManaBar", 5), each("Boss%dTargetFrameTextureFrameTexture", 5),
  each("Boss%dTargetFrameTextureFrameName", 5), each("Boss%dTargetFramePortrait", 5),
  each("Boss%dTargetFrameNameBackground", 5), each("Boss%dTargetFrameBackground", 5),
  each("Boss%dTargetFrameFlash", 5), each("Boss%dTargetFrameTextureFrameLevelText", 5),
  each("Boss%dTargetFrameTextureFrameDeadText", 5), each("Boss%dTargetFrameTextureFrameHealthBarText", 5),
  each("Boss%dTargetFrameTextureFrameManaBarText", 5),
  each("ArenaEnemyFrame%d", 5), each("ArenaEnemyFrame%dHealthBar", 5),
  each("ArenaEnemyFrame%dManaBar", 5), each("ArenaEnemyFrame%dTexture", 5),
  each("ArenaEnemyFrame%dName", 5), each("ArenaEnemyFrame%dClassPortrait", 5),
  -- FrameXML build 18414 (PartyFrameTemplates.xml, Blizzard_ArenaUI.xml, LossOfControlFrame.xml)
  each("PartyMemberFrame%dRoleIcon", 4), "ArenaEnemyFrames", "ArenaPrepFrames", "LossOfControlFrame",
  "CompactRaidFrameManager", "CompactRaidFrameContainer",
})

for _, bar in ipairs({ "CastingBarFrame", "PetCastingBarFrame" }) do
  add({
    bar, bar .. "Border", bar .. "Icon", bar .. "Text", bar .. "Flash",
    bar .. "BorderShield", bar .. "Spark",
  })
end

add({
  "PaladinPowerBar", "MonkHarmonyBar", "WarlockPowerFrame", "ShardBarFrame",
  "BurningEmbersBarFrame", "DemonicFuryBarFrame", "EclipseBarFrame", "PriestBarFrame",
  "RuneFrame", "TotemFrame", "ComboFrame",
})

-- Action bars (ActionBars/), micro menu and bags.
add({
  "MainMenuBar", "MainMenuBarArtFrame", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight",
  "MultiBarLeft", "PetActionBarFrame", "StanceBarFrame",
  each("ActionButton%d", 12), each("MultiBarBottomLeftButton%d", 12), each("MultiBarBottomRightButton%d", 12),
  each("MultiBarRightButton%d", 12), each("MultiBarLeftButton%d", 12),
  each("PetActionButton%d", 10), each("StanceButton%d", 10),
  "MainMenuBarTexture0", "MainMenuBarTexture1", "MainMenuBarTexture2", "MainMenuBarTexture3",
  "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap",
  "MainMenuMaxLevelBar0", "MainMenuMaxLevelBar1", "MainMenuMaxLevelBar2", "MainMenuMaxLevelBar3",
  "ReputationWatchBarTexture0", "ReputationWatchBarTexture1", "ReputationWatchBarTexture2", "ReputationWatchBarTexture3",
  "ReputationXPBarTexture0", "ReputationXPBarTexture1", "ReputationXPBarTexture2", "ReputationXPBarTexture3",
  "StanceBarLeft", "StanceBarMiddle", "StanceBarRight", "SlidingActionBarTexture0", "SlidingActionBarTexture1",
  "MainMenuExpBar", "ReputationWatchBar", "ReputationWatchStatusBar", "MainMenuBarMaxLevelBar",
  "ActionBarUpButton", "ActionBarDownButton", "MainMenuBarPageNumber",
  "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton",
  "QuestLogMicroButton", "GuildMicroButton", "PVPMicroButton", "LFDMicroButton", "CompanionsMicroButton",
  "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton",
  "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
})

-- Micro menu and bag regions ActionBars/MicroArt.lua restyles.
add({ "CharacterMicroButtonFlash", "SpellbookMicroButtonFlash", "TalentMicroButtonFlash",
  "AchievementMicroButtonFlash", "QuestLogMicroButtonFlash", "GuildMicroButtonFlash", "PVPMicroButtonFlash",
  "LFDMicroButtonFlash", "CompanionsMicroButtonFlash", "EJMicroButtonFlash", "StoreMicroButtonFlash",
  "MainMenuMicroButtonFlash" })
add({ "MicroButtonPortrait", "GuildMicroButtonTabard", "PVPMicroButtonTexture", "MainMenuBarPerformanceBar",
  "MainMenuBarBackpackButtonIconTexture", "MainMenuBarBackpackButtonNormalTexture" })
add({ "CharacterBag0SlotIconTexture", "CharacterBag0SlotNormalTexture" })
add({ "CharacterBag1SlotIconTexture", "CharacterBag1SlotNormalTexture" })
add({ "CharacterBag2SlotIconTexture", "CharacterBag2SlotNormalTexture" })
add({ "CharacterBag3SlotIconTexture", "CharacterBag3SlotNormalTexture" })

-- Minimap pieces Minimap/Minimap.lua restyles (TimeManager ones load with Blizzard_TimeManager).
add({ "MinimapCluster", "Minimap", "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag", "MiniMapWorldMapButton",
  "GameTimeFrame", "MinimapZoneTextButton", "MinimapZoneText", "MinimapZoomIn", "MinimapZoomOut",
  "MiniMapTracking", "MiniMapTrackingButton", "MiniMapTrackingIcon", "MiniMapTrackingBackground",
  "MiniMapTrackingButtonBorder", "MiniMapMailFrame", "MiniMapMailBorder", "MiniMapMailIcon",
  "MiniMapInstanceDifficulty", "TimeManagerClockButton", "TimeManagerClockTicker", "MinimapBackdrop" })
-- Queue eye Minimap/QueueEye.lua dresses (QueueStatusFrame.xml, Minimap.lua, 18414).
add({ "QueueStatusMinimapButton", "QueueStatusMinimapButtonBorder", "QueueStatusMinimapButtonIcon",
  "QueueStatusMinimapButtonIconTexture", "EyeTemplate_StartAnimating", "EyeTemplate_StopAnimating" })

-- Chat frames Chat/Chat.lua hooks (5.4.8 builds ChatFrame1-10 in XML).
add({ { pattern = "ChatFrame%d", count = 10 }, { pattern = "ChatFrame%dTab", count = 10 },
  { pattern = "ChatFrame%dEditBox", count = 10 } })
add({ { pattern = "ChatFrame%dBackground", count = 10 }, { pattern = "ChatFrame%dTopLeftTexture", count = 10 },
  { pattern = "ChatFrame%dButtonFrameBackground", count = 10 }, { pattern = "ChatFrame%dButtonFrameUpButton", count = 10 },
  { pattern = "ChatFrame%dButtonFrameDownButton", count = 10 }, { pattern = "ChatFrame%dTabLeft", count = 10 },
  { pattern = "ChatFrame%dTabSelectedMiddle", count = 10 }, { pattern = "ChatFrame%dTabHighlightMiddle", count = 10 },
  { pattern = "ChatFrame%dEditBoxLeft", count = 10 }, { pattern = "ChatFrame%dEditBoxFocusMid", count = 10 } })

-- Our own frames that skins place (created by this addon, so always present).
add({ "BetterMoPFramesGCD", "BetterMoPFramesTooltipAnchor", "BetterMoPFramesBuffAnchor", "BetterMoPFramesEnchantAnchor",
  "BetterMoPFramesLootRollAnchor", "BetterMoPFramesBagster", "BetterMoPFramesMaelstrom" })
-- Icon tweaks (UnitFrames/IconTweaks.lua): TargetFrame.xml and PartyFrameTemplates.xml, build 18414.
add({ "TargetFrameTextureFrameRaidTargetIcon", "TargetFrameTextureFramePetBattleIcon", "TargetFrameTextureFrameQuestIcon",
  "FocusFrameTextureFrameLevelText", "FocusFrameTextureFrameRaidTargetIcon", "FocusFrameTextureFramePetBattleIcon",
  "FocusFrameTextureFrameQuestIcon", each("PartyMemberFrame%dLeaderIcon", 4), each("PartyMemberFrame%dReadyCheck", 4),
  each("PartyMemberFrame%dNotPresentIcon", 4) })
-- Party castbars (UnitFrames/Skins/Castbars.lua), made from SmallCastingBarFrameTemplate at ADDON_LOADED.
add({ each("BetterMoPFramesPartyCastbar%d", 4), each("BetterMoPFramesPartyCastbar%dBorder", 4),
  each("BetterMoPFramesPartyCastbar%dIcon", 4), each("BetterMoPFramesPartyCastbar%dText", 4),
  each("BetterMoPFramesPartyCastbar%dFlash", 4), each("BetterMoPFramesPartyCastbar%dBorderShield", 4),
  each("BetterMoPFramesPartyCastbar%dSpark", 4), "CastingBarFrame_OnLoad" })
-- Combined bag window (Bags/Bagster.lua); FrameXML 18414 names it calls or hooks.
add({ "UpdateContainerFrameAnchors", "IsBagOpen", "CloseAllBags", "CloseBankFrame", "ContainerFrame_UpdateCooldown",
  "SetItemButtonTexture", "SetItemButtonCount", "SetItemButtonDesaturated", "SetItemButtonTextureVertexColor",
  "BANK_BAG", "BANK_BAG_PURCHASE", "BANKSLOTPURCHASE", "BankFrame" })

-- Player auras (Buffs/Buffs.lua) and the quest tracker (Tracker/Tracker.lua); BuffButton%d are made on demand.
add({ "BuffFrame", "ConsolidatedBuffs", "TemporaryEnchantFrame", each("TempEnchant%d", 3), each("TempEnchant%dBorder", 3),
  "BuffFrame_UpdateAllBuffAnchors", "BuffFrame_Update", "DebuffTypeColor", "GetNumLanguages", "GetLanguageByIndex", "ChatEdit_SetLastToldTarget",
  "SubstituteChatMessageBeforeSend", "TemporaryEnchantFrame_Update", "WatchFrame", "WatchFrameHeader", "WatchFrameTitle",
  "WatchFrameCollapseExpandButton", "WatchFrameLines", "WatchFrame_SetLine", "WatchFrame_Collapse", "WatchFrame_Expand",
  "WatchFrame_Update", "MainMenuBarBackpackButton" })

-- Windows Windows/Windows.lua gives retail chrome; load-on-demand ones (talents, macros, journals, PvP) not probed.
for _, w in ipairs({ { "FriendsFrame", true }, { "PVEFrame" }, { "MailFrame", true }, { "MerchantFrame", true },
  { "TimeManagerFrame", true }, { "SpellBookFrame", true }, { "GuildFrame", true } }) do
  for _, s in ipairs({ "", "CloseButton", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
    "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "Bg" }) do
    add({ w[1] .. s })
  end
  if w[2] then add({ w[1] .. "BtnCornerLeft", w[1] .. "BtnCornerRight", w[1] .. "ButtonBottomBorder" }) end
end
add({ "FriendsFrameIcon", "TimeManagerGlobe" })
add({ "GuildFrameTabardBackground", "GuildFrameTabardEmblem", "GuildFrameTabardBorder", "GuildFrame_OnShow",
  each("GuildFrameTab%d", 5), each("GuildFrameTab%dMiddleDisabled", 5) })
for _, strip in ipairs({ { "FriendsFrameTab", 4 }, { "MailFrameTab", 2 }, { "MerchantFrameTab", 2 },
  { "PVEFrameTab", 2 }, { "PlayerTalentFrameTab", 4 } }) do
  add({ each(strip[1] .. "%d", strip[2]), each(strip[1] .. "%dMiddleDisabled", strip[2]) })
end
add({ "PlayerTalentFrame_UpdateTabs" })
add({ each("MirrorTimer%d", 3), each("MirrorTimer%dStatusBar", 3), each("MirrorTimer%dText", 3) })
add({ "LootFrame", "GroupLootContainer", each("LootButton%d", 4), each("LootButton%dNameFrame", 4) })
add({ "BetterMoPFramesLowHealthFlash",
  "BetterMoPFramesPersonalResource", "BetterMoPFramesSwingMainHand", "BetterMoPFramesSwingOffHand",
  "BetterMoPFramesSwingRanged", "BetterMoPFramesKeyBinder" })
-- Blizzard frames the extras (Extras/) hook.
add({ "InterfaceOptionsCameraPanelMaxDistanceSlider", each("ContainerFrame%dMoneyFrameGoldButton", 13),
  each("ContainerFrame%dMoneyFrameSilverButton", 13), each("ContainerFrame%dMoneyFrameCopperButton", 13) })

-- Character window (Character/); the currency tab (Blizzard_TokenUI) loads on demand and is not probed.
for _, s in ipairs({ "", "CloseButton", "Portrait", "PortraitFrame", "TopRightCorner", "TopLeftCorner", "TopBorder",
  "BotLeftCorner", "BotRightCorner", "BottomBorder", "LeftBorder", "RightBorder", "Bg", "TopTileStreaks",
  "BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder", "Inset", "InsetRight" }) do
  add({ "CharacterFrame" .. s })
end
for i = 1, 4 do
  for _, s in ipairs({ "", "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled", "Text" }) do
    add({ "CharacterFrameTab" .. i .. s })
  end
end
for _, s in ipairs({ "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist", "Legs",
  "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand" }) do
  add({ "Character" .. s .. "Slot" })
end
for _, s in ipairs({ "TopLeft", "TopRight", "BotLeft", "BotRight", "Overlay" }) do
  add({ "CharacterModelFrameBackground" .. s })
end
for _, s in ipairs({ "", "ZoomInButton", "ZoomOutButton", "PanButton", "RotateLeftButton", "RotateRightButton",
  "RotateResetButton" }) do
  add({ "CharacterModelFrameControlFrame" .. s })
end
for _, s in ipairs({ "TopLeft", "TopRight", "BottomLeft", "BottomRight", "Left", "Right", "Top", "Bottom", "Bottom2" }) do
  add({ "PaperDollInnerBorder" .. s })
end
for _, s in ipairs({ "", "BgTop", "BgBottom", "BgMiddle", "BgMinimized", "CollapsedIcon", "ExpandedIcon", "NameText",
  "Toolbar", "ToolbarSortUpArrow", "ToolbarSortUpArrowArrow", "ToolbarSortDownArrowArrow", "Stat1" }) do
  add({ each("CharacterStatsPaneCategory%d" .. s, 7) })
end
for _, s in ipairs({ "", "FactionName", "ExpandOrCollapseButton" }) do add({ each("ReputationBar%d" .. s, 15) }) end
add({ "PaperDollFrame", "CharacterModelFrame", "CharacterStatsPane", "ReputationFrame", "ReputationListScrollFrame",
  "ReputationFrameFactionLabel", "ReputationFrameStandingLabel", "ReputationDetailFrame", "ReputationDetailCorner",
  "ReputationDetailCloseButton", "CharacterFrame_UpdatePortrait", "PanelTemplates_TabResize",
  "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab", "PaperDollItemSlotButton_Update", "PaperDollBgDesaturate",
  "SetPaperDollBackground", "ReputationFrame_Update", "FauxScrollFrame_GetOffset", "HybridScrollFrame_GetOffset",
  "CLASS_ICON_TCOORDS", "NUM_FACTIONS_DISPLAYED", "CharacterFrameInsetRight", "CharacterStatsPaneScrollChild",
  "CharacterStatsPaneTop", "CharacterStatsPaneBottom", "CharacterStatsPaneScrollBar",
  "CharacterStatsPaneScrollBarScrollUpButton", "CharacterStatsPaneScrollBarScrollDownButton",
  "PAPERDOLL_STATCATEGORIES", "PaperDollFrame_SetItemLevel", "PaperDollStatTooltip", "PaperDollFrame_UpdateStats",
  "PaperDollFrame_UpdateStatCategory", "PaperDollFrame_CollapseStatCategory", "PaperDoll_UpdateCategoryPositions",
  "PaperDollFrame_UpdateStatScrollChildHeight", "PaperDollTitlesPane_Update",
  "PaperDollEquipmentManagerPane_Update" })
for _, s in ipairs({ "", "ScrollBar", "ScrollBarScrollUpButton", "ScrollBarScrollDownButton" }) do
  add({ "PaperDollTitlesPane" .. s, "PaperDollEquipmentManagerPane" .. s })
end

-- World map (WorldMap/): the windowed map's stock widgets the retail chrome re-anchors.
add({ "WorldMapFrame", "WorldMapDetailFrame", "WorldMapPositioningGuide", "WorldMapFrameMiniBorderLeft",
  "WorldMapFrameMiniBorderRight", "WorldMapFrameTitle", "WorldMapFrameCloseButton", "WorldMapFrameSizeUpButton",
  "WorldMapShowDropDown", "WorldMapTitleButton", "WorldMap_ToggleSizeUp", "WorldMap_ToggleSizeDown",
  "WorldMapFrame_SetOpacity", "WorldMapFrame_Update" })
-- World map extras: player arrow, group pins, zoom layers and the quest list (WorldMapFrame.xml, build 18414).
add({ "WorldMapPlayerLower", "WorldMapPlayerUpper", "WorldMapButton", "WorldMapParty1", "WorldMapRaid1", "WorldMapRaid40",
  "WorldMapUnit_Update", "WorldMapUnit_OnEnter", "WorldMapTooltip", "WorldMapBlobFrame", "WorldMapPOIFrame",
  "ScenarioPOIFrame", "WorldMapArchaeologyDigSites", "WorldMapFrameAreaFrame", "WorldMapBossButtonFrame",
  "WorldMapQuestScrollFrame", "WorldMapFrame_SetQuestMapView", "WorldMapFrame_SetFullMapView" })

-- The spellbook Spellbook/ restyles in place (FrameXML SpellBookFrame.xml/.lua, build 18414).
add({ "SpellBookFrameInset", "SpellBookFrameTopTileStreaks", "SpellBookPage1", "SpellBookPage2", "SpellBookPageText",
  "SpellBookSpellIconsFrame", "SpellBookSideTabsFrame", "SpellBookProfessionFrame", each("SpellBookSkillLineTab%d", 8),
  "SpellButton_UpdateButton", "SpellBookFrame_Update", "SpellBookFrame_UpdateSpells", "SpellBook_GetSpellBookSlot" })
for _, part in ipairs({ "", "Text", "Left", "Middle", "Right", "LeftDisabled", "MiddleDisabled", "RightDisabled" }) do
  add({ each("SpellBookFrameTabButton%d" .. part, 5) })
end
for _, part in ipairs({ "", "Background", "TextBackground", "TextBackground2", "IconTexture", "IconTextureBg",
  "SpellName", "SubSpellName", "SlotFrame", "UnlearnedSlotFrame", "TrainSlotFrame", "TrainTextBackground",
  "SeeTrainerString", "Highlight" }) do
  add({ each("SpellButton%d" .. part, 12) })
end

-- Windows Dialogs/ restyles (Dialogs/Dialogs.lua); Blizzard_InspectUI is load-on-demand and not probed.
add({ "GameMenuFrame", "GameMenuFrameHeader", "GameMenuButtonHelp", "GameMenuButtonStore", "GameMenuButtonOptions",
  "GameMenuButtonUIOptions", "GameMenuButtonMacOptions", "GameMenuButtonKeybindings", "GameMenuButtonMacros",
  "GameMenuButtonRatings", "GameMenuButtonLogout", "GameMenuButtonQuit", "GameMenuButtonContinue",
  "GameMenuFrame_UpdateVisibleButtons" })
for _, p in ipairs({ { "Detail", "QuestDetailScrollFrame" }, { "Progress", "QuestProgressScrollFrame" },
  { "Reward", "QuestRewardScrollFrame" }, { "Greeting", "QuestGreetingScrollFrame" },
  { false, "GossipGreetingScrollFrame" } }) do
  if p[1] then add({ "QuestFrame" .. p[1] .. "Panel", "QuestFrame" .. p[1] .. "PanelBg" }) end
  add({ p[2], p[2] .. "Top", p[2] .. "Middle", p[2] .. "Bottom" })
end
add({ "QuestFrame", "QuestFramePortrait", "QuestNpcNameFrame", "QuestFrameNpcNameText", "QuestFrameAcceptButton",
  "QuestFrameCompleteButton", "QuestFrameCompleteQuestButton", "QuestFrameDeclineButton", "QuestFrameGoodbyeButton",
  "QuestFrameGreetingGoodbyeButton", each("QuestTitleButton%dQuestIcon", 32), "GossipFrame", "GossipFramePortrait",
  "GossipNpcNameFrame", "GossipFrameNpcNameText", "GossipFrameBg", "GossipFrameGreetingGoodbyeButton",
  each("GossipTitleButton%dGossipIcon", 32), "GossipFrameUpdate" })
add({ "QuestLogFrame", "QuestLogFramePortrait", "QuestLogFramePageBg", "QuestLogTitleText", "QuestLogDetailFrame",
  "QuestLogDetailFramePortrait", "QuestLogDetailFramePageBg", "QuestLogDetailScrollFrame", "QuestLogDetailScrollFrameTop",
  "QuestLogFrameAbandonButton", "QuestLogFrameTrackButton", "QuestLogFramePushQuestButton", "QuestLogFrameCancelButton" })
add({ "TaxiFrame", "TaxiRouteMap", "DrawOneHopLines", "TaxiNodeOnButtonEnter" })
add({ "DressUpFrame", "DressUpFramePortrait", "DressUpFrameCloseButton", "DressUpFrameTitleText", "DressUpFrameResetButton",
  "DressUpFrameCancelButton", "DressUpBackgroundTopLeft", "DressUpBackgroundTopRight", "DressUpBackgroundBotLeft",
  "DressUpBackgroundBotRight" })
add({ "TradeFrame", "TradeFramePortrait", "TradeFramePlayerPortrait", "TradeFrameRecipientPortrait",
  "TradeRecipientPortraitFrame", "TradeRecipientBotLeftCorner", "TradeRecipientLeftBorder", "TradeRecipientBG",
  "TradeFramePlayerNameText", "TradeFrameTradeButton", "TradeFrameCancelButton" })
add({ "InboxFrame", "OpenMailFrame" })
add({ "MerchantFrame_Update", "MerchantFrame_UpdateRepairButtons", "MerchantGuildBankRepairButton",
  "MerchantRepairAllButton", "MerchantRepairItemButton", "MerchantRepairText", "MerchantBuyBackItemItemButton",
  "SetDesaturation", "GetMoneyString" })

-- Tooltips Tooltip/Tooltip.lua restyles.
add({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "GameTooltipStatusBar",
  "GameTooltipTextLeft1" })

-- Item slots the item quality/level overlays paint (Items/Slots.lua), bag/bank/loot frames (Bags/, Loot/).
add({ each("ContainerFrame%d", 13), each("BankFrameItem%d", 28), each("MerchantItem%dItemButton", 12), "BankFrame",
  "MerchantFrame" })
for _, slot in ipairs({ "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist",
  "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand" }) do
  add({ "Character" .. slot .. "Slot" })
end

-- Regions of every action button the button skin (ActionBars/Buttons.lua) restyles.
for _, bar in ipairs({ { "ActionButton%d", 12 }, { "MultiBarBottomLeftButton%d", 12 },
  { "MultiBarBottomRightButton%d", 12 }, { "MultiBarRightButton%d", 12 }, { "MultiBarLeftButton%d", 12 },
  { "PetActionButton%d", 10 }, { "StanceButton%d", 10 } }) do
  for _, part in ipairs({ "Icon", "HotKey", "Count", "Name", "Border", "Flash", "Cooldown" }) do
    add({ each(bar[1] .. part, bar[2]) })
  end
  if not bar[1]:find("^Pet") and not bar[1]:find("^Stance") then add({ each(bar[1] .. "NormalTexture", bar[2]) }) end
end

ns.Names = {
  frames = frames,
  functions = {
    "PlayerFrame_ToVehicleArt", "PlayerFrame_ToPlayerArt", "PlayerFrame_UpdateStatus",
    "PlayerFrame_SetLocked", "PlayerFrame_ResetUserPlacedPosition",
    "TargetFrame_CheckClassification", "TargetFrame_CheckFaction",
    "FocusFrame_SetSmallSize", "TargetofTarget_Update", "TargetFrame_Update", "TargetFrame_UpdateAuras",
    "TargetFrame_SetLocked", "TargetFrame_ResetUserPlacedPosition",
    "UnitFrame_Update", "PartyMemberFrame_UpdateMember", "PartyMemberFrame_UpdatePet", "PartyMemberFrame_ToPlayerArt",
    "PartyMemberFrame_ToVehicleArt", "PetFrame_Update",
    "CastingBarFrame_OnEvent", "Target_Spellbar_AdjustPosition", "UIParent_ManageFramePositions", "PlayerFrame_AttachCastBar",
    "PlayerFrame_DetachCastBar", "LoadAddOn", "UnitFrameManaBar_UpdateType",
    "TextStatusBar_UpdateTextStringWithValues", "HealthBar_OnValueChanged",
    "ActionButton_Update", "ActionButton_UpdateUsable", "ActionButton_UpdateHotkeys",
    "ReputationWatchBar_Update", "MoveMicroButtons", "UpdateMicroButtons",
    "CharacterMicroButton_SetPushed", "CharacterMicroButton_SetNormal", "GameTimeFrame_OnClick",
    "ContainerFrame_Update", "BankFrameItemButton_Update", "PaperDollItemSlotButton_Update",
    "MerchantFrame_UpdateMerchantInfo", "MerchantFrame_UpdateBuybackInfo", "GameTooltip_ShowCompareItem",
    "ContainerFrame_GenerateFrame", "ContainerFrame_UpdateCooldown", "LootFrame_UpdateButton",
    "UnitCanAssist", "UnitIsFriend", "GetNumCompanions", "GetCompanionInfo",
    "UnitFrame_OnEvent", "CompactUnitFrame_UpdateName", "CompactUnitFrame_UpdateRoleIcon", "CompactUnitFrame_UpdateAggroHighlight", "CompactUnitFrame_UpdateSelectionHighlight", "DefaultCompactUnitFrameSetup",
    "CompactRaidFrameContainer_LayoutFrames", "CompactRaidFrameManager_Expand", "CompactRaidFrameManager_Collapse",
    "PVPReadyDialog_Display", "LossOfControlFrame_SetUpDisplay",
  },
  methods = {
    { object = "PlayerFrame", method = "SetUserPlaced" },
    { object = "CastingBarFrame", method = "IsProtected" },
    { object = "PlayerFrame", method = "IsUserPlaced" },
    { object = "PlayerFrame", method = "SetMovable" },
    { object = "PlayerFrame", method = "CreateTexture" },
    { object = "TargetFrame", method = "SetUserPlaced" },
    { object = "FocusFrame", method = "SetUserPlaced" },
    { object = "PlayerFrameHealthBar", method = "SetStatusBarTexture" },
    { object = "PlayerFrameTexture", method = "SetTexCoord" },
    { object = "PlayerName", method = "SetFont" },
    { object = "PlayerFrameManaBar", method = "SetStatusBarColor" },
    { object = "PlayerFrameHealthBarText", method = "SetText" },
    { object = "UIParent", method = "SetPropagateKeyboardInput" },
    { object = "UIParent", method = "StartMoving" },
  },
  -- FrameXML globals the options window and editor need; probed, not skin names.
  api = {
    "InterfaceOptions_AddCategory", "InterfaceOptionsFrame_OpenToCategory",
    "UIDropDownMenu_Initialize", "UIDropDownMenu_CreateInfo", "UIDropDownMenu_AddButton",
    "UIDropDownMenu_SetText", "ToggleDropDownMenu", "StaticPopup_Show", "StaticPopupDialogs",
    "RAID_CLASS_COLORS", "FACTION_BAR_COLORS", "UIParent_ManageFramePositions",
    "PlayerFrame_SetLocked", "TargetFrame_SetLocked", "FocusFrame_SetLock",
    "ChatFontNormal", "GameFontNormal", "GameFontHighlightSmall", "UISpecialFrames", "SlashCmdList",
    "GameFontHighlight", "GameFontDisable", "GameFontNormalSmall", "GameFontHighlightLarge", "MouseIsOver",
    "GameTooltip", "SEARCH", "TOOLTIP_DEFAULT_COLOR", "TOOLTIP_DEFAULT_BACKGROUND_COLOR",
    "MultiActionBar_Update", "ReputationWatchBar_Update",
    "UnitHasVehicleUI", "C_PetBattles",
    "GetNumShapeshiftForms", "GetShapeshiftFormInfo", "GetMacroInfo", "IsAddOnLoaded",
    "ChatFrame_AddMessageEventFilter", "ToggleChatColorNamesByClassGroup", "CHAT_CONFIG_CHAT_LEFT", "NUM_CHAT_WINDOWS",
    "FCFTab_UpdateColors", "FCF_SetWindowColor", "GameTooltip_SetDefaultAnchor", "WorldFrame",
    -- Extras/ (DragonUI's small features)
    "StaticPopup_FindVisible", "UNKNOWN", "NUM_CONTAINER_FRAMES", "CooldownFrame_SetTimer", "PowerBarColor", "SPELL_POWER_MANA",
    "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_RANGED",
    -- BBF package D (party/arena/raid, queue timer, loss of control)
    "GetArenaOpponentSpec", "GetSpecializationInfoByID", "GetUnitName", "GetBattlefieldPortExpiration",
    "PVPReadyDialog", "LFGDungeonReadyPopup", "C_LossOfControl",
    -- BetterBlizzFrames package E: chat spam strings and buttons (GlobalStrings/FloatingChatFrame.xml, 18414)
    "ERR_LEARN_SPELL_S", "ERR_LEARN_ABILITY_S", "ERR_LEARN_PASSIVE_S", "ERR_SPELL_UNLEARNED_S",
    "ERR_PET_LEARN_ABILITY_S", "ERR_PET_LEARN_SPELL_S", "ERR_PET_SPELL_UNLEARNED_S", "ERR_GROUP_DISBANDED",
    "ERR_UNINVITE_YOU", "ERR_INSTANCE_GROUP_ADDED_S", "ERR_INSTANCE_GROUP_REMOVED_S",
    "ERR_INSTANCE_GROUP_JOINED_WITH_PARTY", "ERR_LFG_JOINED_QUEUE", "ERR_LFG_ROLE_CHECK_INITIATED",
    "ERR_LOOT_SPEC_CHANGED_S", "ERR_DUNGEON_DIFFICULTY_CHANGED_S", "ERR_RAID_DIFFICULTY_CHANGED_S",
    "ERR_PLAYER_DIFFICULTY_CHANGED_S", "ERR_PLAYER_JOINED_BATTLE_D", "CHAT_YELL_UNKNOWN", "CHAT_YELL_UNKNOWN_FEMALE",
    "CHAT_EMOTE_UNKNOWN", "CHAT_SAY_UNKNOWN", "DURABILITYDAMAGE_DEATH", "ChatFrameMenuButton", "FriendsMicroButton",
    "ChatFrame1ButtonFrameUpButton", "ChatFrame1ButtonFrameDownButton", "ChatFrame1ButtonFrameBottomButton",
    "IsActiveBattlefieldArena",
    -- tooltip tweaks (UIParent.lua, GlobalStrings.lua, 18414)
    "GetQuestDifficultyColor", "LEVEL", "PVP", "FACTION_ALLIANCE", "FACTION_HORDE", "GetGuildInfo",
    -- minimap and error frame (Minimap.xml, UIErrorsFrame.lua, GlobalStrings.lua, 18414)
    "MinimapCluster", "Minimap", "UIErrorsFrame", "ERR_INV_FULL", "ERR_QUEST_LOG_FULL",
    -- combo points, totems, eclipse, chi (ComboFrame/TotemFrame/EclipseBarFrame.xml, UIParent.lua, 18414)
    "ComboFrame_Update", "ComboPoint1", "ComboPoint1Highlight", "ComboPoint1Shine", "ComboPoint5Highlight",
    "UIFrameFadeRemoveFrame", "TotemFrameTotem1", "TotemFrameTotem1Duration", "TotemFrameTotem1IconCooldown",
    "EclipseBarFramePowertext", "GetQuestLogRewardXP", "SelectQuestLogEntry", "GetQuestLogSelection",
    "MirrorTimer1Border", "MirrorTimer2Border", "MirrorTimer3Border", "MirrorTimer_Show", "MirrorTimerColors", "MAP_OPTIONS_TEXT", "LootSlot",
    -- DragonUI book (SpellBookFrame.lua, SpellFlyout.lua, SecureHandlers.lua, MainMenuBarMicroButtons.lua, 18414)
    "GetNumSpellTabs", "GetSpellTabInfo", "GetSpellBookItemInfo", "GetSpellBookItemTexture", "HasPetSpells",
    "PetHasSpellbook", "GetSpellAutocast", "GetSpellAvailableLevel", "IsSelectedSpellBookItem", "PickupSpellBookItem",
    "GetSpellLink", "ChatEdit_InsertLink", "SetOverrideBindingClick", "ClearOverrideBindings",
    "SecureHandlerSetFrameRef", "SecureHandlerExecute", "SecureHandlerWrapScript", "RegisterStateDriver",
    "SecureCmdOptionParse", "SpellFlyout", "ToggleSpellBook", "UpdateMicroButtons", "CloseAllWindows",
    "MicroButtonTooltipText", "GameTooltip_AddNewbieTip", "SLASH_CLICK1", "SLASH_PET_AUTOCASTTOGGLE1", "PAGE_NUMBER",
    "SPELLBOOK_AVAILABLE_AT", "SPELLBOOK_ABILITIES_BUTTON", "NEWBIE_TOOLTIP_SPELLBOOK", "TRADE_SKILLS",
  },
  addons = { "Blizzard_ArenaUI", "Blizzard_TimeManager", "Blizzard_GuildUI" },
}

function ns.Names:Expand()
  local out = {}
  for _, entry in ipairs(self.frames) do
    if type(entry) == "table" then
      for i = 1, entry.count do out[#out + 1] = entry.pattern:format(i) end
    else
      out[#out + 1] = entry
    end
  end
  for _, name in ipairs(self.functions) do out[#out + 1] = name end
  return out
end
