local _, ns = ...

-- The whole action-bar module: off by switch, or when another bar addon owns the bars.
local ActionBars = ns:NewModule("ActionBars", { enabled = true })
ns.ActionBars = ActionBars

local BLOCKERS = { "Bartender4", "Dominos", "ElvUI" }

function ActionBars:Blocker()
  for _, name in ipairs(BLOCKERS) do
    if IsAddOnLoaded(name) then return name end
  end
end

function ActionBars:Active()
  return self.db ~= nil and self.db.enabled and self:Blocker() == nil
end
