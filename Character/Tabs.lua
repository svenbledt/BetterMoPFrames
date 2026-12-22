-- Retail bottom tabs on CharacterFrameTab1-4: DragonUI's tabs.lua (MIT, (c) NeticSoul) cut of uiframetabs,
-- chained left to right so a hidden Pet or Currency tab leaves no gap. Blizzard's own scripts keep the clicks.
local _, ns = ...

local CharacterUI = ns.CharacterUI
local TAB_TEX = ns.UF.Media("Windows\\uiframetabs")
local NUM_TABS, START_X, START_Y, GAP = 4, 11, 2, 1
local TAB_H, MIN_W, TEXT_PAD = 32, 62, 30
local TEXT_X, TEXT_ACTIVE_Y, HL_ALPHA = -2, -7, 0.4

-- { width, height, texcoords, point, x }: inactive caps overhang 5 px, the taller active ones 4 / 6.
local CAPS = {
  Left = { 35, 36, { 0.015625, 0.5625, 0.816406, 0.957031 }, "TOPLEFT", -5 },
  Right = { 37, 36, { 0.015625, 0.59375, 0.667969, 0.808594 }, "TOPRIGHT", 5 },
  LeftDisabled = { 35, 42, { 0.015625, 0.5625, 0.496094, 0.660156 }, "TOPLEFT", -4 },
  RightDisabled = { 37, 42, { 0.015625, 0.59375, 0.324219, 0.488281 }, "TOPRIGHT", 6 },
}
local MIDDLES = {
  { "Middle", "", 36, { 0, 0.015625, 0.175781, 0.316406 } },
  { "MiddleDisabled", "Disabled", 42, { 0, 0.015625, 0.00390625, 0.16796875 } },
}
local HIGHLIGHT = {
  { "Left", 35, { 0.015625, 0.5625, 0.816406, 0.933594 }, "TOPLEFT" },
  { "Right", 37, { 0.015625, 0.59375, 0.667969, 0.785156 }, "TOPRIGHT" },
}
local HL_MIDDLE, HL_H = { 0, 0.015625, 0.175781, 0.292969 }, 30

local styled = setmetatable({}, { __mode = "k" })

local function tab(i) return _G["CharacterFrameTab" .. i] end
local function part(t, key) return _G[t:GetName() .. key] end

local function art(tex, coords)
  tex:SetTexture(TAB_TEX)
  tex:SetTexCoord(unpack(coords))
end

local function highlight(t)
  local pieces, ends = {}, {}
  for _, h in ipairs(HIGHLIGHT) do
    local tex = t:CreateTexture(nil, "HIGHLIGHT")
    art(tex, h[3])
    tex:SetSize(h[2], HL_H)
    tex:SetPoint(h[4], part(t, h[1]), h[4], 0, 0)
    tex:SetBlendMode("ADD")
    pieces[#pieces + 1], ends[h[1]] = tex, tex
  end
  local middle = t:CreateTexture(nil, "HIGHLIGHT")
  art(middle, HL_MIDDLE)
  middle:SetHorizTile(true)
  middle:SetHeight(HL_H)
  middle:SetPoint("TOPLEFT", ends.Left, "TOPRIGHT", 0, 0)
  middle:SetPoint("TOPRIGHT", ends.Right, "TOPLEFT", 0, 0)
  middle:SetBlendMode("ADD")
  pieces[#pieces + 1] = middle
  return pieces
end

local function restyle(t)
  if styled[t] then return end
  for key, c in pairs(CAPS) do
    local tex = part(t, key)
    tex:ClearAllPoints()
    art(tex, c[3])
    tex:SetSize(c[1], c[2])
    tex:SetPoint(c[4], t, c[4], c[5], 0)
  end
  for _, m in ipairs(MIDDLES) do
    local tex = part(t, m[1])
    tex:ClearAllPoints()
    art(tex, m[4])
    tex:SetHorizTile(true)
    tex:SetHeight(m[3])
    tex:SetPoint("TOPLEFT", part(t, "Left" .. m[2]), "TOPRIGHT")
    tex:SetPoint("TOPRIGHT", part(t, "Right" .. m[2]), "TOPLEFT")
  end
  local stock = t:GetHighlightTexture()
  if stock then stock:SetAlpha(0) end
  styled[t] = highlight(t)
end

-- Selected = Blizzard's active art is up (PanelTemplates_SelectTab shows the *Disabled set).
local function sync(t)
  local selected = part(t, "MiddleDisabled"):IsShown()
  local text = part(t, "Text")
  text:ClearAllPoints()
  text:SetPoint("CENTER", t, "CENTER", TEXT_X, selected and TEXT_ACTIVE_Y or 0)
  for _, tex in ipairs(styled[t]) do tex:SetAlpha(selected and 0 or HL_ALPHA) end
  local font = selected and GameFontHighlightSmall or GameFontNormalSmall
  text:SetFontObject(font)
  t:SetFrameLevel(CharacterFrame:GetFrameLevel() + (selected and 4 or 1))
end

local function resize(t)
  local text = part(t, "Text")
  text:SetWidth(0)
  t:SetWidth(math.floor(math.max(MIN_W, text:GetStringWidth() + TEXT_PAD) + 0.5))
  t:SetHeight(TAB_H)
  sync(t)
end

local function rechain()
  local prev
  for i = 1, NUM_TABS do
    local t = tab(i)
    if t:IsShown() then
      restyle(t)
      resize(t)
      t:ClearAllPoints()
      if prev then
        t:SetPoint("TOPLEFT", prev, "TOPRIGHT", GAP, 0)
      else
        t:SetPoint("TOPLEFT", CharacterFrame, "BOTTOMLEFT", START_X, START_Y)
      end
      prev = t
    end
  end
end

-- CharacterFrame_TabBoundsCheck resizes through PanelTemplates_TabResize; our width wins afterwards.
local busy = false
local function afterResize(t)
  if busy or not styled[t] then return end
  busy = true
  rechain()
  busy = false
end

local function afterSelect(t)
  if styled[t] then sync(t) end
end

CharacterUI.AddPart({
  install = function()
    for i = 1, NUM_TABS do
      restyle(tab(i))
      tab(i):HookScript("OnShow", rechain)
      tab(i):HookScript("OnHide", rechain)
    end
    hooksecurefunc("PanelTemplates_TabResize", afterResize)
    hooksecurefunc("PanelTemplates_SelectTab", afterSelect)
    hooksecurefunc("PanelTemplates_DeselectTab", afterSelect)
    rechain()
  end,
})
