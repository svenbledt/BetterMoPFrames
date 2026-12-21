-- The settings each skin offers, declared once. The options window and the editor's
-- per-frame panel both build their rows from this list; values live in UF:Get/UF:Set.
local _, ns = ...

local Settings = { entries = {}, order = {} }
ns.Settings = Settings

function Settings:Register(skinKey, entries)
  assert(ns.UF.byKey[skinKey], "settings for unknown skin " .. tostring(skinKey))
  local list = self.entries[skinKey]
  if not list then
    list = {}
    self.entries[skinKey] = list
    self.order[#self.order + 1] = skinKey
  end
  for _, entry in ipairs(entries) do
    assert(ns.UF:Default(skinKey, entry.key) ~= nil, "setting " .. skinKey .. "." .. tostring(entry.key) .. " has no default")
    list[#list + 1] = entry
  end
end

function Settings:For(skinKey)
  return self.entries[skinKey] or {}
end

function Settings:Keys()
  return self.order
end

-- Marks a skin as an editor box ("screen", "attached" or "group"), gives it a
-- scale default and registers the position settings once it is registered.
function Settings.Movable(skin, kind, label)
  skin.movable, skin.label = kind, label
  skin.defaults = skin.defaults or {}
  if skin.defaults.scale == nil then skin.defaults.scale = 1 end
  if kind == "group" and skin.defaults.groupPoint == nil then skin.defaults.groupPoint = false end
  return skin
end

function Settings:RegisterMovable(skin, kind, label)
  ns.UF:RegisterSkin(self.Movable(skin, kind, label))
  self:Register(skin.key, self.PositionEntries())
end

function Settings.PositionEntries()
  return {
    { key = "scale", kind = "slider", label = "Scale", min = 0.5, max = 2, step = 0.05,
      group = "position", scope = "place" },
  }
end
