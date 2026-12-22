# Nameplates Step 2 (Auras) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Your own debuffs, plus an allow-list of crowd control, as icons on enemy nameplates, with a cooldown swirl and time text.

**Architecture:** `Nameplates/Auras.lua` (new; needs a client restart) holds an aura store keyed by GUID. Exact reads come from `UnitAura` on target and mouseover (and focus, which has no plate signal; it only feeds the store). Other plates are fed from `COMBAT_LOG_EVENT_UNFILTERED` (your own applies and removes, durations from your last `UnitAura` read of that spell). A plate gets a GUID while it is your target (alpha 1) or mouseover (stock highlight shown), or when it is the only shown plate with a combat-log name. It loses the GUID on hide. Icons are drawn on demand, per plate.

**Tech Stack:** Lua 5.1, 5.4.8 API. Native `Cooldown` frames (`CreateFrame("Cooldown")` + `SetCooldown`), no template.

**Spec:** `docs/superpowers/specs/2026-12-22-nameplates-design.md` (goal 2, "Which plate gets your debuffs").

## Global Constraints
- Enemy plates only (non-goal: friendly-plate auras). Unknown plates stay bare rather than guess in same-name packs.
- No per-frame scan: icons refresh on store change; time text on a 0.2 s ticker over shown icons only.
- Settings page "Auras" in the Nameplates section; only changed values stored.
- CLEU args are passed to the handler (5.4.8 has no `CombatLogGetCurrentEventInfo`; checked in the client binary).

## Review Focus
- A recycled plate must never keep the previous mob's icons.
- Two same-name mobs: neither plate gets combat-log icons until it is targeted or moused over.
- An aura removed while no plate shows it must not reappear when the plate binds later.
- Combat-log applies with no known duration show the icon without a swirl, never a wrong timer.
- `UNIT_DIED` clears the GUID's auras.

### Task 1: Aura store and plate binding
**Files:** Create `Nameplates/Auras.lua` (TOC after `Nameplates\Style.lua`); Test `tests/test_nameplates.lua`.
**Produces:** `ns.PlateAuras` with `Store[guid] = { [spellId] = { icon, count, duration, expires } }`, `:ScanUnit(unit)`, `:Combat(...)` (CLEU args), `:Bind(plate, guid)`, `:For(plate) -> list sorted by expires`.
- [ ] Tests: `unit_scan_fills_store` (player-cast debuff + allow-listed CC from another caster; others ignored), `combat_log_tracks_own_debuffs` (applied by you with a duration learnt from an earlier scan; others' applies ignored; removed and UNIT_DIED clear), `target_plate_binds_guid`, `same_name_plates_stay_bare`, `recycled_plate_drops_guid`.
- [ ] Implement, run all checks, commit.

### Task 2: Icons and settings
**Files:** Modify `Nameplates/Auras.lua`; Test `tests/test_nameplates.lua`.
- Skin `plateAuras` (label "Auras"): `size.icon` 20 (12–40), `layout.perRow` 5 (1–10), `options.offsetY` 4 (−20–40), `text.time` 10 (6–16), `options.show` true, `options.cc` true.
- Icons sit in rows above the name, centred, left to right by soonest expiry. Each: icon texture (trimmed texcoords 0.08–0.92), native `Cooldown` swirl, time text (m/s format), stack count.
- [ ] Tests: `plate_shows_own_debuff_icons`, `icons_follow_settings`, `friendly_plate_has_no_auras`, `expired_aura_drops_on_tick`.
- [ ] Implement, run all checks, commit. Then owner check (client restart: new file).
