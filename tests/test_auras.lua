local T = {}

local MEDIA = "Interface\\AddOns\\BetterMoPFrames\\Media\\"

local function boot(load)
  local a = load()
  a.world:MakeFrame("TargetFrame")
  local buff = a.world:MakeFrame("TargetFrameBuff1")
  local debuff = a.world:MakeFrame("TargetFrameDebuff1")
  local slot = a.world:MakeTexture("TargetFrameDebuff1Border")
  slot:SetVertexColor(0.8, 0, 0)
  local hidden = a.world:MakeFrame("TargetFrameBuff2")
  hidden:Hide()
  a.G.TargetFrame_UpdateAuras = function() end
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  a.world:Fire("PLAYER_LOGIN")
  return a, buff, debuff, slot, hidden
end

local function borders(button)
  local found = {}
  for _, t in ipairs(button.textures or {}) do
    if t:GetTexture() == MEDIA .. "Shared\\uiactionbar2x" then found[#found + 1] = t end
  end
  return found
end

function T.aura_buttons_get_one_border(load)
  local a, buff, debuff, slot, hidden = boot(load)
  a.G.TargetFrame_UpdateAuras(a.G.TargetFrame)
  a.G.TargetFrame_UpdateAuras(a.G.TargetFrame)
  assert(#borders(buff) == 1, "buff border count " .. #borders(buff))
  assert(#borders(debuff) == 1)
  assert(#borders(hidden) == 0, "bordered a hidden button")
end

function T.debuff_border_takes_blizzard_type_colour(load)
  local a, _, debuff, slot = boot(load)
  a.G.TargetFrame_UpdateAuras(a.G.TargetFrame)
  local r, g = borders(debuff)[1]:GetVertexColor()
  assert(r == 0.8 and g == 0, "debuff colour not copied")
  assert(slot:GetAlpha() == 0, "stock debuff border still visible")
end

return T
