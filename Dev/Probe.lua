-- Records at login which UnitFrames/Names.lua entries exist in this client, into
-- BetterMoPFramesDB.probe, so the registry can be checked without a chat paste.
local _, ns = ...

local function probe()
  for _, addon in ipairs(ns.Names.addons) do LoadAddOn(addon) end
  local missing, present = {}, 0
  for _, name in ipairs(ns.Names:Expand()) do
    if _G[name] == nil then
      missing[#missing + 1] = name
    else
      present = present + 1
    end
  end
  for _, name in ipairs(ns.Names.api) do
    if _G[name] == nil then
      missing[#missing + 1] = name
    else
      present = present + 1
    end
  end
  for _, m in ipairs(ns.Names.methods) do
    local obj = _G[m.object]
    if obj == nil or type(obj[m.method]) ~= "function" then
      missing[#missing + 1] = m.object .. ":" .. m.method
    end
  end
  local layers = {}
  for _, name in ipairs({ "PlayerPVPIcon", "PlayerStatusTexture", "PlayerRestIcon", "PlayerPortrait" }) do
    local r = _G[name]
    local parent = type(r) == "table" and r.GetParent and r:GetParent()
    if parent and r.GetDrawLayer then
      local layer, sub = r:GetDrawLayer()
      layers[name] = { parent = parent:GetName() or "?", level = parent:GetFrameLevel(), layer = layer, sub = sub }
    end
  end
  local micro = {}
  for _, name in ipairs({ "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton",
    "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "PVPMicroButton", "LFDMicroButton",
    "CompanionsMicroButton", "EJMicroButton", "StoreMicroButton", "MainMenuMicroButton", "HelpMicroButton" }) do
    local b = _G[name]
    if type(b) == "table" and b.IsShown then
      local tip = b.tooltipText
      micro[#micro + 1] = name .. " shown=" .. tostring(b:IsShown()) .. " x=" .. tostring(b.GetLeft and b:GetLeft())
        .. " tip=" .. tostring(tip)
    end
  end
  ns.db.probe = { at = time(), missing = missing, present = present, layers = layers, micro = micro }
  ns.db.petTrace = nil
end

ns:RegisterEvent("PLAYER_LOGIN", probe)

-- First nameplate seen: object types of its children and regions, to check the TidyPlates layout.
local function types(...)
  local out = {}
  for i = 1, select("#", ...) do
    local o = select(i, ...)
    out[i] = o and o.GetObjectType and o:GetObjectType() or "?"
  end
  return out
end

-- Owner 2026-12-23: channels on enemy plates kept the cast art. Records what the client feeds a plate's
-- cast bar (range, values over time, the fill's own crop) and, for the target, UnitChannelInfo.
local castLog
local function sample(p, rec)
  local fill = p.cast:GetStatusBarTexture()
  local l, _, _, _, r = fill:GetTexCoord()
  rec.values[#rec.values + 1] = string.format("%.2f v=%.3f fillW=%.1f/%.1f tc=%.2f-%.2f", GetTime() - rec.t0,
    p.cast:GetValue() or -1, fill:GetWidth(), p.cast:GetWidth(), l or -1, r or -1)
end

local function probeCast(p)
  local cast = p.cast
  local rec
  cast:HookScript("OnShow", function()
    if not (ns.db and ns.db.probe) then return end
    castLog = castLog or {}
    ns.db.probe.casts = castLog
    local lo, hi = cast:GetMinMaxValues()
    rec = { t0 = GetTime(), spell = p.spell and p.spell:GetText(), name = p.name:GetText(),
      range = tostring(lo) .. "-" .. tostring(hi), shield = p.shield and p.shield:IsShown(), values = {} }
    if UnitExists("target") and UnitName("target") == rec.name then
      rec.targetChannel = tostring((UnitChannelInfo("target")))
      rec.targetCast = tostring((UnitCastingInfo("target")))
    end
    table.insert(castLog, 1, rec)
    if #castLog > 12 then table.remove(castLog) end
    sample(p, rec)
  end)
  cast:HookScript("OnValueChanged", function()
    if rec and #rec.values < 12 then sample(p, rec) end
  end)
  cast:HookScript("OnHide", function()
    if rec then rec.lasted = string.format("%.2f", GetTime() - rec.t0) end
    rec = nil
  end)
end

function ns.ProbePlate(plate, p)
  if p and p.cast and p.spell then probeCast(p) end
  if not ns.db or not ns.db.probe or ns.db.probe.plates then return end
  local bars, names = plate:GetChildren()
  local rec = { name = plate:GetName(), children = plate:GetNumChildren(), plateRegions = types(plate:GetRegions()) }
  if bars then rec.bars = { children = types(bars:GetChildren()), regions = types(bars:GetRegions()) } end
  if names then rec.names = { regions = types(names:GetRegions()) } end
  if bars then
    local _, cast = bars:GetChildren()
    if cast then rec.cast = { regions = types(cast:GetRegions()) } end
  end
  ns.db.probe.plates = rec
end

-- Five seconds after login, once every layout pass is done: the game menu button as drawn.
local function lateProbe()
  local b = _G["MainMenuMicroButton"]
  if type(b) ~= "table" or not b.GetNormalTexture then return end
  local n = b:GetNormalTexture()
  local p, rel, rp, x, y = b:GetPoint(1)
  local bar = _G["MainMenuBarPerformanceBar"]
  ns.db.probe.late = {
    point = tostring(p) .. " " .. tostring(rel and rel.GetName and rel:GetName()) .. " " .. tostring(rp) .. " " .. tostring(x) .. " " .. tostring(y),
    size = tostring(b:GetWidth()) .. "x" .. tostring(b:GetHeight()),
    right = tostring(b:GetRight()) .. " of " .. tostring(UIParent:GetRight()),
    normal = n and (tostring(n:GetTexture()) .. " a=" .. tostring(n:GetAlpha()) .. " shown=" .. tostring(n:IsShown())
      .. " tc=" .. table.concat({ tostring((n:GetTexCoord())) }, ",")) or "none",
    enabled = tostring(b:IsEnabled()),
    bar = bar and (tostring(bar:GetAlpha()) .. " " .. tostring(bar:IsShown())) or "none",
  }
end

local waited, waiter = 0, CreateFrame("Frame")
ns:RegisterEvent("PLAYER_LOGIN", function()
  waiter:SetScript("OnUpdate", function(self, elapsed)
    waited = waited + elapsed
    if waited < 5 then return end
    self:SetScript("OnUpdate", nil)
    lateProbe()
  end)
end)

-- Owner 2026-12-23: Whitemane adds its own tabs (appearances, toys...) to the journal. Records every button
-- hung on PetJournalParent or its tabs, the first time the window opens.
local function describe(f)
  local p, rel, rp, x, y = f:GetPoint(1)
  local text = f.GetText and f:GetText()
  return string.format("%s [%s] text=%s shown=%s parent=%s at %s %s %s %s %s", tostring(f:GetName()),
    f:GetObjectType(), tostring(text), tostring(f:IsShown()), tostring(f:GetParent() and f:GetParent():GetName()),
    tostring(p), tostring(rel and rel.GetName and rel:GetName()), tostring(rp), tostring(x), tostring(y))
end

local function probeJournal()
  local journal = _G["PetJournalParent"]
  if not (journal and ns.db and ns.db.probe) then return end
  local out = { numTabs = journal.numTabs, children = {}, tabs = {} }
  for _, c in ipairs({ journal:GetChildren() }) do out.children[#out.children + 1] = describe(c) end
  for name, f in pairs(_G) do
    if type(name) == "string" and name:find("Tab%d*$") and type(f) == "table" and f.GetPoint and f.GetObjectType then
      local _, rel = f:GetPoint(1)
      local relName = rel and rel.GetName and rel:GetName() or ""
      local parent = f:GetParent()
      if relName:find("PetJournal") or (parent and parent == journal) or name:find("Collection") then
        out.tabs[#out.tabs + 1] = describe(f)
      end
    end
  end
  ns.db.probe.journal = out
end

ns:RegisterEvent("ADDON_LOADED", function(_, addon)
  if addon ~= "Blizzard_PetJournal" or not _G["PetJournalParent"] then return end
  _G["PetJournalParent"]:HookScript("OnShow", probeJournal)
end)
