# Unit frames — design

Date: 2026-12-21. Status: owner decisions recorded; awaiting approval of this document.

## Intent

BetterMoPFrames exists to give the 5.4.8 client the Dragonflight unit-frame look, the way DragonUI does for 3.3.5a. Nothing about the stock frames is "broken"; the new look is the point. On top of the look comes BetterBlizzFrames-style customisation (move/scale frames and names, aura sizing and filtering, absorbs, combat/class indicators, party castbars, text formats). This document covers the first version: the look, delivered through an engine that makes that customisation cheap to add next.

Audience: the owner and friends. Not published (see Art).

## Goals (v1)

- Restyle Blizzard's own frames to the Dragonflight look: player, target, focus, target-of-target, focus-target, pet, party 1-4, boss 1-5, arena 1-5, and the player's MoP class resources.
- Health, power, portraits, names, level, status text, castbars, target/focus auras in that look.
- Every visual value (texture, crop, anchor, size, scale, text format) lives in data stored per profile, so the next step (options window, BBF tweaks) edits data, not code.
- Works in and out of combat with no taint errors and no "action blocked" messages.

## Non-goals (v1)

- No options window. Settings exist in the profile with good defaults; the window is the next project.
- No BBF tweak breadth yet (party castbars, absorb indicators, combat/class/race indicators, aura filtering/enlarging, dark mode, name moving). The engine must make them additive; they are not built now.
- No raid frames, no raid-style compact party frames (`CompactPartyFrame`); they are a later module. If the player has "Use Raid-Style Party Frames" on, v1 leaves them alone.
- No player buff/debuff bar (`BuffFrame`), nameplates, action bars, minimap.
- No mover / edit mode. v1 places frames at Dragonflight-style default positions (overridable per profile through `overrides`).

## Anti-goals

- Replacing Blizzard's secure unit buttons with our own, or re-implementing what Blizzard already draws correctly (vehicle swaps, threat, PvP flags, raid target icons) — "restyle, don't replace" is the owner's call.
- Taint. Any restyle that makes Blizzard's frames throw "action blocked" or break targeting/click-casting in combat is a failure even if it looks right.
- Copying code from DragonUI or BetterBlizzFrames (BBF is All Rights Reserved; the addon is written from scratch). Their behaviour and layouts are reference only.

## Constraints

- 5.4.8 API only (CLAUDE.md "5.4.8 API discipline"); every new global goes through `tools/api548.txt` after verification. Blizzard frame names below come from memory of 5.4.8 FrameXML and **must be verified in game** before use; the first plan task is a probe that confirms them.
- Combat lockdown: `SetPoint`, `SetScale`, `SetSize`, `Show/Hide`, `SetParent` on Blizzard's secure unit frames only out of combat. Texture, texcoord, colour, font and non-secure child changes are allowed any time.
- Settings shape is `profiles[name].modules[modName]` (Core/Profiles.lua); modules must re-read `self.db` in `OnProfileChanged`.
- Texture paths use backslashes.

## Approaches considered

1. **Per-frame code (DragonUI's way).** Each frame module hides Blizzard art, adds textures, hooks updates by hand. Simplest start; every later option is hand-written per frame (DragonUI's unit frames are ~17,600 lines).
2. **Shared skin engine + per-frame data (chosen).** Frames are described as data; one engine applies, re-applies after Blizzard resets, and defers secure changes to out of combat. More engine work up front; options become data edits uniformly.
3. **Own art layer over Blizzard's.** Hide all Blizzard art, draw everything ourselves above Blizzard's buttons and bars. Most freedom, but re-builds what Blizzard draws, against "restyle, don't replace".

Owner picked 2.

## Art

