-- BBF bigDebuffs.lua: the most important crowd control, immunity or defensive drawn over the portrait.
local T = {}

local function boot(load)
  local a = load()
  local w, G = a.world, a.G
  local f = w:MakeFrame("TargetFrame", true)
  f.unit = "target"
  w:MakeFrame("TargetFrameHealthBar")
  w:MakeFrame("TargetFrameManaBar")
  f:CreateTexture("TargetFramePortrait", "BACKGROUND")
  w:MakeFontString("TargetFrameTextureFrameLevelText")
  G.UnitExists = function() return true end
  G.UnitClassification = function() return "normal" end
  G.UnitPowerType = function() return 0, "MANA" end
  a.debuffs, a.buffs, a.now = {}, {}, 100
  G.GetTime = function() return a.now end
  local function aura(list)
    return function(_, i)
      local x = list[i]
      if x then return "Aura" .. x.id, "", "icon" .. x.id, 0, nil, x.duration or 8, x.expires or 108, nil, nil, nil, x.id end
    end
  end
  G.UnitDebuff, G.UnitBuff = aura(a.debuffs), aura(a.buffs)
  w:Fire("ADDON_LOADED", "BetterMoPFrames")
  w:Fire("PLAYER_LOGIN")
  return a
end

function T.priority_aura_over_the_portrait(load)
  local a = boot(load)
  local UF, G, Big = a.ns.UF, a.G, a.ns.BigDebuffs
  UF:Set("target", "options.bigDebuffs", true, "look")
  local slot = Big.Slot(G.TargetFrame)
  assert(slot and not slot.icon:IsShown(), "icon without an aura")
  a.debuffs[1] = { id = 339 }
  Big.Update("target")
  assert(slot.icon:IsShown() and slot.icon.portrait == "icon339", "root not shown")
  a.debuffs[2] = { id = 118 }
  Big.Update("target")
  assert(slot.icon.portrait == "icon118", "crowd control does not beat a root")
  a.buffs[1] = { id = 642 }
  Big.Update("target")
  assert(slot.icon.portrait == "icon642", "immunity does not beat crowd control")
  assert(slot.timer:GetText() == "8", "timer: " .. tostring(slot.timer:GetText()))
  UF:Set("target", "options.bigDebuffs", false, "look")
  assert(not slot.icon:IsShown(), "icon left with the option off")
end

return T
