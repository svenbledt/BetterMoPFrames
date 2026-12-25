local _, ns = ...

-- Retail nameplate atlas and nine-slice layout, ported from DragonUI's nameplates/core/atlas.lua
-- (MIT, (c) 2026 NeticSoul). The sheets are cut from Blizzard's retail nameplate art (Media/NOTICE.md).
local A = {}
ns.PlateAtlas = A

local SHEET = { plate = "Nameplates\\nameplate-atlas", bar = "Nameplates\\nameplate-bar",
  cast = "Nameplates\\castbar-atlas" }
A.CAST_FILL = { standard = "Nameplates\\cast-fill-standard", uninterruptible = "Nameplates\\cast-fill-uninterruptible",
  channel = "Nameplates\\cast-fill-channel", interrupted = "Nameplates\\cast-fill-interrupted" }

-- file, left, right, top, bottom, native w, native h, then nine-slice margins l/t/r/b.
A.KEYS = {
  selected = { SHEET.plate, 0.001953, 0.423828, 0.796875, 0.937500, 216, 18, 8, 8, 8, 8 },
  deselected = { SHEET.plate, 0.431641, 0.841797, 0.632812, 0.726562, 210, 12, 5, 5, 5, 5 },
  barBg = { SHEET.bar, 0.347656, 0.863281, 0.000000, 0.148438, 132, 19, 12, 7, 12, 10 },
  barFill = { SHEET.bar, 0.347656, 0.832031, 0.171875, 0.250000, 124, 10, 4, 5, 4, 4 },
  castFrame = { SHEET.cast, 0.001953, 0.419922, 0.121094, 0.183594, 214, 16, 12, 6, 12, 6 },
  castShield = { SHEET.cast, 0.001953, 0.107422, 0.332031, 0.582031, 54, 64 },
}

function A.Media(path) return ns.UF.Media(path) end

function A.Apply(tex, key)
  local k = A.KEYS[key]
  tex:SetTexture(A.Media(k[1]))
  tex:SetTexCoord(k[2], k[3], k[4], k[5])
end

-- Nine pieces: 1..3 top row, 4..6 middle, 7..9 bottom, left to right.
function A.CreateSlice(parent, layer)
  local slice = { empty = {} }
  for i = 1, 9 do slice[i] = parent:CreateTexture(nil, layer) end
  return slice
end

function A.ShowSlice(slice, on)
  for i = 1, 9 do
    if on and not slice.empty[i] then slice[i]:Show() else slice[i]:Hide() end
  end
  slice.on = on
end

function A.ColorSlice(slice, r, g, b, a)
  for i = 1, 9 do slice[i]:SetVertexColor(r, g, b, a or 1) end
end

-- Lays the pieces over anchor's w x h rect grown by the pads. Margins shrink with a short rect
-- (never grow), so the rim keeps its proportion on thin bars.
function A.LayoutSlice(slice, key, anchor, w, h, padL, padT, padR, padB)
  local k = A.KEYS[key]
  local rectW, rectH = w + padL + padR, h + padT + padB
  if rectW <= 0 or rectH <= 0 then
    -- Emptied: the width-only fast path would resize hidden pieces and never show them again.
    slice.fastAnchor = nil
    for i = 1, 9 do slice.empty[i] = true end
    A.ShowSlice(slice, slice.on)
    return
  end
  local scale = math.min(1, rectH / k[7])
  local capL, capT, capR, capB = k[8] * scale, k[9] * scale, k[10] * scale, k[11] * scale
  slice.fastAnchor = nil
  if capL + capR > rectW then
    local f = rectW / (capL + capR)
    capL, capR = capL * f, capR * f
  end
  local l, r, t, b = k[2], k[3], k[4], k[5]
  local uL, uR = (r - l) * k[8] / k[6], (r - l) * k[10] / k[6]
  local uT, uB = (b - t) * k[9] / k[7], (b - t) * k[11] / k[7]
  local midW, midH = rectW - capL - capR, rectH - capT - capB
  -- All nine, empty ones too: a piece skipped here would stay blank once the rect grows.
  if slice.key ~= key then
    for i = 1, 9 do slice[i]:SetTexture(A.Media(k[1])) end
  end
  local cols = { { -padL, capL, l, l + uL }, { -padL + capL, midW, l + uL, r - uR }, { -padL + capL + midW, capR, r - uR, r } }
  local rows = { { padT, capT, t, t + uT }, { padT - capT, midH, t + uT, b - uB }, { padT - capT - midH, capB, b - uB, b } }
  for row = 1, 3 do
    for col = 1, 3 do
      local i, c, rw = (row - 1) * 3 + col, cols[col], rows[row]
      local tex = slice[i]
      slice.empty[i] = c[2] <= 0 or rw[2] <= 0
      if not slice.empty[i] then
        tex:SetTexCoord(c[3], c[4], rw[3], rw[4])
        tex:SetSize(c[2], rw[2])
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", anchor, "TOPLEFT", c[1], rw[1])
      end
    end
  end
  slice.key = key
  if midW > 0 and capL + capR <= rectW then
    slice.fastAnchor, slice.fastH, slice.padL, slice.capL, slice.capR = anchor, rectH, padL, capL, capR
    slice.rowY = slice.rowY or {}
    for row = 1, 3 do slice.rowY[row] = rows[row][1] end
  end
  A.ShowSlice(slice, slice.on)
end

-- Width-only change (a health tick): stretch the middle column, move the right one; caps keep their size.
function A.ResizeSlice(slice, key, anchor, w, h, padL, padT, padR, padB)
  local rectW, rectH = w + padL + padR, h + padT + padB
  if slice.key ~= key or slice.fastAnchor ~= anchor or slice.fastH ~= rectH or slice.padL ~= padL then return false end
  local midW = rectW - slice.capL - slice.capR
  if midW <= 0 then return false end
  for row = 1, 3 do
    if not slice.empty[row * 3 - 1] then
      slice[row * 3 - 1]:SetWidth(midW)
      slice[row * 3]:SetPoint("TOPLEFT", anchor, "TOPLEFT", -padL + slice.capL + midW, slice.rowY[row])
    end
  end
  return true
end
