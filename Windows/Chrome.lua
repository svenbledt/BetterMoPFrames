-- ns.Chrome: retail window chrome, shared by every window port (API: docs/2026-12-22-window-chrome.md).
-- Apply(frame, layout, opts) lays a nine-slice over a Blizzard window, hides its stock border, fits the
-- portrait into the ring and skins the close button red; Restore(frame) puts the stock look back.
-- Layouts and atlas cells are DragonUI's utils/nineslice.lua and utils/atlas.lua (MIT, (c) NeticSoul);
-- the close button is DragonUI's ModernizeCloseButton (modules/characterpanel/chrome.lua).
local _, ns = ...

local Chrome = {}
ns.Chrome = Chrome

local function media(file) return ns.UF.Media("Windows\\" .. file) end
local METAL, METAL_H, METAL_V = media("uiframemetal2x"), media("uiframemetalhorizontal2x"), media("uiframemetalvertical2x")
local DIAMOND, DIAMOND_EDGES = media("uiframe-diamondmetal"), media("uiframe-diamondmetal-edges")
local INNER, INNER_V, FRAME_INNER = media("uiframe-inner"), media("uiframe-inner-vertical"), media("uiframeinner")
local RED = media("redbutton2x")

-- { file, width, height, left, right, top, bottom, tilesH, tilesV }, as DragonUI's atlasinfo.
local ATLAS = {
  ["UI-Frame-PortraitMetal-CornerTopLeft"] = { METAL, 75, 75, 0.00195312, 0.294922, 0.298828, 0.591797 },
  ["UI-Frame-Metal-CornerTopRight"] = { METAL, 75, 75, 0.298828, 0.591797, 0.00195312, 0.294922 },
  ["UI-Frame-Metal-CornerTopLeft"] = { METAL, 75, 75, 0.00195312, 0.294922, 0.00195312, 0.294922 },
  ["UI-Frame-Metal-CornerTopRightDouble"] = { METAL, 75, 75, 0.595703, 0.888672, 0.001953, 0.294922 },
  ["UI-Frame-Metal-CornerTopLeft-Thin"] = { METAL, 32, 32, 0.298828, 0.423828, 0.423828, 0.298828 },
  ["UI-Frame-Metal-CornerTopRight-Thin"] = { METAL, 32, 32, 0.427734, 0.552734, 0.423828, 0.298828 },
  ["UI-Frame-Metal-CornerBottomLeft"] = { METAL, 32, 32, 0.298828, 0.423828, 0.298828, 0.423828 },
  ["UI-Frame-Metal-CornerBottomRight"] = { METAL, 32, 32, 0.427734, 0.552734, 0.298828, 0.423828 },
  ["_UI-Frame-Metal-EdgeTop"] = { METAL_H, 32, 75, 0, 1, 0.00390625, 0.589844 },
  ["_UI-Frame-Metal-EdgeBottom"] = { METAL_H, 16, 32, 0, 0.5, 0.597656, 0.847656 },
  ["!UI-Frame-Metal-EdgeLeft"] = { METAL_V, 75, 16, 0.00195312, 0.294922, 0, 1 },
  ["!UI-Frame-Metal-EdgeRight"] = { METAL_V, 75, 16, 0.298828, 0.591797, 0, 1 },
  ["_UI-Frame-TopTileStreaks"] = { FRAME_INNER, 256, 43, 0, 1, 0.007812, 0.343750 },
  ["UI-Frame-InnerTopLeft"] = { INNER, 6, 6, 97 / 128, 103 / 128, 71 / 128, 77 / 128 },
  ["UI-Frame-InnerTopRight"] = { INNER, 6, 6, 105 / 128, 111 / 128, 71 / 128, 77 / 128 },
  ["UI-Frame-InnerBotLeftCorner"] = { INNER, 6, 6, 81 / 128, 87 / 128, 71 / 128, 77 / 128 },
  ["UI-Frame-InnerBotRight"] = { INNER, 6, 6, 89 / 128, 95 / 128, 71 / 128, 77 / 128 },
  ["!UI-Frame-InnerLeftTile"] = { INNER_V, 3, 256, 31 / 64, 34 / 64, 0, 1, false, true },
  ["!UI-Frame-InnerRightTile"] = { INNER_V, 3, 256, 36 / 64, 39 / 64, 0, 1, false, true },
  ["_UI-Frame-InnerTopTile"] = { FRAME_INNER, 256, 3, 0, 1, 116 / 128, 119 / 128, true, false },
  ["_UI-Frame-InnerBotTile"] = { FRAME_INNER, 256, 3, 0, 1, 111 / 128, 114 / 128, true, false },
  ["UI-Frame-DiamondMetal-CornerTopLeft"] = { DIAMOND, 64, 64, 1 / 256, 129 / 256, 521 / 1024, 649 / 1024 },
  ["UI-Frame-DiamondMetal-CornerTopRight"] = { DIAMOND, 64, 64, 1 / 256, 129 / 256, 651 / 1024, 779 / 1024 },
  ["UI-Frame-DiamondMetal-CornerBottomLeft"] = { DIAMOND, 64, 64, 1 / 256, 129 / 256, 261 / 1024, 389 / 1024 },
  ["UI-Frame-DiamondMetal-CornerBottomRight"] = { DIAMOND, 64, 64, 1 / 256, 129 / 256, 391 / 1024, 519 / 1024 },
  ["_UI-Frame-DiamondMetal-EdgeTop"] = { DIAMOND, 64, 64, 0, 128 / 256, 131 / 1024, 259 / 1024, true, false },
  ["_UI-Frame-DiamondMetal-EdgeBottom"] = { DIAMOND, 64, 64, 0, 128 / 256, 1 / 1024, 129 / 1024, true, false },
  ["!UI-Frame-DiamondMetal-EdgeLeft"] = { DIAMOND_EDGES, 64, 64, 1 / 512, 129 / 512, 0, 1, false, true },
  ["!UI-Frame-DiamondMetal-EdgeRight"] = { DIAMOND_EDGES, 64, 64, 131 / 512, 259 / 512, 0, 1, false, true },
}
Chrome.ATLAS = ATLAS

