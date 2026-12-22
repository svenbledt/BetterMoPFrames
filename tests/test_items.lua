local T = {}

-- Fakes shaped like FrameXML 18414: ContainerFrame%d with Item%d buttons whose IDs run backwards
-- (ContainerFrame_GenerateFrame), BankFrameItem%d, Character<Slot>Slot.
local function withId(frame, id)
  frame.id = id
  function frame:SetID(v) self.id = v end
  function frame:GetID() return self.id end
  return frame
end

local function container(a, index, bag, size)
  local frame = withId(a.world:MakeFrame("ContainerFrame" .. index), bag)
  frame.size = size
  for i = 1, size do
    local b = withId(a.world:MakeFrame("ContainerFrame" .. index .. "Item" .. i), size - i + 1)
    b:SetSize(37, 37)
  end
  return frame
end

local LINKS = {
  green = "|cff1eff00|Hitem:100::::::::90:::::|h[Green Sword]|h|r",
  epic = "|cffa335ee|Hitem:200::::::::90:::::|h[Epic Helm]|h|r",
  grey = "|cff9d9d9d|Hitem:300::::::::90:::::|h[Junk]|h|r",
  cloth = "|cffffffff|Hitem:400::::::::90:::::|h[Cloth]|h|r",
}
local INFO = {
  [LINKS.green] = { "Green Sword", 2, 463, "INVTYPE_WEAPON" },
  [LINKS.epic] = { "Epic Helm", 4, 496, "INVTYPE_HEAD" },
  [LINKS.grey] = { "Junk", 0, 1, "" },
  [LINKS.cloth] = { "Cloth", 1, 80, "" },
}
local QUALITY_RGB = { [0] = { 0.62, 0.62, 0.62 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [4] = { 0.64, 0.21, 0.93 } }

local function boot(load, before)
  local a = load()
  local G = a.G
  a.bags = {}
  G.GetContainerItemLink = function(bag, slot) return a.bags[bag] and a.bags[bag][slot] end
  G.GetInventoryItemLink = function(_, id) return a.equipped and a.equipped[id] end
  G.GetBuybackItemLink = function() return nil end
  G.GetItemInfo = function(link)
    local i = INFO[link]
    if i and not (a.uncached and a.uncached[link]) then
      return i[1], link, i[2], i[3], 1, "Armor", "Misc", 1, i[4]
    end
  end
  G.GetItemQualityColor = function(q) local c = QUALITY_RGB[q] or { 1, 1, 1 } return c[1], c[2], c[3] end
  G.ContainerFrame_Update = function() end
  G.BankFrameItemButton_Update = function() end
  G.PaperDollItemSlotButton_Update = function() end
  G.MerchantFrame_UpdateMerchantInfo = function() end
  G.MerchantFrame_UpdateBuybackInfo = function() end
  G.MERCHANT_ITEMS_PER_PAGE, G.BUYBACK_ITEMS_PER_PAGE = 10, 12
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function overlayOf(a, button) return a.ns.ItemQuality.overlays[button] end

function T.quality_border_on_green_bag_item(load)
  local a = boot(load)
  local frame = container(a, 1, 0, 4)
  a.bags[0] = { [4] = LINKS.green, [3] = LINKS.grey }
  a.G.ContainerFrame_Update(frame)
  local tex = overlayOf(a, a.G.ContainerFrame1Item1)
  assert(tex and tex:IsShown(), "no border on the green item (button 1 holds slot 4)")
  local r, g = tex:GetVertexColor()
  assert(r == 0.12 and g == 1, "border not quality coloured")
  local junk = overlayOf(a, a.G.ContainerFrame1Item2)
  assert(not junk or not junk:IsShown(), "grey item bordered below the minimum quality")
end

function T.quality_uncached_item_uses_link_colour(load)
  local a = boot(load, function(a) a.uncached = { [LINKS.epic] = true } end)
  local frame = container(a, 1, 0, 1)
  a.bags[0] = { [1] = LINKS.epic }
  a.G.ContainerFrame_Update(frame)
  local tex = overlayOf(a, a.G.ContainerFrame1Item1)
  assert(tex and tex:IsShown(), "uncached epic not bordered from its link colour")
end

function T.quality_border_clears_when_slot_empties(load)
  local a = boot(load)
  local frame = container(a, 1, 0, 1)
  a.bags[0] = { [1] = LINKS.green }
  a.G.ContainerFrame_Update(frame)
  a.bags[0] = {}
  a.G.ContainerFrame_Update(frame)
  assert(not overlayOf(a, a.G.ContainerFrame1Item1):IsShown(), "border left on an empty slot")
end

function T.quality_context_switch_and_min_quality(load)
  local a = boot(load)
  local frame = container(a, 1, 0, 1)
  frame:Show()
  a.bags[0] = { [1] = LINKS.green }
  a.ns.UF:Set("itemQuality", "options.bags", false, "look")
  local tex = overlayOf(a, a.G.ContainerFrame1Item1)
  assert(not tex or not tex:IsShown(), "bag border with the bags option off")
  a.ns.UF:Set("itemQuality", "options.bags", true, "look")
  assert(overlayOf(a, a.G.ContainerFrame1Item1):IsShown(), "repaint after the option came back on")
  a.ns.UF:Set("itemQuality", "options.minQuality", 3, "look")
  assert(not overlayOf(a, a.G.ContainerFrame1Item1):IsShown(), "green shown above the minimum")
end

function T.quality_bank_and_character(load)
  local a = boot(load)
  local bank = withId(a.world:MakeFrame("BankFrameItem1"), 1)
  a.bags[-1] = { [1] = LINKS.epic }
  a.G.BankFrameItemButton_Update(bank)
  assert(overlayOf(a, bank):IsShown(), "bank slot not bordered")
  local bagSlot = withId(a.world:MakeFrame("BankFrameBag1"), 1)
  bagSlot.isBag = 1
  a.G.BankFrameItemButton_Update(bagSlot)
  assert(not overlayOf(a, bagSlot), "bank bag slot treated as an item slot")
  local head = withId(a.world:MakeFrame("CharacterHeadSlot"), 1)
  a.equipped = { [1] = LINKS.epic }
  a.G.PaperDollItemSlotButton_Update(head)
  assert(overlayOf(a, head):IsShown(), "character slot not bordered")
  local bag0 = withId(a.world:MakeFrame("CharacterBag0Slot"), 20)
  a.G.PaperDollItemSlotButton_Update(bag0)
  assert(not overlayOf(a, bag0), "bag slot on the character bar touched")
end

function T.quality_off_with_elvui(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "ElvUI" end end)
  local frame = container(a, 1, 0, 1)
  a.bags[0] = { [1] = LINKS.green }
  a.G.ContainerFrame_Update(frame)
  assert(not overlayOf(a, a.G.ContainerFrame1Item1), "bordered with ElvUI loaded")
end


local function levelOf(a, button)
  local fs = a.ns.ItemLevel.texts[button]
  return fs and fs:IsShown() and fs:GetText()
end

function T.item_level_on_gear_only(load)
  local a = boot(load)
  local frame = container(a, 1, 0, 3)
  a.bags[0] = { [3] = LINKS.epic, [2] = LINKS.cloth, [1] = LINKS.grey }
  a.G.ContainerFrame_Update(frame)
  assert(levelOf(a, a.G.ContainerFrame1Item1) == 496, "no item level on the helm")
  local r, g = a.ns.ItemLevel.texts[a.G.ContainerFrame1Item1]:GetTextColor()
  assert(r == 0.64 and g == 0.21, "item level not quality coloured")
  assert(not levelOf(a, a.G.ContainerFrame1Item2), "item level on a trade good")
  assert(not levelOf(a, a.G.ContainerFrame1Item3), "item level on junk without an equip slot")
end

function T.item_level_character_and_option(load)
  local a = boot(load)
  local head = withId(a.world:MakeFrame("CharacterHeadSlot"), 1)
  a.equipped = { [1] = LINKS.epic }
  a.G.PaperDollItemSlotButton_Update(head)
  assert(levelOf(a, head) == 496, "no item level on the character slot")
  a.ns.UF:Set("itemLevel", "options.character", false, "look")
  assert(not levelOf(a, head), "character item level with the option off")
end

function T.item_level_waits_for_uncached_item(load)
  local a = boot(load, function(a) a.uncached = { [LINKS.epic] = true } end)
  local frame = container(a, 1, 0, 1)
  frame:Show()
  a.bags[0] = { [1] = LINKS.epic }
  a.G.ContainerFrame_Update(frame)
  assert(not levelOf(a, a.G.ContainerFrame1Item1), "level shown before the item loaded")
  a.uncached = {}
  a.world:Fire("GET_ITEM_INFO_RECEIVED")
  assert(levelOf(a, a.G.ContainerFrame1Item1) == 496, "no repaint once the item loaded")
end

return T
