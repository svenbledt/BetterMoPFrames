-- What DragonUI's ForeverUI files (vendored here, MIT, see LICENSE.txt) expect from their
-- host addon: the media folder, the primary font and a locale table.
local _, ns = ...

ns._dir = "Interface\\AddOns\\BetterMoPFrames\\Media\\"
ns.Fonts = ns.Fonts or { PRIMARY = "Fonts\\FRIZQT__.TTF" }
ns.L = ns.L or setmetatable({}, { __index = function(_, key) return key end })
