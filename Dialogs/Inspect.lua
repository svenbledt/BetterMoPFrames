-- The inspect window (load-on-demand Blizzard_InspectUI): retail chrome, as DragonUI's
-- modules/inspectframe.lua gives it (MIT, (c) NeticSoul). On 5.4.8 InspectFrame is already a
-- ButtonFrameTemplate with retail-style slots; the frame and its four bottom tabs change. DFUI skips MoP here.
local _, ns = ...

ns.DialogsUI.handlers.inspect = function(ledger, frame)
  ns.Chrome.Apply(frame, "PortraitFrameTemplate")
  ledger:Undo(function() ns.Chrome.Restore(frame) end)
  local tabs = {}
  for i = 1, 4 do tabs[#tabs + 1] = _G["InspectFrameTab" .. i] end
  if #tabs == 4 then
    ns.RetailTabs.Attach(frame, tabs)
    ledger:Undo(function() ns.RetailTabs.Detach(frame) end)
  end
end
