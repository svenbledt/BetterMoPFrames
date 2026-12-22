-- Loss-of-control alert tweaks after BetterBlizzFrames' (behaviour only: BBF is All Rights Reserved, nothing
-- of it is used): move and scale it, hide its red lines and dark band, resize its text and timer.
local _, ns = ...

local LossOfControl = ns.Extras.Module("LossOfControl", false)

ns.Settings:RegisterMovable({ key = "lossOfControl", frame = "LossOfControlFrame", module = "LossOfControl",
  defaults = {
    scale = 1, point = { "CENTER", "UIParent", "CENTER", 0, 0 },
    options = { hideLines = false, hideBackground = false, textScale = 1, timerScale = 1 },
  },
}, "screen", "Loss of control")
ns.Settings:Register("lossOfControl", {
  { key = "options.hideLines", kind = "check", label = "Hide the red lines", group = "features", scope = "look" },
  { key = "options.hideBackground", kind = "check", label = "Hide the dark band", group = "features", scope = "look" },
  { key = "options.textScale", kind = "slider", label = "Text size", min = 0.5, max = 2, step = 0.05,
    group = "size", scope = "look" },
  { key = "options.timerScale", kind = "slider", label = "Timer size", min = 0.5, max = 2, step = 0.05,
    group = "size", scope = "look" },
})
local function opt(key) return ns.UF:Get("lossOfControl", "options." .. key) end

local touched, baseFont = {}, nil

local function alpha(region, hide)
  if not region then return end
  if hide then
    region:SetAlpha(0)
    touched[region] = true
  elseif touched[region] then
    region:SetAlpha(1)
    touched[region] = nil
  end
end

function LossOfControl:Style()
  local f = LossOfControlFrame
  if not f then return end
  local on = self:Active()
  alpha(f.RedLineTop, on and opt("hideLines"))
  alpha(f.RedLineBottom, on and opt("hideLines"))
  alpha(f.blackBg, on and opt("hideBackground"))
  local text = f.AbilityName
  if text then
    baseFont = baseFont or { text:GetFont() }
    local scale = on and opt("textScale") or 1
    if baseFont[2] then text:SetFont(baseFont[1], baseFont[2] * scale, baseFont[3]) end
  end
  if f.TimeLeft then f.TimeLeft:SetScale(on and opt("timerScale") or 1) end
end

ns:RegisterEvent("PLAYER_LOGIN", function()
  if type(LossOfControlFrame_SetUpDisplay) == "function" then
    hooksecurefunc("LossOfControlFrame_SetUpDisplay", function() LossOfControl:Style() end)
  end
  if LossOfControl:Active() then LossOfControl:Style() end
end)
ns.Extras.OnChange("lossOfControl", function() LossOfControl:Style() end)
