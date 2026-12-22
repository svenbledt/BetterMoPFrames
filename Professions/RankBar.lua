-- Professions rank bar: DragonUI's ProfessionsRankBarTemplate (prof_details.lua buildRankBar, prof_fill.lua; MIT,
-- (c) NeticSoul) laid over 5.4.8's TradeSkillRankFrame at its 236 px width: the profession's own fill easing to a new
-- rank in 0.5 s and its flare fading out once the rank is maxed. DragonUI's flipbook sheets are not shipped
-- (docs/2026-12-22-professions-layout.md). Blizzard keeps setting the stock bar; it is only hidden by alpha.
local _, ns = ...

local P = ns.ProfessionsUI
local Art = ns.ProfessionsArt
local Bar = {}
P.rankbar = Bar

local GROW_TIME, FADE_TIME = 0.5, 1.0
local FILL_W, FLARE_W = 441, 53
-- The retail art (453 x 18 bar, 441 fill) drawn at the stock bar's width.
local K = 236 / FILL_W
Bar.WIDTH = FILL_W * K

local stash = Art.Stash()
local show = Art.Show

function Bar.On()
  return P:Active() and P.Opt("rankbar") and true or false
end

-- The open profession's fill key, found through the spellbook's skill line ids; none for someone else's craft.
function Bar.Key(line)
  local list = { GetProfessions() }
  for i = 1, 6 do
    local index = list[i]
    if index then
      local name, _, _, _, _, _, skillLine = GetProfessionInfo(index)
      if name == line then return Art.KEYS[skillLine] end
    end
  end
end

local function build()
  local f = CreateFrame("Frame", nil, TradeSkillRankFrame)
  f:SetSize(453 * K, 18 * K)
  f:SetPoint("TOPLEFT", TradeSkillRankFrame, "TOPLEFT", -5 * K, -0.5)
  local bg = f:CreateTexture(nil, "BACKGROUND")
  Art.Set(bg, "rankbar-bg")
  bg:SetSize(451 * K, 29 * K)
  bg:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  Bar.fill = f:CreateTexture(nil, "BORDER")
  Bar.fill:SetHeight(18 * K)
  Bar.fill:SetPoint("TOPLEFT", f, "TOPLEFT", 5 * K + K, -3 * K)
  Bar.flare = f:CreateTexture(nil, "ARTWORK", nil, 1)
  Bar.flare:SetBlendMode("ADD")
  Bar.flare:SetHeight(16 * K)
  Bar.flare:SetPoint("RIGHT", Bar.fill, "RIGHT", 0, 0)
  local border = f:CreateTexture(nil, "ARTWORK", nil, 2)
  Art.Set(border, "rankbar-border")
  border:SetSize(451 * K, 29 * K)
  border:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
  Bar.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  Bar.text:SetPoint("CENTER", Bar.fill, "LEFT", Bar.WIDTH / 2, 0)
  -- Forever's OnHide forgets the value, so the bar plays again every time it shows.
  f:SetScript("OnHide", function() Bar.ratio, Bar.key, Bar.growFrom, Bar.fadeStart = nil, nil, nil, nil end)
  Bar.frame = f
  Bar.driver = CreateFrame("Frame")
end

-- The fill art keeps its own scale; the bar uncovers `ratio` of it from the left, the flare rides its end.
local function draw(ratio)
  local w = math.max(0, math.min(1, ratio)) * Bar.WIDTH
  if w <= 0 then
    Bar.fill:Hide()
    Bar.flare:Hide()
    return
  end
  local e = Art.ATLAS[Art.Fill(Bar.key)]
  local unit = (e[5] - e[4]) / FILL_W
  Bar.fill:SetTexture(e[1])
  Bar.fill:SetVertexColor(1, 1, 1)
  Bar.fill:SetTexCoord(e[4] + unit, e[4] + unit * (1 + w / K), e[6], e[7])
  Bar.fill:SetWidth(w)
  Bar.fill:Show()
  local flare = Art.Flare(Bar.key)
  if not flare then
    Bar.flare:Hide()
    return
  end
  local f = Art.ATLAS[flare]
  local fw = math.min(FLARE_W * K, w)
  Bar.flare:SetTexture(f[1])
  Bar.flare:SetTexCoord(f[5] - fw / (FLARE_W * K) * (f[5] - f[4]), f[5], f[6], f[7])
  Bar.flare:SetWidth(fw)
  Bar.flare:Show()