-- Draws an atlas cell on a texture (5.4.8 has no SetAtlas); useSize stamps the cell's own size.
function Chrome.SetAtlas(tex, name, useSize)
  local e = assert(ATLAS[name], "no chrome atlas " .. tostring(name))
  tex:SetTexture(e[1])
  tex:SetTexCoord(e[4], e[5], e[6], e[7])
  tex:SetHorizTile(e[8] or false)
  tex:SetVertTile(e[9] or false)
  if useSize then tex:SetSize(e[2], e[3]) end
end

local function metal(topLeft, topRight)
  return {
    TopLeftCorner = { layer = "OVERLAY", atlas = topLeft, x = -13, y = 16 },
    TopRightCorner = { layer = "OVERLAY", atlas = topRight, x = 4, y = 16 },
    BottomLeftCorner = { layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -13, y = -3 },
    BottomRightCorner = { layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3 },
    TopEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", x = -4, y = 0, x1 = 4, y1 = 0 },
    BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", x = 0, y = 0, x1 = 0, y1 = 0 },
    LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", x = 0, y = 0, x1 = 0, y1 = 0 },
    RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", x = 0, y = 0, x1 = 0, y1 = 0 },
  }
end

local function inset(spec)
  spec.layer, spec.subLevel = "BORDER", -5
  return spec
end

