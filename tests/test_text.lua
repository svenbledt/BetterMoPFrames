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
  assert(S(5, 10, "none") == nil)
  assert(S(0, 0, "short") == nil)
end

return T
