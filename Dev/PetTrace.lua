-- Temporary (2026-12-21): records which code re-anchors party pet frames in combat,
-- into BetterMoPFramesDB.petTrace; remove once the in-combat pet snap is fixed.
local _, ns = ...

local LIMIT = 40

ns:RegisterEvent("PLAYER_LOGIN", function()
  ns.db.petTrace = {}
  for i = 1, 4 do
    local frame = _G["PartyMemberFrame" .. i .. "PetFrame"]
    if frame then
      hooksecurefunc(frame, "SetPoint", function(_, point, rel, relPoint, x, y)
        local log = ns.db.petTrace
        if not InCombatLockdown() or #log >= LIMIT then return end
        local relName = type(rel) == "table" and rel.GetName and rel:GetName() or tostring(rel)
        log[#log + 1] = {
          at = GetTime(), frame = i, protected = frame:IsProtected() and true or false,
          point = table.concat({ tostring(point), relName, tostring(relPoint), tostring(x), tostring(y) }, " "),
          stack = debugstack(2, 6, 0),
        }
      end)
    end
  end
end)
