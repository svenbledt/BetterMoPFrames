local T = {}

local function boot(load, saved)
  local a = load()
  a.G.BetterMoPFramesDB = saved
  local mod = a.ns:NewModule("Bars", { scale = 1, rows = { count = 2 } })
  a.world:Fire("ADDON_LOADED", "BetterMoPFrames")
  return a, mod
end

function T.new_character_uses_default_profile(load)
  local a = boot(load)
  assert(a.ns:GetProfileName() == "Default")
  assert(a.G.BetterMoPFramesDB.characters["Tester - Whitemane"].profile == "Default")
end

function T.character_keeps_its_own_profile(load)
  local saved = {
    profiles = { Default = {}, Healer = { modules = { Bars = { scale = 3 } } } },
    characters = { ["Tester - Whitemane"] = { profile = "Healer" } },
  }
  local a, mod = boot(load, saved)
  assert(a.ns:GetProfileName() == "Healer")
  assert(mod.db.scale == 3 and mod.db.rows.count == 2)
end

function T.set_profile_rebinds_and_notifies(load)
  local a, mod = boot(load)
  local changed = 0
  function mod:OnProfileChanged() changed = changed + 1 end
  mod.db.scale = 5
  assert(a.ns:SetProfile("Tank"))
  assert(mod.db.scale == 1 and changed == 1)
  assert(a.ns:SetProfile("Default"))
  assert(mod.db.scale == 5)
end

function T.profile_changes_refused_in_combat(load)
  local a = boot(load)
  a.world.inCombat = true
  local ok, err = a.ns:SetProfile("Tank")
  assert(not ok and err == "in combat")
  assert(a.ns:GetProfileName() == "Default")
end

function T.copy_reset_delete(load)
  local a, mod = boot(load)
  mod.db.scale = 4
  a.ns:SetProfile("Tank")
  assert(a.ns:CopyProfile("Default"))
  assert(mod.db.scale == 4)
  mod.db.scale = 9
  assert(a.G.BetterMoPFramesDB.profiles.Default.modules.Bars.scale == 4, "copy is shared, not deep")
  assert(a.ns:ResetProfile())
  assert(mod.db.scale == 1)
  assert(not a.ns:DeleteProfile("Tank"), "deleted the profile in use")
  assert(a.ns:DeleteProfile("Default"))
  assert(table.concat(a.ns:GetProfileNames(), ",") == "Tank")
end

function T.spec_profiles_follow_spec_changes(load)
  local a, mod = boot(load)
  local changed = 0
  function mod:OnProfileChanged() changed = changed + 1 end
  assert(a.ns:SetSpecProfilesEnabled(true))
  assert(a.ns:SetSpecProfile(2, "Heal"))
  assert(a.ns:GetProfileName() == "Default" and changed == 0)

  a.world.specGroup = 2
  a.world:Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
  assert(a.ns:GetProfileName() == "Heal" and changed == 1)
  assert(a.ns:SetProfile("Heal2"))
  local on, first, second = a.ns:GetSpecProfiles()
  assert(on and first == "Default" and second == "Heal2", tostring(second))

  a.ns:SetSpecProfilesEnabled(false)
  assert(a.ns:GetProfileName() == "Default")
end

function T.spec_change_in_combat_waits_for_regen(load)
  local a = boot(load)
  a.ns:SetSpecProfilesEnabled(true)
  a.ns:SetSpecProfile(2, "Heal")
  a.world.inCombat, a.world.specGroup = true, 2
  a.world:Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
  assert(a.ns:GetProfileName() == "Default")
  a.world.inCombat = false
  a.world:Fire("PLAYER_REGEN_ENABLED")
  assert(a.ns:GetProfileName() == "Heal")
end

function T.login_settles_spec_profile_silently(load)
  local saved = {
    profiles = { Default = {}, Heal = {} },
    characters = { ["Tester - Whitemane"] = { profile = "Default", bySpec = true, specProfiles = { [2] = "Heal" } } },
  }
  local a, mod = boot(load, saved)
  local changed, enabledOn = 0, nil
  function mod:OnProfileChanged() changed = changed + 1 end
  function mod:OnEnable() enabledOn = a.ns:GetProfileName() end
  a.world.specGroup = 2
  a.world:Fire("PLAYER_LOGIN")
  assert(enabledOn == "Heal" and changed == 0)
end

function T.deleting_a_spec_profile_falls_back(load)
  local a = boot(load)
  a.ns:SetSpecProfilesEnabled(true)
  a.ns:SetSpecProfile(2, "Heal")
  assert(a.ns:DeleteProfile("Heal"))
  a.world.specGroup = 2
  a.world:Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
  assert(a.ns:GetProfileName() == "Default")
end

function T.export_import_round_trip(load)
  local a, mod = boot(load)
  mod.db.scale = 2
  mod.db.rows.count = 2
  local text = assert(a.ns:ExportProfile())
  assert(text:sub(1, 6) == "!BMF1!")

  local b, modB = boot(load)
  assert(b.ns:ImportProfile("  " .. text .. "\n", "Shared"))
  local stored = b.G.BetterMoPFramesDB.profiles.Shared.modules.Bars
  assert(stored.scale == 2 and stored.rows == nil, "defaults were exported")
  b.ns:SetProfile("Shared")
  assert(modB.db.scale == 2 and modB.db.rows.count == 2)
end

function T.import_rejects_bad_input(load)
  local a = boot(load)
  assert(not a.ns:ImportProfile("hello", "X"))
  assert(not a.ns:ImportProfile("!BMF1!@@@@", "X"))
  local good = a.ns:ExportProfile()
  local ok, err = a.ns:ImportProfile(good, "Default")
  assert(not ok and err == "profile already exists")
end

function T.import_drops_non_data_values(load)
  local a = boot(load)
  local LibSerialize = a.G.LibStub("LibSerialize")
  local LibDeflate = a.G.LibStub("LibDeflate")
  local payload = { schemaVersion = 1, modules = { Bars = { scale = 2, [true] = 1 } } }
  local text = "!BMF1!" .. LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(LibSerialize:Serialize(payload)))
  assert(a.ns:ImportProfile(text, "X"))
  local bars = a.G.BetterMoPFramesDB.profiles.X.modules.Bars
  assert(bars.scale == 2 and bars[true] == nil)

  payload.schemaVersion = 99
  text = "!BMF1!" .. LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(LibSerialize:Serialize(payload)))
  local ok, err = a.ns:ImportProfile(text, "Y")
  assert(not ok and err:find("newer"), tostring(err))
end

return T
