local T = {}

-- A small client model: bag contents, a cursor, pickup/split/drop with the client's merge rule.
local ITEMS = {
  [1] = { "Epic Sword", 4, 90, "Weapon", 1 },
  [2] = { "Linen", 1, 5, "Trade Goods", 20 },
  [3] = { "Junk", 0, 1, "Miscellaneous", 1 },
  [4] = { "Blue Helm", 3, 85, "Armor", 1 },
}
local CLASSES = { "Weapon", "Armor", "Container", "Consumable", "Trade Goods", "Miscellaneous" }

local function boot(load, layout)
  local a = load()
  local G = a.G
  a.bags = { [0] = {}, [1] = {} }
  for key, v in pairs(layout) do
    local bag, slot = key:match("(%d+):(%d+)")
    a.bags[tonumber(bag)][tonumber(slot)] = { id = v[1], qty = v[2] }
  end
  local function link(id) return "|Hitem:" .. id .. ":0|h" end
  G.GetAuctionItemClasses = function() return unpack(CLASSES) end
  G.GetItemInfo = function(id)
    local i = ITEMS[tonumber(id)]
    if i then return i[1], link(id), i[2], i[3], 1, i[4], "", i[5] end
  end
  G.GetContainerNumSlots = function(bag) return (bag == 0 or bag == 1) and 4 or 0 end
  G.GetContainerNumFreeSlots = function() return 0, 0 end
  G.GetContainerItemLink = function(bag, slot)
    local s = a.bags[bag] and a.bags[bag][slot]
    return s and link(s.id)
  end
  G.GetContainerItemInfo = function(bag, slot)
    local s = a.bags[bag] and a.bags[bag][slot]
    if s then return "icon", s.qty, false end
  end
  G.CursorHasItem = function() return a.cursor ~= nil end
  G.SplitContainerItem = function(bag, slot, n)
    local s = a.bags[bag][slot]
    s.qty = s.qty - n
    a.cursor = { id = s.id, qty = n, from = { bag, slot } }
  end
  G.PickupContainerItem = function(bag, slot)
    local s = a.bags[bag][slot]
    if not a.cursor then
      a.cursor, a.bags[bag][slot] = s, nil
      s.from = { bag, slot }
    elseif s and s.id == a.cursor.id and s.qty < ITEMS[s.id][5] then
      local room = ITEMS[s.id][5] - s.qty
      local moved = math.min(room, a.cursor.qty)
      s.qty, a.cursor.qty = s.qty + moved, a.cursor.qty - moved
      if a.cursor.qty == 0 then a.cursor = nil end
    else
      -- Dropping on another item swaps the two: the displaced one goes where the cursor's came from.
      local from = a.cursor.from
      a.bags[bag][slot], a.cursor = a.cursor, nil
      if s then a.bags[from[1]][from[2]] = s end
    end
  end
  G.ContainerFrame_GenerateFrame = function(frame, _, id) frame.id = id end
  for _, n in ipairs({ "ContainerFrame_Update", "ContainerFrame_UpdateCooldown", "BankFrameItemButton_Update",
    "PaperDollItemSlotButton_Update", "MerchantFrame_UpdateMerchantInfo", "MerchantFrame_UpdateBuybackInfo" }) do
    G[n] = function() end
  end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function run(a)
  local runner = a.ns.BagSort.runner
  for _ = 1, 200 do
    if not runner:IsShown() then return end
    runner:GetScript("OnUpdate")(runner, 1)
  end
  error("sort never finished")
end

local function at(a, bag, slot)
  local s = a.bags[bag][slot]
  return s and s.id, s and s.qty
end

function T.sort_orders_by_class_quality_and_junk_last(load)
  local a = boot(load, { ["0:1"] = { 3, 1 }, ["0:3"] = { 2, 5 }, ["1:2"] = { 1, 1 }, ["1:4"] = { 4, 1 } })
  a.ns.BagSort:Sort(false)
  run(a)
  assert(at(a, 0, 1) == 1, "weapon not first")
  assert(at(a, 0, 2) == 4, "armour not second")
  assert(at(a, 0, 3) == 2, "trade goods not third")
  assert(at(a, 0, 4) == 3, "junk not last")
  assert(a.cursor == nil, "item left on the cursor")
end

function T.sort_merges_partial_stacks(load)
  local a = boot(load, { ["0:2"] = { 2, 15 }, ["1:1"] = { 2, 8 }, ["1:3"] = { 2, 4 } })
  a.ns.BagSort:Sort(false)
  run(a)
  local total, stacks = 0, 0
  for bag = 0, 1 do
    for slot = 1, 4 do
      local id, qty = at(a, bag, slot)
      if id then total, stacks = total + qty, stacks + 1 end
    end
  end
  assert(total == 27, "items lost or made: " .. total)
  assert(stacks == 2, "partial stacks not merged: " .. stacks)
  local _, first = at(a, 0, 1)
  assert(first == 7, "smaller stack not first: " .. tostring(first))
end

function T.sort_stops_when_player_grabs_an_item(load)
  local a = boot(load, { ["0:4"] = { 1, 1 }, ["0:1"] = { 3, 1 } })
  a.ns.BagSort:Sort(false)
  a.cursor = { id = 2, qty = 1 }
  run(a)
  assert(a.ns.BagSort.moves == nil, "kept sorting with the player's item on the cursor")
end

function T.sort_button_on_backpack_only(load)
  local a = boot(load, {})
  local back, other = a.world:MakeFrame("ContainerFrame1"), a.world:MakeFrame("ContainerFrame2")
  for _, f in ipairs({ back, other }) do function f:GetID() return self.id end end
  a.G.ContainerFrame_GenerateFrame(back, 16, 0)
  a.G.ContainerFrame_GenerateFrame(other, 16, 2)
  assert(a.ns.BagSort.backpackButtons[back].sort:IsShown(), "no sort button on the backpack")
  assert(not a.ns.BagSort.backpackButtons[other], "sort button on a plain bag")
end

-- One sell-junk implementation: the bag button sells through the merchant window's (Dialogs/Merchant.lua).
function T.bag_sell_junk_uses_the_merchant_one(load)
  local a = boot(load, {})
  local calls = 0
  a.ns.DialogsUI.Merchant.SellJunk = function() calls = calls + 1 return 0, 0 end
  a.world:MakeFrame("MerchantFrame"):Show()
  a.ns.BagSort:SellJunk()
  assert(calls == 1, "the bag button kept its own junk filter")
end

return T
