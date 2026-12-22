local _, ns = ...

-- Item level on gear icons in bags, bank, character panel and merchant.
-- Ported from DragonUI's itemlevel.lua (MIT, NeticSoul). 5.4.8 has no GetDetailedItemLevelInfo: the base level.
local ItemLevel = ns:NewModule("ItemLevel", { enabled = true })
ns.ItemLevel = ItemLevel

function ItemLevel:Blocker()
  if IsAddOnLoaded("ElvUI") then return "ElvUI" end
end
function ItemLevel:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

local POSITIONS = { BOTTOM = { "BOTTOM", 0, 2 }, CENTER = { "CENTER", 0, 0 }, TOP = { "TOP", 0, -2 } }
ns.UF:RegisterSkin({ key = "itemLevel", module = "ItemLevel", label = "Item level",
  defaults = { options = { size = 12, position = "BOTTOM", qualityColor = true, bags = true, bank = true,
    character = true, merchant = true } } })
ns.Settings:Register("itemLevel", {
  { key = "options.size", kind = "slider", label = "Text size", min = 8, max = 18, step = 1, group = "features",
    scope = "look" },
  { key = "options.position", kind = "select", label = "Position", group = "features", scope = "look",
    choices = { { value = "BOTTOM", label = "Bottom" }, { value = "CENTER", label = "Centre" },
      { value = "TOP", label = "Top" } } },
  { key = "options.qualityColor", kind = "check", label = "Quality colour", group = "features", scope = "look" },
  { key = "options.bags", kind = "check", label = "Bags", group = "features", scope = "look" },
  { key = "options.bank", kind = "check", label = "Bank", group = "features", scope = "look" },
  { key = "options.character", kind = "check", label = "Character panel", group = "features", scope = "look" },
  { key = "options.merchant", kind = "check", label = "Merchant", group = "features", scope = "look" },
})
local function opt(key) return ns.UF:Get("itemLevel", "options." .. key) end

-- Equip slots that carry a level the client never shows (DragonUI's list).
local NOT_GEAR = { [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true,
  INVTYPE_AMMO = true, INVTYPE_BODY = true, INVTYPE_TABARD = true }
local texts = setmetatable({}, { __mode = "k" })
ItemLevel.texts = texts

local function text(button)
  local fs = texts[button]
  if not fs then
    fs = button:CreateFontString(nil, "OVERLAY")
    fs:SetJustifyH("CENTER")
    texts[button] = fs
  end
  local p = POSITIONS[opt("position")] or POSITIONS.BOTTOM
  fs:SetFont(ns.Media.Font("Fonts\\FRIZQT__.TTF"), opt("size"), "OUTLINE")
  fs:ClearAllPoints()
  fs:SetPoint(p[1], button, p[1], p[2], p[3])
  return fs
end

function ItemLevel.Level(link)
  if not link then return nil end
  local _, _, quality, level, _, _, _, _, equipLoc = GetItemInfo(link)
  if not level or level <= 0 or NOT_GEAR[equipLoc or ""] then return nil end
  return level, quality
end

function ItemLevel.Paint(button, link, context)
  local level, quality
  if opt(context) then level, quality = ItemLevel.Level(link) end
  if not level then
    if texts[button] then texts[button]:Hide() end
    return
  end
  local fs = text(button)
  fs:SetText(level)
  local r, g, b = 1, 1, 1
  if opt("qualityColor") and quality then r, g, b = GetItemQualityColor(quality) end
  fs:SetTextColor(r, g, b)
  fs:Show()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if not ItemLevel:Active() then return end
  ns.ItemSlots:Register(ItemLevel.Paint)
  ns.ItemSlots:Install()
end)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key) if key == "itemLevel" then ns.ItemSlots:Repaint() end end)
end
ns.Media.Use(function() if ns.UF.enabled then ns.ItemSlots:Repaint() end end)
