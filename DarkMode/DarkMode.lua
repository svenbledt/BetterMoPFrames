-- Dark mode: DragonUI's modules/darkmode.lua (MIT, (c) NeticSoul). Vertex-tints the frame art this addon
-- draws (borders, backgrounds, caps), never icons, portraits, bar fills or glows that carry a colour.
-- Each texture's own colour is kept and given back exactly when it is switched off. Targets: Targets.lua.
local _, ns = ...

local DarkMode = ns:NewModule("DarkMode", { enabled = false })
ns.DarkMode = DarkMode
DarkMode.sources, DarkMode.byKey = {}, {}

function DarkMode:Blocker() return nil end
function DarkMode:Active() return self.db ~= nil and self.db.enabled == true end

ns.UF:RegisterSkin({ key = "darkmode", module = "DarkMode", label = "Dark mode",
  defaults = { options = { intensity = 3, customColor = false, color = { 0.15, 0.15, 0.15 } } } })
local function channel(i, label)
  return { key = "options.color", index = i, kind = "slider", label = label, min = 0, max = 1, step = 0.05,
    group = "color", scope = "look" }
end
ns.Settings:Register("darkmode", {
  { key = "options.intensity", kind = "select", label = "Intensity", group = "features", scope = "look",
    choices = { { value = 1, label = "Light (subtle)" }, { value = 2, label = "Medium (balanced)" },
      { value = 3, label = "Dark (maximum)" } } },
  { key = "options.customColor", kind = "check", label = "Custom colour", group = "color", scope = "look" },
  channel(1, "Red"), channel(2, "Green"), channel(3, "Blue"),
})

local PRESETS = { 0.50, 0.30, 0.15 }
-- Unit frame borders are gold on dark grounds and need 60% of the tint to read as dark (DragonUI's GetUFTintValues).
local UF_FACTOR = 0.6
local tint, ufTint = { 1, 1, 1 }, { 1, 1, 1 }

local function opt(key) return ns.UF:Get("darkmode", "options." .. key) end
local function clamp(v) return math.max(0, math.min(1, tonumber(v) or 0)) end

local function readTint()
  local c = opt("color")
  if opt("customColor") and type(c) == "table" then
    tint[1], tint[2], tint[3] = clamp(c[1]), clamp(c[2]), clamp(c[3])
  else
    local v = PRESETS[opt("intensity")] or PRESETS[3]
    tint[1], tint[2], tint[3] = v, v, v
  end
  for i = 1, 3 do ufTint[i] = tint[i] * UF_FACTOR end
end

-- original[tex]: the colour its owner last gave it; wanted[tex]: our tint while dark mode is on.
local original, wanted, guarded = {}, {}, setmetatable({}, { __mode = "k" })
local writing = false

-- A texture's alpha is its vertex alpha on this client, and the engine hides regions with SetAlpha(0).
local function write(tex, r, g, b)
  local keep = tex.GetAlpha and tex:GetAlpha()
  writing = true
  tex:SetVertexColor(r, g, b)
  if keep then tex:SetAlpha(keep) end
  writing = false
end

-- An outside write while dark is the owner's new colour: kept for the restore, then tinted over again.
local function guard(tex, r, g, b)
  local w = wanted[tex]
  if writing or not w then return end
  original[tex] = { r or 1, g or 1, b or 1 }
  write(tex, w[1], w[2], w[3])
end

local function darken(tex, color)
  if not tex or not tex.SetVertexColor then return end
  if not original[tex] then
    local r, g, b = tex:GetVertexColor()
    original[tex] = { r or 1, g or 1, b or 1 }
  end
  local w = wanted[tex]
  if w and w[1] == color[1] and w[2] == color[2] and w[3] == color[3] then return end
  wanted[tex] = { color[1], color[2], color[3] }
  if not guarded[tex] then
    guarded[tex] = true
    hooksecurefunc(tex, "SetVertexColor", guard)
  end
  write(tex, color[1], color[2], color[3])
end

-- paint(tex, unitFrame): what each target source calls for every texture it owns.
local function paint(tex, unitFrame) darken(tex, unitFrame and ufTint or tint) end
DarkMode.Paint = paint

-- keys: the skins whose Restyle re-runs this source (nil: only full sweeps).
function DarkMode.Register(keys, source)
  DarkMode.sources[#DarkMode.sources + 1] = source
  for _, key in ipairs(keys or {}) do
    local list = DarkMode.byKey[key] or {}
    list[#list + 1] = source
    DarkMode.byKey[key] = list
  end
end

local function restoreAll()
  for tex, o in pairs(original) do
    wanted[tex] = nil
    write(tex, o[1], o[2], o[3])
  end
  wipe(original)
  wipe(wanted)
  DarkMode.applied = false
end

function DarkMode:Refresh()
  if not self:Active() then
    if self.applied then restoreAll() end
    return
  end
  readTint()
  self.applied = true
  for _, source in ipairs(self.sources) do source(paint) end
end

function DarkMode:Sweep(skinKey)
  if not self.applied then return end
  for _, source in ipairs(self.byKey[skinKey] or {}) do source(paint) end
end

-- One central hook: every skin's look (UF:Restyle) re-runs that skin's targets; the darkmode
-- skin's own Restyle is a settings change. Window chrome is tinted as ns.Chrome lays it.
hooksecurefunc(ns.UF, "Restyle", function(_, key)
  if key == "darkmode" then DarkMode:Refresh() else DarkMode:Sweep(key) end
end)
hooksecurefunc(ns.UF, "OnProfileChanged", function() DarkMode:Refresh() end)
hooksecurefunc(ns.Chrome, "ApplyLayout", function(owner)
  local pieces = DarkMode.applied and ns.Chrome.layouts[owner]
  if not pieces then return end
  for _, tex in pairs(pieces) do paint(tex) end
end)

ns:RegisterEvent("PLAYER_LOGIN", function() DarkMode:Refresh() end)
-- Late art (bag slots, micro backgrounds, button art after combat) is caught by a second sweep.
ns:RegisterEvent("PLAYER_ENTERING_WORLD", function() DarkMode:Refresh() end)
ns:RegisterEvent("PLAYER_REGEN_ENABLED", function() if DarkMode.applied then DarkMode:Refresh() end end)
