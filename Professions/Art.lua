-- Professions art: the cells of DragonUI's modules/professions/prof_atlas.lua and the drawing helpers of its
-- prof_art.lua (MIT, (c) NeticSoul) that the recipe list, details card and rank bar use. The sheets are DragonUI's
-- repack of Blizzard's WoW Forever profession art (Media/NOTICE.md); 5.4.8 has no SetAtlas, so cells are texcoords.
local _, ns = ...

local Art = {}
ns.ProfessionsArt = Art

local function dir(file) return ns.UF.Media("Professions\\" .. file) end
local UI, UI2, FILLS = dir("ProfessionsUI"), dir("ProfessionsUI2"), dir("Fills")

-- name = { file, width, height, left, right, top, bottom }, as in prof_atlas.lua.
local ATLAS = {
  ["bg-crafting"] = { dir("Backdrop1"), 665, 570, 2 / 1024, 667 / 1024, 2 / 1024, 572 / 1024 },
  ["card-base"] = { dir("CardBase"), 360, 484, 2 / 1024, 722 / 1024, 2 / 1024, 970 / 1024 },
  ["count-shadow"] = { UI, 64, 64, 4 / 1024, 68 / 1024, 226 / 512, 290 / 512 },
  ["favorite"] = { UI2, 20, 18, 52 / 512, 92 / 512, 292 / 512, 328 / 512 },
  ["favorite-off"] = { UI2, 20, 18, 100 / 512, 140 / 512, 292 / 512, 328 / 512 },
  ["header"] = { UI, 64, 28, 332 / 1024, 460 / 1024, 226 / 512, 282 / 512 },
  ["header-minus"] = { UI, 13, 4, 598 / 1024, 624 / 1024, 486 / 512, 494 / 512 },
  ["header-plus"] = { UI, 13, 13, 924 / 1024, 950 / 1024, 448 / 512, 474 / 512 },
  ["insideframe"] = { UI, 107, 107, 4 / 1024, 218 / 1024, 4 / 512, 218 / 512 },
  ["rankbar-bg"] = { UI, 451, 29, 4 / 1024, 455 / 1024, 448 / 512, 477 / 512 },
  ["rankbar-border"] = { UI, 451, 29, 464 / 1024, 915 / 1024, 448 / 512, 477 / 512 },
  ["rankbar-fill"] = { UI, 441, 18, 4 / 1024, 884 / 1024, 406 / 512, 439 / 512 },
  ["recipe-active"] = { UI, 267, 19, 322 / 1024, 589 / 1024, 486 / 512, 505 / 512 },
  ["recipe-hover"] = { UI, 309, 21, 4 / 1024, 313 / 1024, 486 / 512, 507 / 512 },
  ["ring-blue"] = { UI2, 68, 68, 4 / 512, 140 / 512, 4 / 512, 140 / 512 },
  ["ring-frame"] = { UI, 64, 64, 424 / 1024, 552 / 1024, 4 / 512, 132 / 512 },
  ["ring-gray"] = { UI2, 68, 68, 148 / 512, 284 / 512, 4 / 512, 140 / 512 },
  ["ring-green"] = { UI2, 68, 68, 292 / 512, 428 / 512, 4 / 512, 140 / 512 },
  ["ring-orange"] = { UI2, 68, 68, 4 / 512, 140 / 512, 148 / 512, 284 / 512 },
  ["ring-purple"] = { UI2, 68, 68, 148 / 512, 284 / 512, 148 / 512, 284 / 512 },
  ["skill-high"] = { UI2, 13, 15, 148 / 512, 161 / 512, 292 / 512, 307 / 512 },
  ["skill-low"] = { UI2, 13, 15, 170 / 512, 183 / 512, 292 / 512, 307 / 512 },
  ["skill-medium"] = { UI2, 13, 15, 192 / 512, 205 / 512, 292 / 512, 307 / 512 },
  ["slot-frame-blue"] = { UI2, 40, 40, 346 / 512, 386 / 512, 148 / 512, 188 / 512 },
  ["slot-frame-epic"] = { UI2, 40, 40, 394 / 512, 434 / 512, 148 / 512, 188 / 512 },
  ["slot-frame-green"] = { UI2, 40, 40, 442 / 512, 482 / 512, 148 / 512, 188 / 512 },
  ["slot-frame-legendary"] = { UI2, 40, 40, 4 / 512, 44 / 512, 292 / 512, 332 / 512 },
  ["square-frame"] = { UI, 48, 48, 668 / 1024, 764 / 1024, 4 / 512, 100 / 512 },
}
local function fill(y) return { FILLS, 441, 18, 1 / 1024, 857 / 1024, y / 512, (y + 34) / 512 } end
local function flare(x, y) return { FILLS, 53, 16, x / 1024, (x + 53) / 1024, y / 512, (y + 33) / 512 } end
-- The per-profession skill bar fills and flares of the Fills sheet, keyed like prof_atlas.lua.
local FILL_ROWS = { "Alchemy", "Blacksmithing", "Cooking", "Enchanting", "Engineering", "FirstAid", "Fishing",
  "Herbalism", "Inscription", "Jewelcrafting", "Leatherworking", "Mining", "Skinning", "Tailoring" }
for i, key in ipairs(FILL_ROWS) do
  ATLAS["rankbar-fill-" .. key] = fill(1 + (i - 1) * 36)
  local pair = math.floor((i - 1) / 2)
  ATLAS["rankbar-flare-" .. key] = flare(i % 2 == 1 and 861 or 917, 1 + pair * 36)
