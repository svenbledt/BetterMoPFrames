local T = {}

local CLASSIC = { "BackgroundTop", "BackgroundMiddle1", "BackgroundMiddle2", "BackgroundBottom", "Background1Slot" }

-- ContainerFrame%d as ContainerFrame.xml (18414) builds it: classic background textures, Item%d buttons with an
-- IconTexture, IDs set backwards by ContainerFrame_GenerateFrame.
local function container(a, index)
  local name = "ContainerFrame" .. index
  local frame = a.world:MakeFrame(name)
  function frame:SetID(v) self.id = v end
  function frame:GetID() return self.id end
  for _, suffix in ipairs(CLASSIC) do a.world:MakeTexture(name .. suffix) end
  for i = 1, 36 do
    local b = a.world:MakeFrame(name .. "Item" .. i)
    b.parent = frame
    function b:SetID(v) self.id = v end
    function b:GetID() return self.id end
    a.world:MakeTexture(name .. "Item" .. i .. "IconTexture")
  end
  return frame
end

local function boot(load, before)
  local a = load()
  local G = a.G
  a.new, a.removed, a.links = {}, {}, {}
  G.C_NewItems = {
    IsNewItem = function(bag, slot) return a.new[bag .. ":" .. slot] end,
    RemoveNewItem = function(bag, slot) a.removed[#a.removed + 1] = bag .. ":" .. slot end,
  }
  G.GetContainerItemLink = function(bag, slot) return a.links[bag .. ":" .. slot] end
  G.GetContainerNumSlots = function() return 0 end
  G.GetContainerItemInfo = function() return nil end
  a.frame = container(a, 1)
  G.ContainerFrame_GenerateFrame = function(frame, size, id)
    frame.size = frame.size or size
    frame.size = size
    frame:SetID(id)
    for i = 1, size do G[frame:GetName() .. "Item" .. i]:SetID(size - i + 1) end
    for _, suffix in ipairs(CLASSIC) do G[frame:GetName() .. suffix]:Show() end
  end
  G.ContainerFrame_Update = function() end
  G.ContainerFrame_UpdateCooldown = function(_, button)
    G[button:GetName() .. "IconTexture"]:SetVertexColor(1, 1, 1)
  end
  for _, n in ipairs({ "BankFrameItemButton_Update", "PaperDollItemSlotButton_Update", "MerchantFrame_UpdateMerchantInfo",
    "MerchantFrame_UpdateBuybackInfo" }) do G[n] = function() end end
  a.original = G.ContainerFrame_GenerateFrame
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

function T.bags_restyle_container(load)
  local a = boot(load)
  a.G.ContainerFrame_GenerateFrame(a.frame, 16, 1)
  for _, suffix in ipairs(CLASSIC) do
    assert(not a.G["ContainerFrame1" .. suffix]:IsShown(), "classic background left: " .. suffix)
  end
  assert(a.frame.backdrop, "no window chrome")
  assert(a.ns.Chrome.IsApplied(a.frame), "bag window without the shared retail frame")
  local back = a.ns.Bags.slotBacks[a.G.ContainerFrame1Item1]
  assert(back and back:GetTexture() == a.ns.Bags.ART.slot, "no retail slot art")
  assert(not a.ns.Bags.slotBacks[a.G.ContainerFrame1Item17], "art on a slot past the bag's size")
  a.G.ContainerFrame_GenerateFrame(a.frame, 16, 6)
  assert(back:GetTexture() == a.ns.Bags.ART.bankSlot, "bank bag without the bank slot art")
end

function T.bags_untouched_with_baganator(load)
  local a = boot(load, function(a) a.G.IsAddOnLoaded = function(n) return n == "Baganator" end end)
  assert(a.G.ContainerFrame_GenerateFrame == a.original, "ContainerFrame_GenerateFrame hooked with Baganator")
  a.G.ContainerFrame_GenerateFrame(a.frame, 16, 1)
  assert(a.G.ContainerFrame1BackgroundTop:IsShown(), "classic background hidden with Baganator")
  assert(not a.frame.backdrop, "chrome drawn with Baganator")
  assert(a.ns.Bags:Blocker() == "Baganator", "Baganator not named as the blocker")
end

function T.bags_unusable_item_tinted_red(load)
  local a = boot(load)
  a.G.ContainerFrame_GenerateFrame(a.frame, 2, 0)
  a.links["0:2"], a.links["0:1"] = "plate", "cloth"
  a.ns.BagItems.ScanRed = function(_, slot) return slot == 2 end
  a.G.ContainerFrame_UpdateCooldown(0, a.G.ContainerFrame1Item1)
  a.G.ContainerFrame_UpdateCooldown(0, a.G.ContainerFrame1Item2)
  local r, g = a.G.ContainerFrame1Item1IconTexture:GetVertexColor()
  assert(r == 1 and g == 0.1, "unusable item not tinted")
  r, g = a.G.ContainerFrame1Item2IconTexture:GetVertexColor()
  assert(r == 1 and g == 1, "usable item tinted")
  a.ns.UF:Set("bagWindow", "options.unusable", false, "look")
  a.G.ContainerFrame_UpdateCooldown(0, a.G.ContainerFrame1Item1)
  r, g = a.G.ContainerFrame1Item1IconTexture:GetVertexColor()
  assert(g == 1, "tinted with the option off")
end

function T.bags_new_item_glow_clears_on_hover(load)
  local a = boot(load)
  a.G.ContainerFrame_GenerateFrame(a.frame, 4, 0)
  a.new["0:4"] = true
  a.G.ContainerFrame_Update(a.frame)
  local button = a.G.ContainerFrame1Item1
  local glow = a.ns.BagItems.glows[button]
  assert(glow and glow:IsShown(), "new item without a glow")
  assert(not a.ns.BagItems.glows[a.G.ContainerFrame1Item2], "glow on an old item")
  button:GetScript("OnEnter")(button)
  assert(not glow:IsShown(), "glow kept after hover")
  assert(a.removed[1] == "0:4", "client not told the item was seen")
end

function T.bags_art_on_disk(load)
  local a = load()
  for _, path in pairs(a.ns.Bags.ART) do
    local rel = path:gsub("^Interface\\AddOns\\BetterMoPFrames\\", ""):gsub("\\", "/") .. ".blp"
    local f = io.open(rel, "rb")
    assert(f, "missing art " .. rel)
    f:close()
  end
end

return T
