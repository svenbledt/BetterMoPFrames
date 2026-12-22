-- The inspect window (load-on-demand Blizzard_InspectUI): retail chrome, as DragonUI's
-- modules/inspectframe.lua gives it (MIT, (c) NeticSoul). On 5.4.8 InspectFrame is already a
-- ButtonFrameTemplate with retail-style slots and tabs, so only the frame changes; DragonflightUI skips MoP here.
local _, ns = ...

ns.DialogsUI.handlers.inspect = function(ledger, frame)
  ns.Chrome.Apply(frame, "PortraitFrameTemplate")
  ledger:Undo(function() ns.Chrome.Restore(frame) end)
end
