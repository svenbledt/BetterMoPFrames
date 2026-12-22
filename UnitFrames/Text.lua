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

local FORMATS = {
  short = function(cur, max) return UF.FormatShort(cur) .. " / " .. UF.FormatShort(max) end,
  full = function(cur, max) return string.format("%d / %d", cur, max) end,
  percent = function(cur, max) return string.format("%d%%", cur / max * 100) end,
  shortpercent = function(cur, max)
    return string.format("%s (%d%%)", UF.FormatShort(cur), cur / max * 100)
  end,
  percentshort = function(cur, max)
    return string.format("%d%% (%s)", cur / max * 100, UF.FormatShort(cur))
  end,
  current = function(cur) return UF.FormatShort(cur) end,
  currentfull = function(cur) return string.format("%d", cur) end,
  none = function() return "" end,
}

UF.TEXT_FORMATS = {
  { "short", "5.3k / 5.3k" }, { "full", "5300 / 5300" }, { "percent", "100%" },
  { "shortpercent", "5.3k (100%)" }, { "percentshort", "100% (5.3k)" }, { "current", "5.3k" }, { "currentfull", "5300" }, { "none", "None" },
}

-- nil leaves Blizzard's text alone (no max yet); an unknown format reads as short.
function UF.StatusText(cur, max, format)
  if not max or max <= 0 then return nil end
  return (FORMATS[format] or FORMATS.short)(cur, max)
end
