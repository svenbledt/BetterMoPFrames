local T = {}

local function boot(load)
  local a = load()
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  return a
end

function T.runs_now_out_of_combat(load)
  local a = boot(load)
  local ran = 0
  assert(a.ns.Secure:Run("a", function() ran = ran + 1 end) == true)
  assert(ran == 1 and a.ns.Secure:Pending() == 0)
end

function T.queued_until_regen_latest_wins(load)
  local a = boot(load)
  local log = {}
  a.world.inCombat = true
  assert(a.ns.Secure:Run("a", function() log[#log + 1] = "f1" end) == false)
  a.ns.Secure:Run("b", function() log[#log + 1] = "g" end)
  a.ns.Secure:Run("a", function() log[#log + 1] = "f2" end)
  assert(#log == 0 and a.ns.Secure:Pending() == 2)

  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(table.concat(log, ",") == "f2,g", table.concat(log, ","))
  assert(a.ns.Secure:Pending() == 0)
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(#log == 2, "queue ran twice")
end

function T.error_in_one_does_not_block_others(load)
  local a = boot(load)
  local errors, ran = 0, false
  a.G.geterrorhandler = function() return function() errors = errors + 1 end end
  a.world.inCombat = true
  a.ns.Secure:Run("bad", function() error("boom") end)
  a.ns.Secure:Run("good", function() ran = true end)
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(ran and errors == 1 and a.ns.Secure:Pending() == 0)
end

return T
