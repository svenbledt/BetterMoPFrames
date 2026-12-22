# Nameplates (phase B) — design

Owner, 2026-12-22: nameplates as the second half of "minimap and chat + tooltip in one and also the nameplates".
Plater is off on this account ("plater is disabled currently"), so these become the owner's nameplates.
Scope (owner's pick): **everything DragonUI's nameplates have**. Approach (owner's pick): **restyle Blizzard's
plates**, not own bars over them.

## Intent
Retail-looking nameplates that match the rest of BetterMoPFrames, so one addon covers the whole interface, with
DragonUI's feature list rebuilt on the 5.4.8 client.

## Goals, in three owner-checked steps
1. **Look and core.** Retail health bar (capsule border, fill, dark background), retail cast bar with icon,
   spell name, shield for uninterruptible casts, interrupted state. Colours: class colour for players, reaction
   colour for NPCs, tapped grey. Threat colouring (tank/dps view: secure, losing, lost). Target: selection
   border, non-targets dimmed (alpha option). Raid marker, elite and rare marks (retail art), level and name
   text with size options. Friendly and enemy plates styled separately (size, show name only for friendlies).
2. **Auras.** Your own debuffs (and an allow-list of crowd control) on enemy plates, with duration swirl and
   time text; sizes, count per row, position.
3. **Extras.** Quest marks on quest mobs, combo points on the target plate, totem icons replacing totem
   plates, larger click area.

## Non-goals
Personal resource display, nameplate scripting or per-mob custom colours (Plater territory), "nameplate units"
API emulation for other addons, friendly-plate auras.

## Anti-goals
No per-frame cost that drops frame rate in a 40-man raid: the plate scan only walks `WorldFrame` children when
their count changed (TidyPlates' rule), restyling happens once per plate, updates are event- or hook-driven.
Never fight Plater/TidyPlates/Kui: the module steps aside when any is loaded.

## How 5.4.8 plates work (constraints)
- Plates are `WorldFrame` children named `NamePlate%d`. Layout (from TidyPlates 6.14 for 50400; **not proof**,
  verified in game by a new probe before step 1 ships):
  `plate:GetChildren()` → bar group, name group; bar group children → health `StatusBar`, cast `StatusBar`;
  bar group regions → threat glow, health border, highlight, level text, skull, raid icon, elite icon;
  name group region → name text; cast regions (from the 2nd) → border, no-interrupt shield, spell icon,
  spell text, shadow.
- **No unit token per plate.** The unit is known only for: target (the plate whose alpha is 1 while a target
  exists), mouseover (highlight shown), and by name + health match. Class colour for enemy players comes from
  the 5.4.8 CVar-driven class colour Blizzard paints on the health bar (`ShowClassColorInNameplate`), read
  back from the bar colour, not from a unit.
- Plate frames are not protected in 5.4.8; their art can be changed in combat. Plate *size* changes go
  through `ns.Secure` anyway (cheap, safe if a later client protects them).
- Auras: exact only on target/mouseover/focus plates (`UnitAura`); other plates get **your own** debuffs
  tracked from `COMBAT_LOG_EVENT_UNFILTERED` by destination GUID, with durations from your last `UnitAura`
  read of that spell (DragonUI's method).

## Art
DragonUI `Textures/Nameplates/Retail/` (cut from Blizzard's retail nameplate and cast bar sheets; its
`THIRD_PARTY_NOTICES.md` "Retail nameplate artwork") → `Media/Nameplates/`, credited in `Media/NOTICE.md`.
`nameplate-bake.blp` is DragonUI's own pre-render (MIT, credited). DragonUI's other `Nameplates/` files
(bar-*.tga, combo, elite/rare icons) have no recorded source and are **not** copied: elite/rare and combo
marks use retail cells from the same sheets or the 5.4.8 client's own art.

## Settings and placement
Module `ns.Nameplates` with a General-page switch (needs /reload) and `Blocker()` for Plater, TidyPlates,
Kui_Nameplates, ElvUI. One options section "Nameplates" with pages Enemy, Friendly, Cast bar, Auras, Extras;
only changed values stored. Nameplates are not movable in the editor. Blizzard's own nameplate CVars (show
enemies/friends, overlap) are left to the game options.

## Approaches considered
1. Restyle Blizzard's plate regions in place — **chosen** (project rule; Blizzard keeps the values current).
2. Own bars over hidden Blizzard art (DragonUI, TidyPlates) — rejected by the owner and by the project rule.
3. Re-enable Plater — not this addon's job.

## Builder-check answers (builder's calls, 2026-12-22)
- **Scope is final.** The goals list is DragonUI's `features/` folder one for one (auras, castbar, clickbox,
  combo, elite, quest, raid_marker, retail_chrome, tap, threat, totem; `widgets.lua` is only its registry).
- **Which plate gets your debuffs:** a plate carries a GUID once it has been your target, mouseover or focus,
  or when it is the only visible plate with that name. Debuffs show only on plates with a GUID; unknown plates
  stay bare rather than guess in same-name packs.
- **Class colour:** with the module on, the addon writes `ShowClassColorInNameplate` = 1 once (queued out of
  combat, like "Cast on key down"), so player detection by bar colour works; switching the module off writes
  it back only if the addon wrote it.
- **ElvUI** is a blanket blocker (not installed on this client); revisit if someone runs ElvUI here.

## Left to the builder
Exact colours and sizes, threat thresholds, the CC allow-list, quest-mark detection method (tooltip scan by
name), DragonUI code may be ported with credit (MIT), file split under `Nameplates/`.
