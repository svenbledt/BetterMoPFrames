local _, ns = ...

local UF = ns.UF

local function oneDecimal(value, suffix)
  local s = string.format("%.1f", value):gsub("%.0$", "")
  return s .. suffix
end

function UF.FormatShort(n)
  if n >= 1000000 then return oneDecimal(n / 1000000, "m") end
  if n >= 1000 then return oneDecimal(n / 1000, "k") end
  return tostring(math.floor(n))
end

function UF.StatusText(cur, max, format)
  if format ~= "short" or not max or max <= 0 then return nil end
  return UF.FormatShort(cur) .. " / " .. UF.FormatShort(max)
end
