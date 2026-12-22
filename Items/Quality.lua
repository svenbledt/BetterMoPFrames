local _, ns = ...

-- Quality-coloured glow round item slots in bags, bank, character panel and merchant.
-- Ported from DragonUI's itemquality.lua (MIT, NeticSoul); colours are the client's own GetItemQualityColor.
local ItemQuality = ns:NewModule("ItemQuality", { enabled = true })
ns.ItemQuality = ItemQuality

function ItemQuality:Blocker()
  if IsAddOnLoaded("ElvUI") then return "ElvUI" end
end
function ItemQuality:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end

ns.UF:RegisterSkin({ key = "itemQuality", module = "ItemQuality", label = "Item quality borders",
  defaults = { options = { minQuality = 2, bags = true, bank = true, character = true, merchant = true } } })
ns.Settings:Register("itemQuality", {
  { key = "options.minQuality", kind = "slider", label = "Lowest quality shown (0 grey, 2 green, 4 epic)", min = 0,
    max = 4, step = 1, group = "features", scope = "look" },
  { key = "options.bags", kind = "check", label = "Bags", group = "features", scope = "look" },
  { key = "options.bank", kind = "check", label = "Bank", group = "features", scope = "look" },
  { key = "options.character", kind = "check", label = "Character panel", group = "features", scope = "look" },
  { key = "options.merchant", kind = "check", label = "Merchant", group = "features", scope = "look" },
})
local function opt(key) return ns.UF:Get("itemQuality", "options." .. key) end

-- DragonUI's alphas: poor and common faint, the rest strong.
local ALPHA = { [0] = 0.5, [1] = 0.5, [2] = 0.8, [3] = 0.8, [4] = 0.8 }
local overlays = setmetatable({}, { __mode = "k" })
ItemQuality.overlays = overlays

local function overlay(button)
  local tex = overlays[button]
  if tex then return tex end
  tex = button:CreateTexture(nil, "OVERLAY", nil, 6)
  tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  tex:SetBlendMode("ADD")
  tex:SetPoint("CENTER", button, "CENTER", 0, 0)
  -- 70/37 puts Blizzard's action-button ring on the slot edge rather than inside the icon.
  local w, h = button:GetWidth(), button:GetHeight()
  tex:SetSize((w > 0 and w or 37) * 70 / 37, (h > 0 and h or 37) * 70 / 37)
  overlays[button] = tex
  return tex
end

function ItemQuality.Paint(button, link, context)
  local quality = link and opt(context) and ns.ItemSlots.Quality(link)
  if not quality or quality < opt("minQuality") then
    if overlays[button] then overlays[button]:Hide() end
    return
  end
  local r, g, b = GetItemQualityColor(quality)
  local tex = overlay(button)
  tex:SetVertexColor(r, g, b, ALPHA[quality] or 0.9)
  tex:Show()
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if not ItemQuality:Active() then return end
  ns.ItemSlots:Register(ItemQuality.Paint)
  ns.ItemSlots:Install()
end)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key) if key == "itemQuality" then ns.ItemSlots:Repaint() end end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", function() ns.ItemSlots:Repaint() end)
