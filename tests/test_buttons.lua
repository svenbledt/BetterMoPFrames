local T = {}

local BARS = {
  { watch = "MainMenuBar", pattern = "ActionButton%d", count = 12 },
  { watch = "MultiBarBottomLeft", pattern = "MultiBarBottomLeftButton%d", count = 12 },
  { watch = "MultiBarBottomRight", pattern = "MultiBarBottomRightButton%d", count = 12 },
  { watch = "MultiBarRight", pattern = "MultiBarRightButton%d", count = 12 },
  { watch = "MultiBarLeft", pattern = "MultiBarLeftButton%d", count = 12 },
  { watch = "PetActionBarFrame", pattern = "PetActionButton%d", count = 10 },
  { watch = "StanceBarFrame", pattern = "StanceButton%d", count = 10 },
}

-- Blizzard's action buttons with the named regions ActionButtonTemplate gives them.
local function bootButtons(load, before, afterLoad)
  local a = load()
  a.world:MakeFrame("MainMenuBarArtFrame"):Show()
  for _, bar in ipairs(BARS) do
    local watch = a.world:MakeFrame(bar.watch)
    watch:Show()
    for i = 1, bar.count do
      local name = bar.pattern:format(i)
      local b = a.world:MakeFrame(name, true)
      b:SetParent(watch)
      b:Show()
      b.action = i
      b:CreateTexture(name .. "Icon", "BACKGROUND")
      b:CreateTexture(name .. "Flash", "ARTWORK")
      b:CreateTexture(name .. "Border", "OVERLAY")
      b:SetNormalTexture(b:CreateTexture(name .. "NormalTexture"))
      b:CreateFontString(name .. "HotKey")
      b:CreateFontString(name .. "Count")
      b:CreateFontString(name .. "Name")
      a.world:MakeFrame(name .. "Cooldown"):SetParent(b)
    end
  end
  if before then before(a) end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  if afterLoad then afterLoad(a) end
  a.world:Fire("PLAYER_LOGIN")
  return a
end

local function hasArt(tex, sheet)
  return tex and (tex:GetTexture() or ""):find(sheet, 1, true) ~= nil
end

local function frameArt(a, name)
  return a.ns.Buttons.art[a.G[name]]
end

function T.buttons_get_retail_frame(load)
  local a = bootButtons(load)
  for _, name in ipairs({ "ActionButton1", "MultiBarLeftButton12", "PetActionButton3", "StanceButton1" }) do
    local art = frameArt(a, name)
    assert(art and hasArt(art.frame, "uiactionbar2x_new"), name .. " has no retail frame")
    assert(a.G[name .. "NormalTexture"]:GetAlpha() == 0, name .. " keeps the stock square")
    assert(hasArt(a.G[name]:GetPushedTexture(), "uiactionbar2x_new2"), name .. " stock pushed art")
  end
  assert(hasArt(a.G.ActionButton1Border, "uiactionbar2x_new2"), "equipped border stock")
  assert(select(1, a.G.ActionButton1Icon:GetTexCoord()) == 0.05, "icon not cropped")
end

function T.masque_keeps_stock_art(load)
  local a = bootButtons(load, function(a)
    a.G.IsAddOnLoaded = function(name) return name == "Masque" end
  end)
  assert(frameArt(a, "ActionButton1") == nil, "art drawn under Masque")
  assert(a.G.ActionButton1NormalTexture:GetAlpha() ~= 0, "stock square hidden under Masque")
  assert(a.ns.Buttons:SkinBlocked() == "Masque")
end

function T.restyle_in_combat_waits(load)
  local a = bootButtons(load, nil, function(a) a.world.inCombat = true end)
  assert(frameArt(a, "ActionButton1") == nil, "protected buttons restyled in combat")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(frameArt(a, "ActionButton1"), "restyle not applied after combat")
end

function T.buttons_skip_when_module_off(load)
  local a = bootButtons(load, nil, function(a) a.ns.ActionBars.db.enabled = false end)
  assert(frameArt(a, "ActionButton1") == nil, "art drawn with the module off")
end

return T
