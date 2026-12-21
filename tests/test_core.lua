local T = {}

function T.module_gets_defaults_and_lifecycle(load)
  local a = load()
  local mod = a.ns:NewModule("Probe", { scale = 1, colors = { r = 1 } })
  local calls = {}
  function mod:OnInitialize() calls[#calls + 1] = "init" end
  function mod:OnEnable() calls[#calls + 1] = "enable" end

  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  assert(mod.db.scale == 1 and mod.db.colors.r == 1, "defaults not applied")
  assert(a.G.BetterMoPFramesDB.profiles.Default.modules.Probe == mod.db, "module db not saved")
  a.world:Fire("PLAYER_LOGIN")
  assert(table.concat(calls, ",") == "init,enable", table.concat(calls, ","))
end

function T.saved_values_survive_defaults(load)
  local a = load()
  a.G.BetterMoPFramesDB = { profiles = { Default = { modules = { Probe = { scale = 2 } } } } }
  local mod = a.ns:NewModule("Probe", { scale = 1, alpha = 0.5 })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  assert(mod.db.scale == 2 and mod.db.alpha == 0.5)
end

function T.other_addons_loading_is_ignored(load)
  local a = load()
  a.world:Fire("ADDON_LOADED", "Questie")
  assert(a.G.BetterMoPFramesDB == nil)
end

function T.duplicate_module_rejected(load)
  local a = load()
  a.ns:NewModule("Probe")
  assert(not pcall(a.ns.NewModule, a.ns, "Probe"))
end

function T.failing_handler_does_not_stop_others(load)
  local a = load({ skins = false })
  local reported, ran = {}, false
  a.G.geterrorhandler = function() return function(err) reported[#reported + 1] = err end end
  a.ns:RegisterEvent("TEST_EVENT", function() error("boom") end)
  a.ns:RegisterEvent("TEST_EVENT", function() ran = true end)
  a.world:Fire("TEST_EVENT")
  assert(ran, "second handler skipped")
  assert(#reported == 1 and tostring(reported[1]):find("boom"), "error not reported")
end

return T