end
Art.ATLAS = ATLAS

-- DXT sheets stored brightened by 255/m so block error shrinks; vertex colour m/255 restores them.
local SHADE = { [dir("Backdrop1")] = 49 / 255, [dir("CardBase")] = 40 / 255 }

local function paint(tex, file)
  tex:SetTexture(file)
  local shade = SHADE[file] or 1
  tex:SetVertexColor(shade, shade, shade)
end

function Art.Set(tex, name, useSize)
  local e = assert(ATLAS[name], "no professions atlas " .. tostring(name))
  paint(tex, e[1])
  tex:SetTexCoord(e[4], e[5], e[6], e[7])
  if useSize then tex:SetSize(e[2], e[3]) end
  return e
end

-- Only the top-left w x h (in the cell's own units) of a cell.
function Art.SetClipped(tex, name, w, h)
  local e = Art.Set(tex, name)
  w, h = math.min(w, e[2]), math.min(h, e[3])
  tex:SetTexCoord(e[4], e[4] + (e[5] - e[4]) * w / e[2], e[6], e[6] + (e[7] - e[6]) * h / e[3])
  return e
end

-- Left cap, stretched middle and right cap of one cell, laid over `parent`; returns the three textures.
function Art.ThreeSlice(parent, layer, name, cap, drawnCap)
  local e = ATLAS[name]
  local capTex = cap / e[2] * (e[5] - e[4])
  local left, middle, right = parent:CreateTexture(nil, layer), parent:CreateTexture(nil, layer),
    parent:CreateTexture(nil, layer)
  for _, t in ipairs({ left, middle, right }) do paint(t, e[1]) end
  left:SetTexCoord(e[4], e[4] + capTex, e[6], e[7])
  middle:SetTexCoord(e[4] + capTex, e[5] - capTex, e[6], e[7])
  right:SetTexCoord(e[5] - capTex, e[5], e[6], e[7])
  left:SetWidth(drawnCap or cap)
  right:SetWidth(drawnCap or cap)
  left:SetPoint("TOPLEFT", parent, "TOPLEFT")
  left:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT")
  right:SetPoint("TOPRIGHT", parent, "TOPRIGHT")
  right:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT")
  middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
  middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
  return { left, middle, right }
end

-- Eight border pieces of one cell (its centre left out), `margin` texels cut and drawn `drawn` units over `region`.
function Art.NineSlice(owner, region, layer, name, margin, drawn)
  local e = ATLAS[name]
  local l, r, t, b = e[4], e[5], e[6], e[7]
  local mx, my = margin / e[2] * (r - l), margin / e[3] * (b - t)
  local xs, ys = { l, l + mx, r - mx, r }, { t, t + my, b - my, b }
  local p = {}
  for row = 1, 3 do
    for col = 1, 3 do
      if row ~= 2 or col ~= 2 then
        local tex = owner:CreateTexture(nil, layer)
        paint(tex, e[1])
        tex:SetTexCoord(xs[col], xs[col + 1], ys[row], ys[row + 1])
        p[row * 3 + col - 3] = tex
      end
    end
  end
  for i, point in pairs({ [1] = "TOPLEFT", [3] = "TOPRIGHT", [7] = "BOTTOMLEFT", [9] = "BOTTOMRIGHT" }) do
    p[i]:SetSize(drawn, drawn)
    p[i]:SetPoint(point, region, point, 0, 0)
  end
  local function span(i, from, fromPoint, to, toPoint)
    p[i]:SetPoint("TOPLEFT", p[from], fromPoint, 0, 0)
    p[i]:SetPoint("BOTTOMRIGHT", p[to], toPoint, 0, 0)
  end
  span(2, 1, "TOPRIGHT", 3, "BOTTOMLEFT")
  span(8, 7, "TOPRIGHT", 9, "BOTTOMLEFT")
  span(4, 1, "BOTTOMLEFT", 7, "TOPRIGHT")
  span(6, 3, "BOTTOMLEFT", 9, "TOPRIGHT")
  local list = {}
  for _, tex in pairs(p) do list[#list + 1] = tex end
  return list
end

function Art.Show(region, on)
  if on then region:Show() else region:Hide() end
end

-- Stock regions are hidden by alpha: Blizzard Show()s them on every update but never sets their alpha.
function Art.Stash()
  local saved = {}
  local stash = {}
  function stash.Conceal(region)
    if region and saved[region] == nil then
      saved[region] = region:GetAlpha()
      region:SetAlpha(0)
    end
  end
  function stash.RevealAll()
    for region, alpha in pairs(saved) do region:SetAlpha(alpha) end
    wipe(saved)
  end
  return stash
end

-- Profession keys of the fills, by skill line (GetProfessionInfo's 7th return).
Art.KEYS = { [171] = "Alchemy", [164] = "Blacksmithing", [185] = "Cooking", [333] = "Enchanting",
  [202] = "Engineering", [129] = "FirstAid", [356] = "Fishing", [182] = "Herbalism", [773] = "Inscription",
  [755] = "Jewelcrafting", [165] = "Leatherworking", [186] = "Mining", [393] = "Skinning", [197] = "Tailoring" }

-- Skillbar fill of a profession key, Forever's default blue when it has none.
function Art.Fill(key)
  local name = key and ("rankbar-fill-" .. key)
  return name and ATLAS[name] and name or "rankbar-fill"
end

function Art.Flare(key)
  local name = key and ("rankbar-flare-" .. key)
  return name and ATLAS[name] and name or nil
end
