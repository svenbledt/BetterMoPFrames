local T = {}

local SWORD = "|cff1eff00|Hitem:100:0:0:0|h[Sword]|h|r"
local POTION = "|cffffffff|Hitem:200:0:0:0|h[Potion]|h|r"

local function boot(load, before)
  local a = load()
  local G = a.G
  a.bags = { [0] = { [1] = { POTION, 5 }, [2] = { POTION, 3 } }, [-1] = { [1] = { POTION, 10 } } }
  G.GetContainerNumSlots = function(bag) return bag == -1 and 28 or 16 end
  G.GetContainerItemLink = function(bag, slot) local s = a.bags[bag] and a.bags[bag][slot] return s and s[1] end
  G.GetContainerItemInfo = function(bag, slot)
    local s = a.bags[bag] and a.bags[bag][slot]
    if s then return "icon", s[2] end
  end
  G.GetInventoryItemLink = function(_, slot) if slot == 16 then return SWORD end end
  G.GetNumBankSlots = function() return 0 end
  G.RAID_CLASS_COLORS = { WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }, MAGE = { r = 0.41, g = 0.8, b = 0.94 } }
  local tip = a.world:MakeFrame("GameTooltip")
  tip.lines = {}
  function tip:GetItem() return "x", a.link end
  function tip:AddDoubleLine(l, r, lr) self.lines[#self.lines + 1] = { l, r, lr } end
  a.tip = tip
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.ownership_counts_bags_and_gear_at_login(load)
  local a = boot(load)
  local data = a.ns.db.owned.Whitemane.Tester
  assert(data.bags[200] == 8, "stacks not summed across slots")
  assert(data.equipment[100] == 1, "equipped sword not counted")
  assert(data.class == "WARRIOR", "class not stored")
  assert(data.bank == nil, "bank scanned while closed")
end

function T.ownership_bank_scanned_when_open(load)
  local a = boot(load)
  a.world:Fire("BANKFRAME_OPENED")
  a.ns.ItemOwnership:ScanBank()
  assert(a.ns.db.owned.Whitemane.Tester.bank[200] == 10, "bank not counted")
end

function T.ownership_tooltip_lists_alts_current_first(load)
  local a = boot(load, function(a)
    a.G.BetterMoPFramesDB = { owned = { Whitemane = { Alt = { class = "MAGE", bags = { [200] = 2 } } } } }
  end)
  a.link = POTION
  a.tip:GetScript("OnTooltipSetItem")(a.tip)
  assert(#a.tip.lines == 2, "expected a line per character")
  assert(a.tip.lines[1][1] == "Tester" and a.tip.lines[1][2] == "Bags: 8", "current character not first")
  assert(a.tip.lines[2][1] == "Alt" and a.tip.lines[2][3] == 0.41, "alt not class coloured")
  a.tip:GetScript("OnTooltipSetItem")(a.tip)
  assert(#a.tip.lines == 2, "lines added twice to one tooltip")
end

function T.ownership_total_when_split(load)
  local a = boot(load)
  a.world:Fire("BANKFRAME_OPENED")
  a.ns.ItemOwnership:ScanBank()
  local rows = a.ns.ItemOwnership:Lines(POTION)
  assert(rows[1].text == "Total: 18 (Bags: 8, Bank: 10)", "bad total text: " .. tostring(rows[1].text))
end

function T.ownership_ignores_other_units_gear(load)
  local a = boot(load)
  local queued = 0
  local schedule = a.ns.ItemOwnership.Schedule
  a.ns.ItemOwnership.Schedule = function(self, ...) queued = queued + 1 return schedule(self, ...) end
  a.world:Fire("UNIT_INVENTORY_CHANGED", "party1")
  assert(queued == 0, "a party member's gear change rescanned our bags")
  a.world:Fire("UNIT_INVENTORY_CHANGED", "player")
  assert(queued > 0, "our own gear change ignored")
end

return T