local LAYOUTS = {
  -- The portrait corner overhangs 13 px left / 16 px up; the bottom-left matches it so LeftEdge runs straight.
  PortraitFrameTemplate = metal("UI-Frame-PortraitMetal-CornerTopLeft", "UI-Frame-Metal-CornerTopRight"),
  PortraitFrameTemplateMinimizable = metal("UI-Frame-PortraitMetal-CornerTopLeft", "UI-Frame-Metal-CornerTopRightDouble"),
  NoPortraitFrameTemplate = metal("UI-Frame-Metal-CornerTopLeft", "UI-Frame-Metal-CornerTopRight"),
  InsetFrameTemplate = {
    TopLeftCorner = inset({ atlas = "UI-Frame-InnerTopLeft" }),
    TopRightCorner = inset({ atlas = "UI-Frame-InnerTopRight" }),
    BottomLeftCorner = inset({ atlas = "UI-Frame-InnerBotLeftCorner", y = -1 }),
    BottomRightCorner = inset({ atlas = "UI-Frame-InnerBotRight", y = -1 }),
    TopEdge = inset({ atlas = "_UI-Frame-InnerTopTile" }),
    BottomEdge = inset({ atlas = "_UI-Frame-InnerBotTile" }),
    LeftEdge = inset({ atlas = "!UI-Frame-InnerLeftTile" }),
    RightEdge = inset({ atlas = "!UI-Frame-InnerRightTile" }),
  },
  -- Retail's popup border; every corner is pushed out 8 px because the rail sits 8.5 px into its 64 px piece.
  Dialog = {
    TopLeftCorner = { atlas = "UI-Frame-DiamondMetal-CornerTopLeft", x = -8, y = 8 },
    TopRightCorner = { atlas = "UI-Frame-DiamondMetal-CornerTopRight", x = 8, y = 8 },
    BottomLeftCorner = { atlas = "UI-Frame-DiamondMetal-CornerBottomLeft", x = -8, y = -8 },
    BottomRightCorner = { atlas = "UI-Frame-DiamondMetal-CornerBottomRight", x = 8, y = -8 },
    TopEdge = { atlas = "_UI-Frame-DiamondMetal-EdgeTop" },
    BottomEdge = { atlas = "_UI-Frame-DiamondMetal-EdgeBottom" },
    LeftEdge = { atlas = "!UI-Frame-DiamondMetal-EdgeLeft" },
    RightEdge = { atlas = "!UI-Frame-DiamondMetal-EdgeRight" },
  },
  -- No portrait cutout: four 32 px corners (the top pair flipped) and edges flush against them.
  MetalFrameTemplate = {
    TopLeftCorner = { layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopLeft-Thin", x = -4, y = 3 },
    TopRightCorner = { layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerTopRight-Thin", x = 4, y = 3 },
    BottomLeftCorner = { layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomLeft", x = -4, y = -3 },
    BottomRightCorner = { layer = "OVERLAY", atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3 },
    TopEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeTop", x = 0, y = 0, x1 = 0, y1 = 0 },
    BottomEdge = { layer = "OVERLAY", atlas = "_UI-Frame-Metal-EdgeBottom", x = 0, y = 0, x1 = 0, y1 = 0 },
    LeftEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeLeft", x = 0, y = 0, x1 = 0, y1 = 0 },
    RightEdge = { layer = "OVERLAY", atlas = "!UI-Frame-Metal-EdgeRight", x = 0, y = 0, x1 = 0, y1 = 0 },
  },
}
Chrome.LAYOUTS = LAYOUTS

-- Apply order: corners first, since edges anchor to them. { piece, near anchor, far anchor }.
local CORNERS = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner" }
local EDGES = {
  { "TopEdge", { "TOPLEFT", "TopLeftCorner", "TOPRIGHT" }, { "TOPRIGHT", "TopRightCorner", "TOPLEFT" } },
  { "BottomEdge", { "BOTTOMLEFT", "BottomLeftCorner", "BOTTOMRIGHT" }, { "BOTTOMRIGHT", "BottomRightCorner", "BOTTOMLEFT" } },
  { "LeftEdge", { "TOPLEFT", "TopLeftCorner", "BOTTOMLEFT" }, { "BOTTOMLEFT", "BottomLeftCorner", "TOPLEFT" } },
  { "RightEdge", { "TOPRIGHT", "TopRightCorner", "BOTTOMRIGHT" }, { "BOTTOMRIGHT", "BottomRightCorner", "TOPRIGHT" } },
}
local CORNER_POINT = { TopLeftCorner = "TOPLEFT", TopRightCorner = "TOPRIGHT", BottomLeftCorner = "BOTTOMLEFT",
  BottomRightCorner = "BOTTOMRIGHT" }

local function piece(owner, pieces, key, spec)
  local tex = pieces[key]
  if not tex then
    tex = owner:CreateTexture(nil, spec.layer or "BORDER")
    tex:SetDrawLayer(spec.layer or "BORDER", spec.subLevel or 0)
    pieces[key] = tex
  end
  Chrome.SetAtlas(tex, spec.atlas, true)
  tex:ClearAllPoints()
  tex:Show()
  return tex
end

-- Lays a layout's eight pieces on `owner` (textures of owner itself, so they sit under its child frames).
function Chrome.ApplyLayout(owner, layoutName, pieces)
  local layout = assert(LAYOUTS[layoutName], "no chrome layout " .. tostring(layoutName))
  pieces = pieces or {}
  for _, key in ipairs(CORNERS) do
    local spec = layout[key]
    local point = CORNER_POINT[key]
    piece(owner, pieces, key, spec):SetPoint(point, owner, point, spec.x or 0, spec.y or 0)
  end
  for _, edge in ipairs(EDGES) do
    local key, near, far = edge[1], edge[2], edge[3]
    local spec = layout[key]
    local tex = piece(owner, pieces, key, spec)
    tex:SetPoint(near[1], pieces[near[2]], near[3], spec.x or 0, spec.y or 0)
    tex:SetPoint(far[1], pieces[far[2]], far[3], spec.x1 or 0, spec.y1 or 0)
  end
  return pieces
end

-- The 5.4.8 PortraitFrameTemplate / ButtonFrameTemplate border (SharedUIPanelTemplates.xml, build 18414).
-- Bg, TitleBg and TopTileStreaks stay: they are already the rock and streak art the retail frame uses.
Chrome.STOCK = { "PortraitFrame", "TopLeftCorner", "TopRightCorner", "TopBorder", "BotLeftCorner", "BotRightCorner",
  "BottomBorder", "LeftBorder", "RightBorder", "BtnCornerLeft", "BtnCornerRight", "ButtonBottomBorder" }

local states = setmetatable({}, { __mode = "k" })

local function savePoints(region)
  local out = {}
  for i = 1, region:GetNumPoints() do out[i] = { region:GetPoint(i) } end
  return out
end

local function loadPoints(region, points)
  region:ClearAllPoints()
  for _, p in ipairs(points) do region:SetPoint(unpack(p)) end
end

local function resolve(frame, ref)
  if type(ref) ~= "string" then return ref end
  local name = frame:GetName() or ""
  return _G[(ref:gsub("^%$parent", name))]
end

-- Hidden by alpha: Blizzard Show()s these (ButtonFrameTemplate_ShowButtonBar) but never sets their alpha.
local function hide(state, region)
  if not region or state.hidden[region] then return end
  state.hidden[region] = region:GetAlpha()
  region:SetAlpha(0)
end

local CLOSE_STATES = {
  { "Normal", 39 / 256, 75 / 256, 1 / 128, 39 / 128 },
  { "Pushed", 39 / 256, 75 / 256, 81 / 128, 119 / 128 },
  { "Disabled", 39 / 256, 75 / 256, 41 / 128, 79 / 128 },
  { "Highlight", 115 / 256, 151 / 256, 1 / 128, 39 / 128 },
}
local closeSaved = setmetatable({}, { __mode = "k" })

-- Retail's red close button; x, y are its TOPRIGHT offset from owner (DragonUI's 1, 0 by default).
function Chrome.SkinCloseButton(button, owner, x, y)
  if not button or closeSaved[button] then return end
  local saved = { width = button:GetWidth(), height = button:GetHeight(), points = savePoints(button), tex = {} }
  for _, s in ipairs(CLOSE_STATES) do
    local tex = button["Get" .. s[1] .. "Texture"](button)
    if tex then
      saved.tex[s[1]] = { tex:GetTexture(), { tex:GetTexCoord() } }
      tex:SetTexture(RED)
      tex:SetTexCoord(s[2], s[3], s[4], s[5])
    end
  end
  closeSaved[button] = saved
  button:SetSize(24, 24)
  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", owner or button:GetParent(), "TOPRIGHT", x or 1, y or 0)
end

function Chrome.RestoreCloseButton(button)
  local saved = button and closeSaved[button]
  if not saved then return end
  closeSaved[button] = nil
  for _, s in ipairs(CLOSE_STATES) do
    local tex, old = button["Get" .. s[1] .. "Texture"](button), saved.tex[s[1]]
    if tex and old then
      tex:SetTexture(old[1])
      if #old[2] > 0 then tex:SetTexCoord(unpack(old[2])) else tex:SetTexCoord(0, 1, 0, 1) end
    end
  end
  button:SetSize(saved.width, saved.height)
  loadPoints(button, saved.points)
end

-- Same centre as Blizzard's 60 px portrait, shrunk to clear the ring (DragonUI's FitWindowPortrait).
local PORTRAIT = { size = 56, x = -2, y = 4 }

local function fitPortrait(state, frame, region)
  if not region or state.portraits[region] then return end
  state.portraits[region] = { width = region:GetWidth(), height = region:GetHeight(), points = savePoints(region) }
  region:SetSize(PORTRAIT.size, PORTRAIT.size)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", frame, "TOPLEFT", PORTRAIT.x, PORTRAIT.y)
end

-- opts.disc: square art behind a portrait (the guild tabard's colour) recut round, as WIM's minimap disc does.
local DISC = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local function makeDisc(state, region)
  if not region or state.discs[region] then return end
  state.discs[region] = { texture = region:GetTexture(), coords = { region:GetTexCoord() } }
  region:SetTexture(DISC)
  region:SetTexCoord(0, 1, 0, 1)
end

local function portraitsOf(frame, opts)
  if opts.portrait == false then return {} end
  return opts.portrait or { "$parentPortrait", "$parentIcon", frame.portrait }
end

-- One queue key per window, so in combat only the last of Apply/Restore runs (protected windows only).
local function run(frame, fn)
  if frame:IsProtected() then ns.Secure:Run("chrome:" .. tostring(frame:GetName() or frame), fn) else fn() end
end

function Chrome.IsApplied(frame)
  local state = states[frame]
  return state ~= nil and state.applied
end

function Chrome.Pieces(frame)
  local state = states[frame]
  return state and state.pieces
end

function Chrome.Apply(frame, layoutName, opts)
  if not frame then return end
  opts = opts or {}
  run(frame, function()
    if Chrome.IsApplied(frame) then return end
    local state = states[frame] or { pieces = {} }
    states[frame] = state
    state.applied, state.hidden, state.portraits, state.discs = true, {}, {}, {}
    Chrome.ApplyLayout(frame, layoutName or "PortraitFrameTemplate", state.pieces)
    if opts.stock ~= false then
      for _, suffix in ipairs(Chrome.STOCK) do hide(state, resolve(frame, "$parent" .. suffix)) end
    end
    for _, ref in ipairs(opts.hide or {}) do hide(state, resolve(frame, ref)) end
    for _, ref in ipairs(portraitsOf(frame, opts)) do fitPortrait(state, frame, resolve(frame, ref)) end
    for _, ref in ipairs(opts.disc or {}) do makeDisc(state, resolve(frame, ref)) end
    if opts.close ~= false then
      state.close = resolve(frame, opts.close or frame.CloseButton or "$parentCloseButton")
      Chrome.SkinCloseButton(state.close, frame, opts.closeX, opts.closeY)
    end
  end)
end

function Chrome.Restore(frame)
  if not frame then return end
  run(frame, function()
    if not Chrome.IsApplied(frame) then return end
    local state = states[frame]
    state.applied = false
    for _, tex in pairs(state.pieces) do tex:Hide() end
    for region, alpha in pairs(state.hidden) do region:SetAlpha(alpha) end
    for region, saved in pairs(state.portraits) do
      region:SetSize(saved.width, saved.height)
      loadPoints(region, saved.points)
    end
    for region, saved in pairs(state.discs or {}) do
      region:SetTexture(saved.texture)
      region:SetTexCoord(unpack(saved.coords))
    end
    Chrome.RestoreCloseButton(state.close)
    state.hidden, state.portraits, state.discs, state.close = {}, {}, {}, nil
  end)
end
