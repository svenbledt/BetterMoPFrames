local T = {}

local ITEM_TEMPLATES = { ContainerFrameItemButtonTemplate = true, BankItemButtonGenericTemplate = true,
  BankItemButtonBagTemplate = true }

-- ContainerFrame%d and the item-button templates as FrameXML 18414 builds them: buttons get $parentIconTexture,
-- $parentCount, $parentCooldown, $parentIconQuestTexture, $parentNewItemTexture and .searchOverlay.
local function boot(load, before)
  local a = load()
  local G, world = a.G, a.world
  a.slots, a.links, a.info, a.created, a.setScripts = { [0] = 16, 20, 0, 0, 0 }, {}, {}, {}, {}
  local create = G.CreateFrame
  G.CreateFrame = function(kind, name, parent, template)
    local f = create(kind, name, parent, template)
    if template and ITEM_TEMPLATES[template] then
      a.created[#a.created + 1] = f
      world:MakeTexture(name .. "IconTexture")
      world:MakeFontString(name .. "Count")
      world:MakeFrame(name .. "Cooldown")
      world:MakeTexture(name .. "IconQuestTexture")
      if template == "ContainerFrameItemButtonTemplate" then world:MakeTexture(name .. "NewItemTexture") end
      f.searchOverlay = world:MakeTexture()
      f.shown = false
      local set = f.SetScript
      f.SetScript = function(self, script, fn)
        a.setScripts[#a.setScripts + 1] = script
        return set(self, script, fn)
      end
    end
    return f
  end
  G.GetContainerNumSlots = function(bag) return a.slots[bag] or 0 end
  G.GetContainerItemLink = function(bag, slot) return a.links[bag .. ":" .. slot] end
  G.GetContainerItemInfo = function(bag, slot)
    local i = a.info[bag .. ":" .. slot]
    if i then return i.texture, i.count, i.locked, i.quality, nil, nil, a.links[bag .. ":" .. slot], i.filtered end
  end
  G.GetContainerItemQuestInfo = function() return nil end
  G.GetContainerNumFreeSlots = function(bag) return 0, a.family and a.family[bag] or 0 end
  G.GetItemInfo = function() return nil end
  G.GetAuctionItemClasses = function()
    return "Weapon", "Armor", "Container", "Consumable", "Glyph", "Trade Goods", "Recipe", "Gem", "Miscellaneous",
      "Quest", "Battle Pets"
  end
  G.IsBattlePayItem = function() return false end
  G.GetItemQualityColor = function() return 1, 1, 1 end
  G.GameTooltip = a.world:MakeFrame("GameTooltip")
  G.GameTooltip.GetOwner = function() return nil end
  G.C_NewItems = { IsNewItem = function() return false end, RemoveNewItem = function() end }
  G.GetNumBankSlots = function() return 2, false end
  G.BankButtonIDToInvSlotID = function(id) return 67 + id end
  G.GetInventoryItemTexture = function() return nil end
  G.GetInventorySlotInfo = function() return 0, "empty" end
  G.SetItemButtonTexture = function(b, t) G[b:GetName() .. "IconTexture"]:SetTexture(t) end
  G.SetItemButtonCount = function(b, c) b.shownCount = c end
  G.SetItemButtonDesaturated = function(b, on) b.desat = on end
  G.SetItemButtonTextureVertexColor = function(b, r, g, bl) G[b:GetName() .. "IconTexture"]:SetVertexColor(r, g, bl) end
  G.ContainerFrame_UpdateCooldown = function() end
  G.ContainerFrame_Update = function() end
  G.CloseBankFrame = function() a.bankClosed = true end
  for _, n in ipairs({ "BankFrameItemButton_Update", "PaperDollItemSlotButton_Update", "MerchantFrame_UpdateMerchantInfo",
    "MerchantFrame_UpdateBuybackInfo" }) do G[n] = function() end end

  G.NUM_CONTAINER_FRAMES = 13
  a.ns.BagItems.ScanRed = function() return false end
  a.containers = {}
  for i = 1, 13 do
    local f = world:MakeFrame("ContainerFrame" .. i)
    f.shown, f.id = false, 100
    a.containers[i] = f
  end
  G.IsBagOpen = function(id)
    for i, f in ipairs(a.containers) do
      if f:IsShown() and f:GetID() == id then return i end
    end
  end
  G.UpdateContainerFrameAnchors = function()
    for _, f in ipairs(a.containers) do
      if f:IsShown() then f:SetPoint("BOTTOMRIGHT", G.UIParent, "BOTTOMRIGHT", 0, 70) end
    end
  end
  G.ContainerFrame_GenerateFrame = function(frame, size, id)
    frame.size = size
    frame:SetID(id)
    frame:Show()
    G.UpdateContainerFrameAnchors()
  end
  G.CloseAllBags = function()
    for _, f in ipairs(a.containers) do f:Hide() end
  end
  a.open = function(id)
    for _, f in ipairs(a.containers) do
      if not f:IsShown() then return G.ContainerFrame_GenerateFrame(f, a.slots[id], id) end
    end
  end
  a.bank = world:MakeFrame("BankFrame")
  a.bank.shown = false
  a.bank:SetSize(425, 430)
  if before then before(a) end
  world:Fire("ADDON_LOADED", "BetterMoPFrames")
  world:Fire("PLAYER_LOGIN")
  return a
end

local function on(a)
  a.ns.UF:Set("bagWindow", "options.combined", true, "look")
end

function T.bagster_off_by_default_leaves_blizzard_bags(load)
  local a = boot(load)
  assert(a.ns.UF:Default("bagWindow", "options.combined") == false, "combined window should default off (DragonUI)")
  a.open(0)
  local win = a.G.BetterMoPFramesBagster
  assert(not win:IsShown(), "combined window shown while off")
  assert(a.containers[1]:GetAlpha() == 1, "Blizzard backpack hidden while off")
  assert(#a.created == 0, "item buttons built while off")
end

function T.bagster_mirrors_blizzard_bags(load)
  local a = boot(load)
  on(a)
  a.open(0)
  local win = a.G.BetterMoPFramesBagster
  assert(win:IsShown(), "combined window not shown with the backpack open")
  local f = a.containers[1]
  assert(f:GetAlpha() == 0, "Blizzard backpack still visible")
  local point, rel, relPoint, x = f:GetPoint(1)
  assert(f:GetNumPoints() == 1 and rel == a.G.UIParent and point == "TOPRIGHT" and x < -1000,
    "Blizzard backpack not moved off screen")
  f:Hide()
  assert(not win:IsShown(), "combined window kept after Blizzard closed the backpack")
end

function T.bagster_buttons_are_blizzard_templates_in_bag_holders(load)
  local a = boot(load)
  on(a)
  a.info["1:3"] = { texture = "Interface\\Icons\\Foo", count = 4 }
  a.open(0)
  local b = a.ns.Bagster.buttons[1][3]
  assert(b and b.template == "ContainerFrameItemButtonTemplate", "bag slot not a ContainerFrameItemButtonTemplate")
  assert(b:GetID() == 3, "button ID is not the slot")
  assert(b:GetParent():GetID() == 1, "holder ID is not the bag (Blizzard's OnClick reads it)")
  assert(b:IsShown(), "filled slot hidden")
  assert(a.G[b:GetName() .. "IconTexture"]:GetTexture() == "Interface\\Icons\\Foo", "icon not painted")
  assert(b.shownCount == 4, "count not painted")
  for _, script in ipairs(a.setScripts) do
    assert(script ~= "OnClick" and script ~= "OnEnter", "replaced Blizzard's " .. script .. " on an item button")
  end
end

function T.bagster_never_creates_buttons_in_combat(load)
  local a = boot(load)
  on(a)
  local before = #a.created
  a.world.inCombat = true
  a.slots[5] = 0
  a.slots[2] = 40
  a.open(0)
  a.world:Fire("BAG_UPDATE", 2)
  a.ns.Bagster:Update(a.G.BetterMoPFramesBagster)
  for i = before + 1, #a.created do
    assert(false, "item button created in combat: " .. tostring(a.created[i]:GetName()))
  end
  assert(a.G.BetterMoPFramesBagster:IsShown(), "bags did not open in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.ns.Bagster.buttons[2][40], "missing buttons not built after combat")
end

function T.bagster_opens_in_combat_with_prebuilt_buttons(load)
  local a = boot(load)
  on(a)
  assert(a.ns.Bagster.buttons[0][16], "backpack buttons not built before combat")
  a.world.inCombat = true
  a.open(0)
  assert(a.G.BetterMoPFramesBagster:IsShown(), "bags did not open in combat")
  assert(a.ns.Bagster.buttons[0][1]:IsShown(), "slot hidden in combat")
end

function T.bagster_close_button_closes_blizzard_bags(load)
  local a = boot(load)
  on(a)
  a.open(0)
  a.open(1)
  a.G.BetterMoPFramesBagsterCloseButton:Click()
  assert(not a.G.IsBagOpen(0) and not a.G.IsBagOpen(1), "Blizzard bags left open")
  assert(not a.G.BetterMoPFramesBagster:IsShown(), "combined window still shown")
end

function T.bagster_turning_off_restores_blizzard_bags(load)
  local a = boot(load)
  on(a)
  a.open(0)
  a.ns.UF:Set("bagWindow", "options.combined", false, "look")
  local f = a.containers[1]
  assert(f:GetAlpha() == 1, "Blizzard backpack still invisible")
  local _, _, _, x = f:GetPoint(1)
  assert(x == 0, "Blizzard backpack not re-anchored by Blizzard")
  assert(not a.G.BetterMoPFramesBagster:IsShown(), "combined window shown while off")
end

function T.bagster_stands_down_with_baganator(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Baganator" end end)
  on(a)
  a.open(0)
  assert(not a.G.BetterMoPFramesBagster:IsShown(), "combined window with Baganator loaded")
  assert(a.containers[1]:GetAlpha() == 1, "Blizzard backpack hidden with Baganator loaded")
end

function T.bagster_bank_window_covers_bankframe(load)
  local a = boot(load)
  on(a)
  a.slots[-1], a.slots[5] = 28, 12
  a.bank:Show()
  a.world:Fire("BANKFRAME_OPENED")
  local bank = a.G.BetterMoPFramesBagsterBank
  assert(bank:IsShown(), "bank window not shown")
  assert(a.bank:GetAlpha() == 0, "Blizzard bank still visible")
  local b = a.ns.Bagster.buttons[-1][1]
  assert(b and b.template == "BankItemButtonGenericTemplate" and b:GetParent():GetID() == -1,
    "bank slot not a BankItemButtonGenericTemplate in the bank holder")
  assert(a.ns.Bagster.buttons[5][12].template == "ContainerFrameItemButtonTemplate", "bank bag slot wrong template")
  assert(bank:GetWidth() >= 425 and bank:GetHeight() >= 430, "bank window does not cover BankFrame")
  local bagSlot = a.G.BetterMoPFramesBagsterBankBag1
  assert(bagSlot and bagSlot.template == "BankItemButtonBagTemplate" and bagSlot:GetID() == 5, "no bank bag slot row")
  a.G.BetterMoPFramesBagsterBankCloseButton:Click()
  assert(a.bankClosed, "close did not go through CloseBankFrame")
  a.bank:Hide()
  assert(not bank:IsShown(), "bank window kept after the bank closed")
end

function T.bagster_bank_bag_frames_hidden_while_bank_open(load)
  local a = boot(load)
  on(a)
  a.slots[6] = 10
  a.bank:Show()
  a.open(6)
  assert(a.containers[1]:GetAlpha() == 0, "Blizzard bank bag frame visible over the combined bank")
end

function T.bagster_groups_break_profession_bags(load)
  local a = load()
  local B = a.ns.Bagster
  local family = { [0] = 0, 0, 8, 0, 0 }
  local g = B.Groups({ 0, 1, 2, 3, 4 }, "profession", function(bag) return family[bag] end)
  assert(#g == 2 and #g[1] == 4 and g[2][1] == 2, "profession bag not split off")
  g = B.Groups({ 0, 1, 2 }, "none", function(bag) return family[bag] end)
  assert(#g == 1 and #g[1] == 3, "break off still split")
  g = B.Groups({ 0, 1, 2 }, "every", function(bag) return family[bag] end)
  assert(#g == 3, "every-bag break not one group per bag")
end

function T.bagster_layout_rows_and_breaks(load)
  local a = load()
  local B = a.ns.Bagster
  local cells = {}
  for i = 1, 7 do cells[i] = { id = i } end
  local placed, rows, gaps = B.Layout({ { cells[1], cells[2], cells[3], cells[4], cells[5] }, { cells[6], cells[7] } }, 4)
  assert(rows == 3 and gaps == 1, "rows/gaps " .. rows .. "/" .. gaps)
  assert(placed[5].col == 0 and placed[5].row == 1, "row wrap")
  assert(placed[6].col == 0 and placed[6].row == 2 and placed[6].gap == 1, "group not on a new row after a gap")
end

function T.bagster_categories(load)
  local a = load()
  local B = a.ns.Bagster
  local G = a.G
  local items = {
    sword = { "Sword", nil, 3, 1, 1, "Weapon", "Swords", 1, "INVTYPE_WEAPON" },
    potion = { "Potion", nil, 1, 1, 1, "Consumable", "Potion", 20, "" },
    cloth = { "Cloth", nil, 1, 1, 1, "Trade Goods", "Cloth", 20, "" },
    gem = { "Gem", nil, 1, 1, 1, "Gem", "Red", 20, "" },
    rune = { "Rune", nil, 1, 1, 1, "Miscellaneous", "Junk", 20, "" },
    letter = { "Letter", nil, 1, 1, 1, "Quest", "Quest", 1, "" },
  }
  G.GetItemInfo = function(link) return unpack(items[link]) end
  G.GetAuctionItemClasses = function()
    return "Weapon", "Armor", "Container", "Consumable", "Glyph", "Trade Goods", "Recipe", "Gem", "Miscellaneous",
      "Quest", "Battle Pets"
  end
  G.GetContainerItemQuestInfo = function(_, slot) return slot == 9 end
  assert(B.Category(0, 1, "sword") == "equipment", "weapon not equipment")
  assert(B.Category(0, 1, "potion") == "usable", "consumable not usable")
  assert(B.Category(0, 1, "cloth") == "trade" and B.Category(0, 1, "gem") == "trade", "trade goods / gems")
  assert(B.Category(0, 1, "rune") == "misc", "misc")
  assert(B.Category(0, 1, "letter") == "quest", "quest class")
  assert(B.Category(0, 9, "rune") == "quest", "quest-flagged item not quest")
end

function T.bagster_filters_hide_and_reflow(load)
  local a = boot(load)
  on(a)
  a.links["0:1"], a.links["0:2"] = "a", "b"
  a.info["0:1"], a.info["0:2"] = { texture = "x", quality = 4 }, { texture = "y", quality = 1 }
  a.G.GetItemInfo = function(link) return link, link, link == "a" and 4 or 1 end
  a.open(0)
  local win = a.G.BetterMoPFramesBagster
  win.qualities[4] = true
  a.ns.Bagster:Update(win)
  local B = a.ns.Bagster.buttons[0]
  assert(B[1]:IsShown() and not B[2]:IsShown() and not B[3]:IsShown(), "quality filter did not hide other items")
  local _, _, _, x, y = B[1]:GetPoint(1)
  assert(x == 12 and y < 0, "filtered item not moved to the first cell")
end

function T.bagster_search_uses_blizzard_template(load)
  local a = boot(load)
  on(a)
  a.open(0)
  local box = a.G.BetterMoPFramesBagsterSearch
  assert(box and box.template == "BagSearchBoxTemplate", "search box not Blizzard's BagSearchBoxTemplate")
  a.info["0:1"] = { texture = "x", filtered = true }
  a.world:Fire("INVENTORY_SEARCH_UPDATE")
  a.ns.Bagster:Update(a.G.BetterMoPFramesBagster)
  assert(a.ns.Bagster.buttons[0][1].searchOverlay:IsShown(), "search overlay not shown on a filtered item")
end

return T
