local T = {}

local BARS = {
  { key = "mainbar", watch = "MainMenuBar", pattern = "ActionButton%d", count = 12 },
  { key = "bottomleft", watch = "MultiBarBottomLeft", pattern = "MultiBarBottomLeftButton%d", count = 12 },
  { key = "bottomright", watch = "MultiBarBottomRight", pattern = "MultiBarBottomRightButton%d", count = 12 },
  { key = "right", watch = "MultiBarRight", pattern = "MultiBarRightButton%d", count = 12 },
  { key = "right2", watch = "MultiBarLeft", pattern = "MultiBarLeftButton%d", count = 12 },
  { key = "petbar", watch = "PetActionBarFrame", pattern = "PetActionButton%d", count = 10 },
  { key = "stancebar", watch = "StanceBarFrame", pattern = "StanceButton%d", count = 10 },
}

-- Every bar frame and button the skins use, shown, buttons protected as in game.
local function bootBars(load)
  local a = load()
  for _, bar in ipairs(BARS) do
    local watch = a.world:MakeFrame(bar.watch)
    watch:Show()
    for i = 1, bar.count do
      local b = a.world:MakeFrame(bar.pattern:format(i), true)
      b:SetParent(watch)
      b:SetPoint("CENTER", watch, "CENTER", 0, 0)
    end
  end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function anchoredTo(frame)
  local _, rel = frame:GetPoint(1)
  return rel
end

function T.bars_registered_as_groups(load)
  local a = bootBars(load)
  for _, bar in ipairs(BARS) do
    local skin = a.ns.UF.byKey[bar.key]
    assert(skin and skin.movable == "group", bar.key .. " not a movable group")
    local keys = {}
    for _, e in ipairs(a.ns.Settings:For(bar.key)) do keys[e.key] = true end
    assert(keys["layout.columns"] and keys["layout.spacing"], bar.key .. " has no layout settings")
  end
end

function T.default_stack(load)
  local a = bootBars(load)
  local G = a.G
  assert(anchoredTo(G.MultiBarBottomLeftButton1) == G.ActionButton1, "bottom left not on the main bar")
  assert(anchoredTo(G.MultiBarBottomRightButton1) == G.MultiBarBottomLeftButton1, "bottom right not on bottom left")
  G.MultiBarBottomLeft:Hide()
  assert(anchoredTo(G.MultiBarBottomRightButton1) == G.ActionButton1, "gap not closed")
  assert(anchoredTo(G.MultiBarLeftButton1) == G.MultiBarRightButton1, "right 2 not beside right")
  assert(anchoredTo(G.ActionButton2) == G.ActionButton1, "main bar not laid out")
end

function T.main_bar_drag_carries_stack(load)
  local a = bootBars(load)
  a.ns.UF:Set("mainbar", "groupPoint", { "BOTTOM", "UIParent", "BOTTOM", 0, 200 }, "place")
  assert(anchoredTo(a.G.MultiBarBottomLeftButton1) == a.G.ActionButton1, "stack left behind")
end

function T.only_changes_saved(load)
  local a = bootBars(load)
  assert(next(a.ns.UF.db.overrides) == nil, "defaults written to the profile")
end

return T
