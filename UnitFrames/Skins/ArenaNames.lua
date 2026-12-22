-- Arena names after BetterBlizzFrames' arena options (behaviour only: BBF is All Rights Reserved, nothing of
-- its code or text is used). In an arena, arena, party, target and focus names become a spec and/or a number.
local _, ns = ...

local Names = {}
ns.ArenaNames = Names

-- Common player short forms, keyed by the 5.4.8 specialization ID.
local SHORT = {
  [250] = "Blood", [251] = "Frost", [252] = "Unholy", [102] = "Boomkin", [103] = "Feral", [104] = "Guardian",
  [105] = "Resto", [253] = "BM", [254] = "MM", [255] = "Surv", [62] = "Arcane", [63] = "Fire", [64] = "Frost",
  [268] = "Brew", [269] = "WW", [270] = "MW", [65] = "Holy", [66] = "Prot", [70] = "Ret", [256] = "Disc",
  [257] = "Holy", [258] = "Shadow", [259] = "Assa", [260] = "Combat", [261] = "Sub", [262] = "Ele",
  [263] = "Enh", [264] = "Resto", [265] = "Affli", [266] = "Demo", [267] = "Destro", [71] = "Arms",
  [72] = "Fury", [73] = "Prot",
}
Names.SHORT = SHORT

local arenaOptions = ns.UF.byKey.arena.defaults.options
arenaOptions.specName, arenaOptions.shortSpec, arenaOptions.arenaId, arenaOptions.targetFocus = false, false, false, false
ns.UF.byKey.party.defaults.options.arenaId = false

local function check(key, label)
  return { key = "options." .. key, kind = "check", label = label, group = "text", scope = "look" }
end
ns.Settings:Register("arena", {
  check("specName", "In arenas: spec instead of name"), check("shortSpec", "Short spec names"),
  check("arenaId", "In arenas: arena number"), check("targetFocus", "Same names on target and focus"),
})
ns.Settings:Register("party", { check("arenaId", "In arenas: party number instead of name") })

local function opt(skin, key) return ns.UF:Get(skin, "options." .. key) == true end

function Names.Label(index, specID, useSpec, short, useNumber)
  local text
  if useSpec and specID and specID > 0 then
    text = short and SHORT[specID] or select(2, GetSpecializationInfoByID(specID))
  end
  if useNumber then text = text and (text .. " " .. index) or tostring(index) end
  return text
end

local function arenaIndex(unit)
  for i = 1, 5 do
    if UnitIsUnit(unit, "arena" .. i) then return i end
  end
end

function Names.For(frame)
  if not ns.UF.InArena() then return nil end
  local name = frame:GetName() or ""
  local i = tonumber(name:match("^ArenaEnemyFrame(%d)$"))
  if not i and (name == "TargetFrame" or name == "FocusFrame") and opt("arena", "targetFocus") and frame.unit then
    i = arenaIndex(frame.unit)
  end
  if i then
    return Names.Label(i, GetArenaOpponentSpec(i), opt("arena", "specName"), opt("arena", "shortSpec"),
      opt("arena", "arenaId"))
  end
  local p = tonumber(name:match("^PartyMemberFrame(%d)$"))
  if p and opt("party", "arenaId") then return tostring(p) end
end

local touched = setmetatable({}, { __mode = "k" })

function Names.Apply(frame)
  if type(frame) ~= "table" or not frame.name or not frame.GetName then return end
  local label = Names.For(frame)
  if label then
    frame.name:SetText(label)
    touched[frame] = true
  elseif touched[frame] then
    touched[frame] = nil
    if frame.unit then frame.name:SetText(GetUnitName(frame.unit)) end
  end
end

local FRAMES = { "TargetFrame", "FocusFrame" }
for i = 1, 5 do FRAMES[#FRAMES + 1] = "ArenaEnemyFrame" .. i end
for i = 1, 4 do FRAMES[#FRAMES + 1] = "PartyMemberFrame" .. i end

function Names.Refresh()
  for _, n in ipairs(FRAMES) do Names.Apply(_G[n]) end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  hooksecurefunc("UnitFrame_Update", Names.Apply)
  hooksecurefunc("UnitFrame_OnEvent", function(self, event)
    if event == "UNIT_NAME_UPDATE" then Names.Apply(self) end
  end)
  for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "ARENA_OPPONENT_UPDATE",
    "ARENA_PREP_OPPONENT_SPECIALIZATIONS" }) do
    ns:RegisterEvent(event, Names.Refresh)
  end
  Names.Refresh()
end)
for _, method in ipairs({ "Set", "Reset" }) do
  hooksecurefunc(ns.UF, method, function(_, key) if key == "arena" or key == "party" then Names.Refresh() end end)
end
hooksecurefunc(ns.UF, "OnProfileChanged", Names.Refresh)
