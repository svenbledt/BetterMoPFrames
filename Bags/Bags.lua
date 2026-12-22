local _, ns = ...

-- Retail look for Blizzard's own bag windows (ContainerFrame1-13) and bank slots: DragonUI's bags_skin,
-- bags_usability and bags_newitems (MIT, NeticSoul), on 5.4.8's frames. Why not Bagster: docs/2026-12-22-bags-port.md.
local Bags = ns:NewModule("Bags", { enabled = true })
ns.Bags = Bags

-- Owner's rule 2026-12-22: DragonUI's bags only while no other bag addon runs.
local BLOCKERS = { "Baganator", "Bagnon", "ArkInventory", "AdiBags", "Combuctor", "OneBag3", "OneBank3",
  "Inventorian", "LiteBag", "cargBags_Nivaya", "ElvUI" }
function Bags:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end
function Bags:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.UF:RegisterSkin({ key = "bagWindow", module = "Bags", label = "Bag windows",
  defaults = { options = { skin = true, unusable = true, newItems = true, sort = true, combined = false } } })
ns.Settings:Register("bagWindow", {
  { key = "options.skin", kind = "check", label = "Retail look (needs /reload)", group = "features", scope = "look" },
  { key = "options.unusable", kind = "check", label = "Tint items you cannot use red", group = "features",
    scope = "look" },
  { key = "options.newItems", kind = "check", label = "Glow on new items", group = "features", scope = "look" },
  { key = "options.sort", kind = "check", label = "Sort button on the backpack", group = "features", scope = "look" },
  { key = "options.combined", kind = "check", label = "Combined bag window (all bags and the bank in one)",
    group = "features", scope = "look" },
})
local function opt(key) return ns.UF:Get("bagWindow", "options." .. key) end
Bags.opt = opt

local ART = { slot = ns.UF.Media("Bags\\bagsitemslot2x"), bankSlot = ns.UF.Media("Bags\\bagsitembankslot2x"),
  rock = ns.UF.Media("Bags\\UI-Background-RockCata") }
Bags.ART = ART
local CLASSIC = { "BackgroundTop", "BackgroundMiddle1", "BackgroundMiddle2", "BackgroundBottom", "Background1Slot" }
local BACKDROP = { bgFile = ART.rock, tile = true, tileSize = 256, insets = { left = 3, right = 3, top = 3, bottom = 3 } }

-- The one place a window gets its frame: rock backdrop under the shared retail frame (ns.Chrome),
-- the bag icon in its portrait ring.
function Bags.chrome(frame)
  frame:SetBackdrop(BACKDROP)
  frame:SetBackdropColor(1, 1, 1, 1)
  if ns.Chrome then
    ns.Chrome.Apply(frame, "PortraitFrameTemplate", { stock = false, portrait = { "$parentPortrait" },
      close = "$parentCloseButton" })
  end
end

local slotBacks, chromed = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
Bags.slotBacks = slotBacks

-- Blizzard's NormalTexture (the slot ring) stays; the retail empty-slot art goes underneath the icon.
local function slotBack(button, bank)
  local tex = slotBacks[button]
  if not tex then
    tex = button:CreateTexture(nil, "BACKGROUND")
    tex:SetSize(37, 37)
    tex:SetPoint("CENTER", button, "CENTER", 0, 0)
    slotBacks[button] = tex
  end
  tex:SetTexture(bank and ART.bankSlot or ART.slot)
  tex:Show()
end

function Bags.StyleContainer(frame)
  if not opt("skin") then return end
  local name = frame:GetName()
  for _, suffix in ipairs(CLASSIC) do
    local tex = _G[name .. suffix]
    if tex then tex:Hide() end
  end
  if not chromed[frame] then
    chromed[frame] = true
    Bags.chrome(frame)
  end
  local bank = ns.ItemSlots.Context(frame:GetID()) == "bank"
  for i = 1, frame.size or 0 do
    local button = _G[name .. "Item" .. i]
    if button then slotBack(button, bank) end
  end
end

function Bags:StyleBank()
  if not opt("skin") then return end
  for i = 1, 28 do
    local button = _G["BankFrameItem" .. i]
    if button then slotBack(button, true) end
  end
end

function Bags:Build()
  if self.built then return end
  self.built = true
  hooksecurefunc("ContainerFrame_GenerateFrame", Bags.StyleContainer)
  self:StyleBank()
  if ns.BagItems then ns.BagItems:Install() end
  if ns.BagSort then ns.BagSort:Install() end
  if ns.Bagster then ns.Bagster:Install() end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if Bags:Active() then Bags:Build() end
end)
