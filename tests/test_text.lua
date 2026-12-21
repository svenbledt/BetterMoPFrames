local T = {}

function T.format_short(load)
  local F = load().ns.UF.FormatShort
  local cases = {
    { 0, "0" }, { 999, "999" }, { 1500, "1.5k" }, { 245300, "245.3k" },
    { 500000, "500k" }, { 1000000, "1m" }, { 12345678, "12.3m" },
  }
  for _, c in ipairs(cases) do
    assert(F(c[1]) == c[2], c[1] .. " -> " .. tostring(F(c[1])))
  end
end

function T.status_text(load)
  local S = load().ns.UF.StatusText
  assert(S(245300, 500000, "short") == "245.3k / 500k", tostring(S(245300, 500000, "short")))
  assert(S(5, 10, "none") == "")
  assert(S(0, 0, "short") == nil)
end

function T.format_full(load)
  local S = load().ns.UF.StatusText
  assert(S(5300, 5300, "full") == "5300 / 5300", tostring(S(5300, 5300, "full")))
end

function T.format_percent(load)
  local S = load().ns.UF.StatusText
  assert(S(5300, 5300, "percent") == "100%")
  assert(S(1, 3, "percent") == "33%", tostring(S(1, 3, "percent")))
end

function T.format_shortpercent(load)
  local S = load().ns.UF.StatusText
  assert(S(5300, 5300, "shortpercent") == "5.3k (100%)", tostring(S(5300, 5300, "shortpercent")))
end

function T.format_none(load)
  assert(load().ns.UF.StatusText(5300, 5300, "none") == "")
end

function T.unknown_text_format_falls_back(load)
  local S = load().ns.UF.StatusText
  assert(S(5300, 5300, "bogus") == "5.3k / 5.3k", tostring(S(5300, 5300, "bogus")))
end

return T
