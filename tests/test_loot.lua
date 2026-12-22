local T = {}

-- LootButton1-4 with a NameFrame texture and a `slot` field set by LootFrame_UpdateButton (LootFrame.lua 18414);
-- GroupLootContainer is a plain frame UIParent_ManageFramePositions re-anchors.
local function boot(load, before)
  local a = load()
  local G = a.G
  for i = 1, 4 do
    a.world:MakeFrame("LootButton" .. i)
    a.world:MakeTexture("LootButton" .. i .. "NameFrame")
  end
  a.container = a.world:MakeFrame("GroupLootContainer")
  a.loot = { [1] = 4, [2] = 1 }
  G.GetLootSlotInfo = function(slot) return "icon", "Item", 1, a.loot[slot] end
  G.GetItemQualityColor = function(q) if q == 4 then return 0.64, 0.21, 0.93 end return 1, 1, 1 end
  G.LootFrame_UpdateButton = function(index)
    local button = G["LootButton" .. index]
    button.slot = index
    G["LootButton" .. index .. "NameFrame"]:SetVertexColor(0.5, 0.5, 0.5)
  end
  a.rolls = {}
  G.RollOnLoot = function(id, kind) a.rolls[#a.rolls + 1] = { id, kind } end
  G.UnitLevel = function() return a.level or 90 end
  G.GetMaxPlayerLevel = function() return 90 end
  G.GetLootRollItemInfo = function(id) return unpack(a.rollInfo[id]) end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.loot_quality_border_and_name(load)
  local a = boot(load)
  a.G.LootFrame_UpdateButton(1)
  a.G.LootFrame_UpdateButton(2)
  local tex = a.ns.LootUI.borders[a.G.LootButton1]
  assert(tex and tex:IsShown(), "epic loot without a border")
  local r = a.G.LootButton1NameFrame:GetVertexColor()
  assert(math.abs(r - 0.64 * 0.6) < 1e-6, "name bar not quality tinted")
  assert(not a.ns.LootUI.borders[a.G.LootButton2], "common loot bordered")
end

function T.loot_roll_container_follows_anchor(load)
  local a = boot(load)
  a.container:SetPoint("BOTTOM", a.G.UIParent, "BOTTOM", 0, 60)
  local _, rel = a.container:GetPoint(1)
  assert(rel == a.G.BetterMoPFramesLootRollAnchor, "roll frames not on our anchor")
  assert(a.container:GetNumPoints() == 1, "stale anchor left on the container")
end

function T.loot_auto_greed_green_only_when_on(load)
  local a = boot(load)
  a.rollInfo = { [7] = { "i", "Green", 1, 2, false, true, true, true }, [8] = { "i", "Blue", 1, 3, false, true, true, true },
    [9] = { "i", "BoP", 1, 2, true, true, true, false } }
  a.world:Fire("START_LOOT_ROLL", 7)
  assert(#a.rolls == 0, "rolled with the option off")
  a.ns.UF:Set("lootRoll", "options.autoGreed", true, "look")
  a.world:Fire("START_LOOT_ROLL", 7)
  a.world:Fire("START_LOOT_ROLL", 8)
  a.world:Fire("START_LOOT_ROLL", 9)
  assert(#a.rolls == 1 and a.rolls[1][1] == 7 and a.rolls[1][2] == 3, "green not disenchanted, or others rolled")
  a.level = 85
  a.world:Fire("START_LOOT_ROLL", 7)
  assert(#a.rolls == 1, "rolled below max level")
end

function T.loot_off_with_elvui(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "ElvUI" end end)
  a.G.LootFrame_UpdateButton(1)
  assert(not a.ns.LootUI.borders[a.G.LootButton1], "loot restyled with ElvUI")
end

-- BetterBlizzFrames fast loot: with auto loot on, every slot is taken the moment the window opens (package E).
local function lootWorld(a)
  a.taken = {}
  a.G.GetNumLootItems = function() return 3 end
  a.G.LootSlot = function(i) a.taken[#a.taken + 1] = i end
end

function T.fast_loot_off_by_default(load)
  local a = boot(load, lootWorld)
  a.world:Fire("LOOT_OPENED", 1)
  assert(#a.taken == 0, "looted with fast loot off")
end

function T.fast_loot_takes_every_slot_on_auto_loot(load)
  local a = boot(load, lootWorld)
  a.ns.UF:Set("lootWindow", "options.fastLoot", true, "look")
  a.world:Fire("LOOT_OPENED", 0)
  assert(#a.taken == 0, "looted without auto loot")
  a.world:Fire("LOOT_OPENED", 1)
  assert(#a.taken == 3 and a.taken[1] == 3 and a.taken[3] == 1, "not every slot, last first")
end

return T
