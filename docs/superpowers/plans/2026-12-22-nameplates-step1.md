# Nameplates step 1 (look and core) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** Blizzard's 5.4.8 nameplates restyled to retail: health and cast bars, colours, threat, target
highlight, raid/elite marks, text.

**Architecture:** `Nameplates/` module `ns.Nameplates` (gate like `ns.ActionBars`). `Plates.lua` finds plates
(`WorldFrame` children named `NamePlate%d`, rescanned only when the child count changes) and hands each new one
to `Style.lua` once; `Atlas.lua` is DragonUI's retail atlas + nine-slice builder, ported with credit (MIT).
Updates hook the plate's own bars (`OnValueChanged`, `OnShow`), never a per-plate OnUpdate.

**Spec:** `docs/superpowers/specs/2026-12-22-nameplates-design.md`.

## Global Constraints
- 5.4.8 only; plate layout is TidyPlates' until the probe proves it. Texture paths with backslashes.
- All new files and media land in Task 1, so the later tasks need only `/reload`.
- Owner in-game check after Task 1 (probe) and after Task 4.

## Review Focus
1. A plate recycled for another unit (hidden, then shown for a new mob) gets its colours/borders redone.
   Test `recycled_plate_restyled`.
2. Plater/TidyPlates/Kui loaded: no scan, no restyle. Test `plates_untouched_when_module_off`.
3. Scan cost: no `WorldFrame:GetChildren()` walk when the child count is unchanged. Test `scan_only_on_new_children`.
4. Target change in combat: borders and alpha follow without errors. Test `target_border_follows_target`.
5. Class-colour CVar written once, restored only if we wrote it. Test `class_cvar_written_once`.

### Task 1: Discovery, probe, files and media
`Plates.lua`: scanner, registry, `Nameplates:Each(fn)`, `OnPlate` callback list; `Dev/Probe.lua` writes
`probe.plates` (children/regions object types of the first plate seen). Manifest: DragonUI `Nameplates/Retail/`
nameplate-atlas, nameplate-bar, nameplate-bake, castbar-atlas, cast-fill-{standard,channel,uninterruptible,
interrupted}, aggro-flare → `Media/Nameplates/`. Empty `Atlas.lua`/`Style.lua` stubs in the TOC.
Tests: `finds_new_plates`, `scan_only_on_new_children`, `plates_untouched_when_module_off`, `probe_records_plate`.

### Task 2: Retail look
Atlas port; health bar: stock border/glow/highlight cleared, barBg nine-slice around, fill texture, 148x16
default; cast bar: castFrame, fills by state, shield when uninterruptible, icon left, spell text; name above,
level right; raid icon left; elite/rare mark; selected/deselected borders and non-target alpha.
Tests: `plate_gets_retail_art`, `cast_bar_states`, `target_border_follows_target`, `recycled_plate_restyled`.

### Task 3: Colours and threat
Player class colour (bar colour read back), reaction colours, tapped grey; threat from the stock glow's
colour (tank/dps option); class CVar written once. Tests: `reaction_colours`, `threat_colours_by_role`,
`class_cvar_written_once`.

### Task 4: Options
Section "Nameplates": Enemy, Friendly, Cast bar pages (sizes, text sizes, non-target alpha, name-only
friendlies, threat mode). Tests: `options_resize_plates`, `profile_switch_restyles_plates`.