- Source (owner's call): DragonflightUI's cut textures (`github.com/Karl-HeinzSchneider/WoW-DragonflightUI`, MIT code; `Textures/Unitframe`, `Textures/Partyframe`, `Textures/Bossframe`, castbar art), copied into `Media/` in this repo. DragonflightUI is the original source of DragonUI's unit-frame art and targets a MoP client. Fall back to DragonUI's cuts for anything DragonflightUI lacks. All of it is Blizzard's retail art; the owner accepted that for personal/friends use. `Media/NOTICE.md` credits Blizzard and names the conduit addon per file. Copy only Blizzard art, never a conduit's own non-Blizzard files.
- Missing pieces are extracted from the owner's Battle.net install (`D:\WoW\World of Warcraft\_retail_` / `_classic_`), not drawn.
- Copy only files a frame description references; no wholesale copy of DragonUI's tree.
- **Class resources:** neither DragonflightUI nor DragonUI restyles MoP class resources; DragonflightUI's MoP support only re-anchors Blizzard's stock frames under its player frame. v1 does the same: keep the 5.4.8 client's own art for every class resource, repositioned and scaled to sit with the new player frame. Restyling them is a later option.

## Design

### The skin engine (`UnitFrames/Engine.lua`)

A frame description ("skin") is a table:

- `frame` — Blizzard global name, or a function returning the frame (party/boss/arena indexes, load-on-demand frames).
- `hide` — Blizzard regions to hide or zero out (e.g. the stock border texture). Hidden by setting alpha/texture, not by re-parenting secure children.
- `pieces` — our textures: `{ key, layer, texture, texcoord, size, anchor }`, created once as children of the Blizzard frame (non-secure regions; safe in combat).
- `bars` — re-texturing of Blizzard's own health/power status bars (texture, colour rule, size, anchor).
- `texts` — Blizzard font strings to restyle and re-anchor, plus a format rule.
- `placement` — position/scale of the Blizzard frame itself (secure; deferred).
- `hooks` — Blizzard functions after which the skin must re-apply (via `hooksecurefunc`, never by replacing functions).
- `variants` — alternative piece sets keyed by state (e.g. target classification normal/elite/rare/rareelite/worldboss; vehicle on/off).

Engine responsibilities:

- `Apply(skin)` builds pieces once, then applies everything; `Reapply(skin)` re-runs the cheap parts after a Blizzard hook fires.
- A secure-change queue: any placement/size/scale/show/hide on a protected frame while `InCombatLockdown()` is queued and flushed on `PLAYER_REGEN_ENABLED`.
- Load-on-demand frames (arena: `Blizzard_ArenaUI`) are skinned when their addon loads (`ADDON_LOADED`).
- **Storage (builder's call, stated):** skin defaults live in code, not in the profile. A profile stores only values the player changed, as a flat map `mod.db.overrides["frameKey.path"] = value`. Values resolve as override → skin default, so later fixes to crops/positions reach existing profiles and exports carry only real choices. `mod.defaults` stays small (feature toggles only). No change to Core or the saved shape is needed.
- `OnProfileChanged` re-applies every skin.

### Positions (owner's call)

BetterMoPFrames' positions always win. Blizzard's own frame dragging (Unlock Frame on player/target, shift-drag on focus) is turned off for restyled frames, and Blizzard's saved user position is ignored; the engine re-places frames after any Blizzard code that moves them. Positions are per profile, so a spec-driven profile switch may move frames (after combat). Moving frames by hand comes later with this addon's own mover.

### Frame modules

One small module per frame group, each mostly a skin table plus the update hooks unique to it: `Player`, `Target` (also focus — same layout), `TargetOfTarget` (ToT + focus-target), `Pet`, `Party`, `Boss`, `Arena`, `ClassResources`, `Castbars`, `Auras`.

Expected Blizzard frames (verify first; DragonflightUI's MoP Classic code uses the same class-resource names): `PlayerFrame`, `TargetFrame`, `FocusFrame`, `TargetFrameToT`, `FocusFrameToT`, `PetFrame`, `PartyMemberFrame1-4`, `Boss1TargetFrame`-`Boss5TargetFrame`, `ArenaEnemyFrame1-5`, `CastingBarFrame`, `TargetFrameSpellBar`, `FocusFrameSpellBar`, `PetCastingBarFrame`, `PaladinPowerBar`, `MonkHarmonyBar`, `WarlockPowerFrame` (`ShardBarFrame`, `BurningEmbersBarFrame`, `DemonicFuryBarFrame`), `EclipseBarFrame`, `PriestBarFrame`, `RuneFrame`, `PlayerFrameAlternateManaBar`, `TotemFrame`, `ComboFrame`.

Behaviour per state the stock frames already handle (vehicle, dead/ghost, offline, PvP, raid target icon, leader/master looter, threat glow, rest/combat status): keep Blizzard's logic; the skin only supplies art and positions for each state.

### Text

Health/power text uses Blizzard's status-text font strings, restyled; v1 default format "current / max" with short numbers (e.g. 245.3k). Format is a stored rule, ready for options.

### Castbars

Player, target, focus and pet castbars restyled to the Dragonflight castbar art; icon, timer and shield (uninterruptible) states. No party castbars in v1 (BBF tweak, next phase).

### Auras

Target and focus aura icons restyled (border, size, spacing, cooldown text off by default). No filtering/enlarging in v1.

## Testing

- Offline: engine logic (value resolution, combat queue, variant selection, re-apply on hook, profile change) against `tests/wow_stub.lua`, grown with stub frames shaped like the verified Blizzard ones.
- In game, per frame: login, `/reload`, enter/leave combat, enter a vehicle, target normal/elite/rare/boss, join a party, arena (or skirmish), boss encounter (`Boss1TargetFrame` shows), each class resource on a character of that class where possible; `/console taintLog 1` and check `Logs\taint.log` stays free of BetterMoPFrames entries.

## Left to the builder

- Exact crops, anchors and default positions (use DragonUI's on-screen result as the visual target, not its code).
- How to hide each stock region without taint.
- Module file split within `UnitFrames/`, test layout, number formatting details.

## Next phase (not this design)

Options window with profile and import/export screens; then BBF tweaks as data on this engine; then a mover/edit mode.
