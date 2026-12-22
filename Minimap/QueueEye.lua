-- Retail queue eye on 5.4.8's QueueStatusMinimapButton. Flipbook grids, rates and the found/hover/intro
-- states are DragonflightUI's Mixin/LFG.mixin.lua (MIT, (c) Karl-Heinz Schneider); the art is Blizzard's.
-- 5.4.8 has no Flipbook animation, so an OnUpdate on our own frame steps the cells. Poke ("angry eye") is left out.
local _, ns = ...

local Eye = {}
ns.MinimapEye = Eye

local SIZE, SPOT = 30, { -46, -58 }
local FLIP = {
  initial = { file = "initial", w = 512, h = 256, cell = 44, cols = 11, frames = 52, dur = 1.5 },
  searching = { file = "searching", w = 512, h = 512, cell = 44, cols = 11, frames = 80, dur = 2, loop = true },
  hover = { file = "mouseover", w = 1024, h = 64, cell = 43, cols = 12, frames = 12, dur = 0.4 },
  foundInit = { file = "found-initial", w = 512, h = 512, cell = 44, cols = 11, frames = 70, dur = 2 },
  found = { file = "found-loop", w = 512, h = 256, cell = 44, cols = 11, frames = 41, dur = 1.5, loop = true },
}
FLIP.static = FLIP.searching

local function on()
  return ns.MinimapUI:Active() and ns.UF:Get("minimap", "options.queueEye")
end

local function cellOf(anim, i)
  local col, row = i % anim.cols, math.floor(i / anim.cols)
  return col * anim.cell / anim.w, (col + 1) * anim.cell / anim.w, row * anim.cell / anim.h, (row + 1) * anim.cell / anim.h
end

-- Once-only animations (intro, found intro, hover) hold their last cell until the state moves on.
local function want(self)
  if self.found then
    if self.cur == "foundInit" and not self.done then return "foundInit" end
    if self.cur == "foundInit" or self.cur == "found" then return "found" end
    return "foundInit"
  end
  if self.cur == "initial" and not self.done then return "initial" end
  if self.blizz ~= "searching" then return "static" end
  if self.hover then return "hover" end
  return "searching"
end

local function step(frame, elapsed)
  local self = Eye
  local anim = FLIP[self.cur]
  self.t = self.t + elapsed
  local i = math.floor(self.t / anim.dur * anim.frames)
  if i >= anim.frames then
    if anim.loop then
      self.t = self.t % anim.dur
      i = math.floor(self.t / anim.dur * anim.frames)
    else
      i = anim.frames - 1
      if not self.done then
        self.done = true
        self.texture:SetTexCoord(cellOf(anim, i))
        return self:Update()
      end
    end
  end
  self.texture:SetTexCoord(cellOf(anim, i))
end

function Eye:Play(name)
  local anim = FLIP[name]
  self.cur, self.t, self.done = name, 0, false
  self.texture:SetTexture(ns.UF.Media("Minimap\\groupfinder-eye-flipbook-" .. anim.file))
  self.texture:SetTexCoord(cellOf(anim, 0))
  self.frame:SetScript("OnUpdate", name ~= "static" and step or nil)
end

function Eye:Update()
  if not self.frame then return end
  local name = want(self)
  if name ~= self.cur then self:Play(name) end
end

local function build(button)
  local frame = CreateFrame("Frame", nil, button)
  frame:SetSize(SIZE, SIZE)
  frame:SetPoint("CENTER", button, "CENTER", 0, 0)
  frame:SetFrameLevel(button:GetFrameLevel() + 2)
  Eye.frame = frame
  Eye.texture = frame:CreateTexture(nil, "ARTWORK")
  Eye.texture:SetAllPoints(frame)
  Eye.blizz = "static"
  Eye:Play("static")
  button:HookScript("OnShow", function()
    if not Eye.applied then return end
    Eye:Play("initial")
  end)
  button:HookScript("OnEnter", function()
    Eye.hover = true
    Eye:Update()
  end)
  button:HookScript("OnLeave", function()
    Eye.hover = false
    Eye:Update()
  end)
end

-- Blizzard's border, eye texture and highlight only lose their alpha, and the button keeps its click menu.
local function stock(button)
  return { _G["QueueStatusMinimapButtonBorder"], _G["QueueStatusMinimapButtonIconTexture"], button:GetHighlightTexture() }
end

function Eye:Apply(button)
  if self.applied then return end
  self.applied = true
  local points = {}
  for i = 1, button:GetNumPoints() do points[i] = { button:GetPoint(i) } end
  self.saved = { points = points, alphas = {} }
  for i, region in ipairs(stock(button)) do
    self.saved.alphas[i] = region:GetAlpha()
    region:SetAlpha(0)
  end
  button:ClearAllPoints()
  button:SetPoint("CENTER", _G["Minimap"], "CENTER", SPOT[1], SPOT[2])
  self.frame:Show()
  self:Update()
end

function Eye:Restore(button)
  if not self.applied then return end
  self.applied = false
  for i, region in ipairs(stock(button)) do
    if self.saved.alphas[i] then region:SetAlpha(self.saved.alphas[i]) end
  end
  button:ClearAllPoints()
  for _, p in ipairs(self.saved.points) do button:SetPoint(unpack(p)) end
  self.frame:Hide()
  self.frame:SetScript("OnUpdate", nil)
  self.cur = nil
end

function Eye:Refresh()
  local button = _G["QueueStatusMinimapButton"]
  if not (button and self.frame) then return end
  if on() then
    self:Apply(button)
  else
    self:Restore(button)
  end
end

local function isOurs(eye)
  local button = _G["QueueStatusMinimapButton"]
  return button ~= nil and eye == button.Eye
end

local function blizzard(state)
  return function(eye)
    if not isOurs(eye) then return end
    Eye.blizz = state
    if Eye.applied then Eye:Update() end
  end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  local button = _G["QueueStatusMinimapButton"]
  if not (button and ns.MinimapUI:Active()) then return end
  build(button)
  hooksecurefunc("EyeTemplate_StartAnimating", blizzard("searching"))
  hooksecurefunc("EyeTemplate_StopAnimating", blizzard("static"))
  Eye:Refresh()
end)

local function proposal(found)
  return function()
    Eye.found = found
    if Eye.applied then Eye:Update() end
  end
end
ns:RegisterEvent("LFG_PROPOSAL_SHOW", proposal(true))
for _, event in ipairs({ "LFG_PROPOSAL_FAILED", "LFG_PROPOSAL_SUCCEEDED" }) do
  ns:RegisterEvent(event, proposal(false))
end
hooksecurefunc(ns.MinimapUI, "Refresh", function() Eye:Refresh() end)