end

-- Returns true while the fill or the flare is still moving.
local function step(now)
  local busy, ratio = false, Bar.ratio or 0
  if Bar.growFrom then
    local t = (now - Bar.growStart) / GROW_TIME
    if t >= 1 then
      Bar.growFrom = nil
    else
      ratio, busy = Bar.growFrom + (Bar.ratio - Bar.growFrom) * math.sin(t * math.pi / 2), true
    end
  end
  if Bar.fadeStart then
    local t = (now - Bar.fadeStart) / FADE_TIME
    if t >= 1 then
      Bar.fadeStart, Bar.flareAlpha = nil, 0
    else
      Bar.flareAlpha, busy = 1 - math.sin(t * math.pi / 2), true
    end
  end
  draw(ratio)
  Bar.flare:SetAlpha(Bar.flareAlpha or 1)
  return busy
end

local function onUpdate()
  if not step(GetTime()) then Bar.driver:SetScript("OnUpdate", nil) end
end

-- ProfessionsRankBarMixin: a new profession jumps, a new rank eases, reaching the cap fades the flare.
local function setValue(key, ratio, full)
  local now = GetTime()
  local changed = Bar.key ~= key or Bar.ratio == nil
  if not changed and Bar.ratio == ratio then return end
  if full and not changed then
    Bar.fadeStart = now
  else
    Bar.fadeStart, Bar.flareAlpha = nil, full and 0 or 1
  end
  if changed then
    Bar.growFrom = nil
  else
    Bar.growFrom, Bar.growStart = Bar.ratio, now
  end
  Bar.key, Bar.ratio = key, ratio
  if step(now) then Bar.driver:SetScript("OnUpdate", onUpdate) end
end

function Bar.Update()
  if not (P.installed and Bar.frame) then return end
  local on = Bar.On()
  show(Bar.frame, on)
  if not on then return end
  local name, rank, maxRank, modifier = GetTradeSkillLine()
  rank, maxRank = rank or 0, maxRank or 0
  local ratio = maxRank > 0 and math.min(rank / maxRank, 1) or 0
  setValue(Bar.Key(name), ratio, maxRank > 0 and rank >= maxRank)
  if (modifier or 0) > 0 then
    Bar.text:SetText(string.format("%s %d (+%d)/%d", name or "", rank, modifier, maxRank))
  else
    Bar.text:SetText(string.format("%s %d/%d", name or "", rank, maxRank))
  end
end

function Bar.Refresh()
  if not P.installed then return end
  local on = Bar.On()
  if on and not Bar.frame then build() end
  if on then
    for _, region in ipairs({ TradeSkillRankFrameBorder, TradeSkillRankFrameBackground, TradeSkillRankFrameSkillRank,
      TradeSkillRankFrame:GetStatusBarTexture() }) do
      stash.Conceal(region)
    end
  else
    stash.RevealAll()
  end
  Bar.Update()
end

-- TradeSkillRankFrame's XML binds SKILL_LINES_CHANGED straight to the unhooked TradeSkillFrame_Update.
local function onSkill()
  if P.installed and TradeSkillFrame:IsShown() then Bar.Update() end
end
ns:RegisterEvent("SKILL_LINES_CHANGED", onSkill)
ns:RegisterEvent("TRADE_SKILL_UPDATE", onSkill)

P.AddPart(Bar)
