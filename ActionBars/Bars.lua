local _, ns = ...

-- Blizzard's action bars re-anchored into the retail stack. Layout values follow
-- DragonUI's defaults (MIT, (c) NeticSoul): spacing 7, scale 0.9.
local SPACING, SCALE = 7, 0.9
local ABOVE = { "BOTTOMLEFT", "TOPLEFT", 0, SPACING }

-- A 12-button row is 36 * 12 + 7 * 11 = 509 px wide; its left edge sits half that left of centre.
local ROW_HALF, COLUMN_HALF = 255, 255

local BARS = {
  { key = "mainbar", label = "Main bar", pattern = "ActionButton%d", count = 12, watch = "MainMenuBar",
    point = { "BOTTOMLEFT", "UIParent", "BOTTOM", -ROW_HALF, 22 }, columns = 12 },
  { key = "bottomleft", label = "Bottom left bar", pattern = "MultiBarBottomLeftButton%d", count = 12,
    watch = "MultiBarBottomLeft", on = { "mainbar" }, columns = 12 },
  { key = "bottomright", label = "Bottom right bar", pattern = "MultiBarBottomRightButton%d", count = 12,
    watch = "MultiBarBottomRight", on = { "bottomleft", "mainbar" }, columns = 12 },
  { key = "stancebar", label = "Stance bar", pattern = "StanceButton%d", count = 10, watch = "StanceBarFrame",
    on = { "bottomright", "bottomleft", "mainbar" }, columns = 10 },
  { key = "petbar", label = "Pet bar", pattern = "PetActionButton%d", count = 10, watch = "PetActionBarFrame",
    on = { "stancebar", "bottomright", "bottomleft", "mainbar" }, columns = 10 },
  { key = "right", label = "Right bar", pattern = "MultiBarRightButton%d", count = 12, watch = "MultiBarRight",
    point = { "TOPRIGHT", "UIParent", "RIGHT", -5, COLUMN_HALF }, columns = 1 },
  { key = "right2", label = "Right bar 2", pattern = "MultiBarLeftButton%d", count = 12, watch = "MultiBarLeft",
    on = { "right" }, stackPoint = { "TOPRIGHT", "TOPLEFT", -SPACING, 0 }, columns = 1 },
}

ns.ActionBarList = BARS

for _, bar in ipairs(BARS) do
  local fallback = bar.point or BARS[1].point
  ns.Settings:RegisterMovable({
    key = bar.key,
    module = "ActionBars",
    instances = { pattern = bar.pattern, count = bar.count },
    layout = true,
    pinned = true,
    watch = bar.watch,
    stack = bar.on and { on = bar.on, point = bar.stackPoint or ABOVE } or nil,
    defaults = {
      scale = SCALE,
      groupPoint = { unpack(fallback) },
      layout = { columns = bar.columns, spacing = SPACING },
    },
  }, "group", bar.label)
  ns.Settings:RegisterLayout(bar.key, bar.count)
  ns.Settings:RegisterVisibility(bar.key, {})
end

-- BetterBlizzFrames' hide pet/stance bar: the secure buttons move under a hidden frame (out of combat),
-- so Blizzard can keep showing its bar frame; the engine's stack treats the bar as gone.
local hiddenParent = CreateFrame("Frame")
hiddenParent:Hide()
local HIDEABLE = { stancebar = "Hide the stance bar", petbar = "Hide the pet bar" }
local moved = {}

local function applyHide(bar)
  ns.Secure:Run("bars:hide:" .. bar.key, function()
    local on = ns.ActionBars:Active() and ns.UF:Get(bar.key, "options.hideBar") == true
    if on == (moved[bar.key] == true) then return end
    for i = 1, bar.count do
      local button = _G[bar.pattern:format(i)]
      if button then button:SetParent(on and hiddenParent or _G[bar.watch]) end
    end
    moved[bar.key] = on or nil
    ns.UF:Place(bar.key)
    for _, other in ipairs(BARS) do
      if other.on then ns.UF:Place(other.key) end
    end
  end)
end

for _, bar in ipairs(BARS) do
  if HIDEABLE[bar.key] then
    ns.UF.byKey[bar.key].defaults.options.hideBar = false
    ns.Settings:Register(bar.key, { { key = "options.hideBar", kind = "check", label = HIDEABLE[bar.key],
      group = "visibility", scope = "look" } })
    hooksecurefunc(ns.UF, "Restyle", function(_, key) if key == bar.key then applyHide(bar) end end)
    hooksecurefunc(ns.UF, "OnProfileChanged", function() applyHide(bar) end)
    ns:RegisterEvent("PLAYER_LOGIN", function() applyHide(bar) end)
  end
end
