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
  elseif entry.kind == "color" then
    row = ns.W.Color(parent, entry.label, changed)
  elseif entry.kind == "list" then
    row = ns.W.List(parent, entry.label, entry.flags or {}, changed, entry.parse)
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

local GROUP_TITLES = {
  position = "Position", text = "Text", color = "Colours", colors = "Bar colours", bigdebuffs = "Big debuffs", tweaks = "Icon and level tweaks", visibility = "Visibility", castbar = "Castbar",
  keys = "Key presses", features = "Features", style = "Frame style", size = "Size", filter = "Filters", sort = "Order", glow = "Glows",
  lists = "Aura lists",
}

-- groups: optional set ({ text = true, ... }); nil means every entry. With `headers`, each
-- group starts with a section title. Returns the rows and the height they take.
function Rows.Build(parent, skinKey, groups, headers, keep)
  local rows, y, current = {}, 0, nil
  local function put(f)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
    f:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
    y = y + f:GetHeight()
  end
  local order, byGroup = {}, {}
  for _, entry in ipairs(ns.Settings:For(skinKey)) do
    if not keep or keep(entry) then
      if not byGroup[entry.group] then
        byGroup[entry.group] = {}
        order[#order + 1] = entry.group
      end
      table.insert(byGroup[entry.group], entry)
    end
  end
  local sorted = {}
  for _, g in ipairs(order) do
    for _, entry in ipairs(byGroup[g]) do sorted[#sorted + 1] = entry end
  end
  for _, entry in ipairs(sorted) do
    if not groups or groups[entry.group] then
      if headers and entry.group ~= current then
        current = entry.group
        if #rows > 0 then y = y + 8 end
        put(ns.W.Header(parent, GROUP_TITLES[current] or current))
      end
      local row = makeRow(parent, skinKey, entry)
      put(row)
      rows[#rows + 1] = row
    end
  end
  return rows, y
end

Rows.GROUP_TITLES = GROUP_TITLES

function Rows.RefreshAll()
  for row in pairs(live) do row:Refresh() end
end

hooksecurefunc(ns.UF, "OnProfileChanged", Rows.RefreshAll)
