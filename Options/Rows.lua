-- One widget row per registered setting. The options window and the editor panel both
-- build from here, and every live row refreshes after any change, so the two never disagree.
local _, ns = ...

local Rows = {}
ns.Rows = Rows

local live = setmetatable({}, { __mode = "k" })

local function makeRow(parent, skinKey, entry)
  local function changed(value)
    ns.Settings:Write(skinKey, entry, value)
    Rows.RefreshAll()
  end
  local row
  if entry.kind == "slider" then
    row = ns.W.Slider(parent, entry.label, entry.min, entry.max, entry.step, changed, { zeroLabel = entry.zeroLabel })
  elseif entry.kind == "check" then
    row = ns.W.Check(parent, entry.label, changed)
  else
    row = ns.W.Select(parent, entry.label, entry.choices or {}, changed)
  end
  row.entry, row.skinKey = entry, skinKey
  function row:Refresh()
    local value = ns.Settings:Read(skinKey, entry)
    if entry.kind == "check" then self:SetChecked(value) else self:SetValue(value) end
  end
  row:Refresh()
  live[row] = true
  return row
end

-- groups: optional set ({ text = true, ... }); nil means every entry.
function Rows.Build(parent, skinKey, groups)
  local rows, y = {}, 0
  for _, entry in ipairs(ns.Settings:For(skinKey)) do
    if not groups or groups[entry.group] then
      local row = makeRow(parent, skinKey, entry)
      row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
      row:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
      y = y + row:GetHeight()
      rows[#rows + 1] = row
    end
  end
  return rows, y
end

function Rows.RefreshAll()
  for row in pairs(live) do row:Refresh() end
end

hooksecurefunc(ns.UF, "OnProfileChanged", Rows.RefreshAll)
