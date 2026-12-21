# Unit Frames Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Restyle Blizzard's 5.4.8 unit frames (player, target, focus, ToT, focus-target, pet, party, boss, arena, class resources, castbars, target/focus auras) to the Dragonflight look through a data-driven skin engine.

**Architecture:** Each frame group is a skin table (data). One engine applies skins to Blizzard's frames, re-applies after Blizzard hooks fire, routes secure changes through a combat queue, and resolves every visual value as profile override → code default. Blizzard frame/function names live only as strings in one registry, verified in game by a probe.

**Tech Stack:** Lua 5.1 (WoW 5.4.8), offline tests via `tests/run_tests.lua`, Node for the media fetch script.

**Spec:** `docs/superpowers/specs/2026-12-21-unit-frames-design.md`

## Global Constraints

- 5.4.8 build 18414 API only; every new global read goes through `tools/api548.txt` after verification (CLAUDE.md "5.4.8 API discipline").
- Blizzard frames, regions and functions are referenced **only** by string names from `UnitFrames/Names.lua`, resolved with `_G[name]`; a test enforces that every name a skin uses is in the registry, and the registry holds only names the probe confirmed.
- Secure changes (`SetPoint`, `ClearAllPoints`, `SetScale`, `SetSize`, `Show`, `Hide`, `SetParent`, `SetMovable`, `SetUserPlaced` on Blizzard unit frames) only through `ns.Secure:Run`. Texture/texcoord/colour/font changes on our own regions may run any time.
- Blizzard functions are only hooked with `hooksecurefunc`, never replaced.
- Texture paths use backslashes; skins reference media relative to `Media\` via `ns.UF.Media(rel)`.
- Profiles store only changed values: `mod.db.overrides["<skinKey>.<dotted.path>"] = value`. Skin defaults stay in code.
- Our positions always win: restyled frames get `SetMovable(false)` and `SetUserPlaced(false)`; Blizzard lock/reset functions re-trigger placement.
- Art copied only from DragonflightUI (fallback DragonUI), Blizzard art only, credited per file in `Media/NOTICE.md`. MoP class resources keep 5.4.8 art.
- Comment budget: max 2 consecutive comment lines.
- Every task ends with `lua tests\run_tests.lua`, `lua tools\apilint.lua`, `node tools\comment_budget.mjs` all clean.

## Review Focus

- Combat starts between a profile/override change and its placement → placement applies once on `PLAYER_REGEN_ENABLED`, no "action blocked". Test: `test_securequeue.queued_until_regen_latest_wins` (Task 2).
- Blizzard resets the art (vehicle enter/exit, target classification change, party member update) → our pieces come back. Test: `test_engine.reapplies_after_hook` (Task 3).
- Arena frames load on demand, before or after us → skinned either way. Test: `test_engine.load_on_demand_before_and_after` (Task 3).
- Imported/old override has the wrong type (string where a number is expected) → default is used, nothing errors. Test: `test_engine.bad_override_type_falls_back` (Task 3).
- Player uses Blizzard "Unlock Frame"/"Reset Position" → frame returns to our position. Test: `test_engine.lock_hooks_replace_frame` (Task 3).

---

## File structure

| File | Responsibility |
|---|---|
| `UnitFrames/Names.lua` | `ns.Names = { frames = {...}, functions = {...}, methods = {...}, addons = {...} }`, verified Blizzard names |
| `Dev/Probe.lua` | At `PLAYER_LOGIN`, records which registry names exist into `BetterMoPFramesDB.probe` |
| `Core/SecureQueue.lua` | `ns.Secure` combat-safe runner |
| `UnitFrames/Engine.lua` | `ns.UF` module: skin registry, value resolution, apply/re-apply, hooks, placement, load-on-demand |
| `UnitFrames/Text.lua` | `ns.UF.FormatShort`, status-text rule |
| `UnitFrames/Skins/<Name>.lua` | One skin group per file: Player, TargetFocus, Small (ToT, focus-target, pet), Party, BossArena, ClassResources, Castbars, Auras |
| `Media/**`, `Media/NOTICE.md` | Copied art + per-file credit |
| `tools/media_manifest.txt`, `tools/fetch_media.mjs` | Reproducible art copy from a DragonflightUI checkout |
| `tests/test_securequeue.lua`, `tests/test_engine.lua`, `tests/test_text.lua`, `tests/test_skins.lua` | Offline tests |

TOC order after `Core\Profiles.lua`: `Core\SecureQueue.lua`, `UnitFrames\Names.lua`, `Dev\Probe.lua`, `UnitFrames\Engine.lua`, `UnitFrames\Text.lua`, then `UnitFrames\Skins\*.lua` in the order of the tasks.

---

### Task 1: Name registry and in-game probe

**Files:**
- Create: `UnitFrames/Names.lua`, `Dev/Probe.lua`, `tests/test_probe.lua`
- Modify: `BetterMoPFrames.toc`, `tests/run_tests.lua` (TESTS), `tests/wow_stub.lua`, `tools/api548.txt`

**Interfaces:**
- Produces: `ns.Names.frames` (array of global frame/region names, `%d` allowed with `ns.Names.instances[pattern] = n`), `ns.Names.functions` (Blizzard function names to hook), `ns.Names.methods` (`{ object = "PlayerFrame", method = "SetUserPlaced" }` pairs), `ns.Names.addons = { "Blizzard_ArenaUI" }`; `ns.Names:Expand()` → flat array of concrete names; `BetterMoPFramesDB.probe = { at = time(), missing = { name, ... }, present = n }`.

Registry contents: every frame in the spec's "Expected Blizzard frames" list, their health/mana bars, name/level/status font strings and the stock border/background textures each skin will hide; functions `PlayerFrame_ToVehicleArt`, `PlayerFrame_ToPlayerArt`, `PlayerFrame_UpdateStatus`, `PlayerFrame_SetLocked`, `PlayerFrame_ResetUserPlacedPosition`, `TargetFrame_CheckClassification`, `TargetFrame_Update`, `TargetFrame_UpdateAuras`, `TargetFrame_SetLocked`, `TargetFrame_ResetUserPlacedPosition`, `UnitFrame_Update`, `PartyMemberFrame_UpdateMember`, `PetFrame_Update`, `CastingBarFrame_OnEvent`, `LoadAddOn`. The builder adds any further name a later task needs here first, and re-runs the probe.

- [ ] **Step 1: Write failing tests** `test_probe.expands_patterns` (`"PartyMemberFrame%d"` with 4 instances → 4 names) and `test_probe.records_missing` (stub world without `Boss3TargetFrame`; fire `PLAYER_LOGIN`; `BetterMoPFramesDB.probe.missing` contains it, `present` counts the rest; a missing method on an existing object is recorded as `"Object:Method"`).
- [ ] **Step 2: Run** `lua tests\run_tests.lua test_probe` → FAIL (module missing).
- [ ] **Step 3: Implement** `Names.lua` and `Dev/Probe.lua`. Probe calls `LoadAddOn` for each `ns.Names.addons` entry before checking (arena frames are load-on-demand). Add `time`, `LoadAddOn` to the allowlist only after confirming them in the client binary (`grep -c -a -w LoadAddOn ..\..\..\Wow-64-rebuffed.exe`), with the source comment. Stub: `G.LoadAddOn`, `G.time`.
- [ ] **Step 4: Run** all three checks → clean.
- [ ] **Step 5: In-game run (owner).** Ask the owner (AskUserQuestion) to log in once and `/reload`. Then read `..\..\WTF\Account\*\SavedVariables\BetterMoPFrames.lua`; every missing name is removed from the registry or corrected (re-probe until `missing` is empty). Record the probe date in a comment at the top of `Names.lua`.
- [ ] **Step 6: Commit** `git commit -m "Add Blizzard name registry and in-game probe"`.

### Task 2: Secure change queue

**Files:** Create `Core/SecureQueue.lua`, `tests/test_securequeue.lua`; modify TOC, TESTS.

**Interfaces:**
- Produces: `ns.Secure:Run(key: string, fn: function) -> boolean ran` (runs now out of combat; in combat stores `fn` under `key`, latest wins, returns false); `ns.Secure:Pending() -> number`. Queue flushes on `PLAYER_REGEN_ENABLED` in first-queued order; a flush that hits combat again (fn errors are caught with `geterrorhandler()`) leaves nothing behind.

- [ ] **Step 1: Failing tests:** `runs_now_out_of_combat`; `queued_until_regen_latest_wins` (combat, `Run("a", f1)`, `Run("a", f2)`, `Run("b", g)`; nothing ran; fire regen → `f2` then `g` ran once, `f1` never, `Pending() == 0`); `error_in_one_does_not_block_others`.
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** all checks → clean.
- [ ] **Step 5: Commit** `"Add combat-safe queue for secure frame changes"`.

### Task 3: Skin engine

**Files:** Create `UnitFrames/Engine.lua`, `tests/test_engine.lua`; modify TOC, TESTS, `tests/wow_stub.lua`.

**Interfaces:**
- Consumes: `ns.Secure:Run`, `ns.Names`, `ns:NewModule`, `mod.db`.
- Produces:
  - `ns.UF` = `ns:NewModule("UnitFrames", { overrides = {} })`.
  - Skin table: `{ key, frame = "Name" | instances = { pattern = "PartyMemberFrame%d", count = 4 }, loadOnDemand = "Blizzard_ArenaUI"?, hooks = { "FuncName", ... }, hide = { "RegionName", ... }, select = function(frame) -> stateKey?, defaults = { scale, point = { p, rel, rp, x, y }, pieces = { [key] = { layer, sublevel?, texture, texcoord = {l,r,t,b}, size = {w,h}, point = {p, rel, rp, x, y} } }, bars = { [regionName] = { texture, size, point } }, texts = { [regionName] = { font = {path,size,flags}?, point, format? } }, variants = { [stateKey] = { pieces = { [key] = partial } } } } }`. In names, `$i` is replaced by the instance index and `$parent` in a `point.rel` means the skinned frame.
  - `ns.UF:RegisterSkin(skin)` (errors on duplicate key, or on any frame/region/function name not in `ns.Names:Expand()`), `ns.UF:Get(skinKey, path) -> value`, `ns.UF:Set(skinKey, path, value)` (stores only if ≠ default, clears otherwise, then re-applies that skin), `ns.UF:Apply(skinKey)`, `ns.UF:ApplyAll()`, `ns.UF.Media(rel) -> "Interface\\AddOns\\BetterMoPFrames\\Media\\" .. rel`.
  - Lifecycle: `OnEnable` → `ApplyAll`; `OnProfileChanged` → `ApplyAll`; `ADDON_LOADED` for a skin's `loadOnDemand` → `Apply` that skin.
  - Placement (`scale`, `point`, `SetMovable(false)`, `SetUserPlaced(false)`) always via `ns.Secure:Run("place:" .. key .. instance, ...)`; pieces/bars/texts/hide applied directly. Hooks installed once per function name; `PlayerFrame_SetLocked`, `TargetFrame_SetLocked` and `*_ResetUserPlacedPosition` hooks re-run placement.
  - `Get` returns the default when the override's type differs from the default's.

- [ ] **Step 1: Failing tests** (stub frames get `SetPoint`, `ClearAllPoints`, `GetPoint`, `SetScale`, `GetScale`, `SetMovable`, `SetUserPlaced`, `CreateTexture`, `SetTexture`, `SetTexCoord`, `SetSize`, `SetAlpha`, `Show`, `Hide`, `IsShown`, `SetDrawLayer`, `SetStatusBarTexture`, `SetFont`; `G.hooksecurefunc` stores and chains): `get_set_overrides` (Set to default clears the key; Set to other stores `"player.scale"`), `bad_override_type_falls_back`, `apply_builds_pieces_once` (two `Apply` calls → one texture per piece, texcoord/size/point as given, path built by `Media`), `variant_pieces_override_base` (`select` returns `"elite"` → elite texture used; returns nil → base), `reapplies_after_hook` (call the stub Blizzard function → piece texture restored after a test resets it), `placement_deferred_in_combat`, `lock_hooks_replace_frame`, `instances_expand` (`PartyMemberFrame%d`, count 4 → 4 frames skinned, `$i` in region names), `load_on_demand_before_and_after`, `profile_change_reapplies` (override in profile B used after `SetProfile("B")`), `rejects_unregistered_names`.
- [ ] **Step 2: Run** `lua tests\run_tests.lua test_engine` → FAIL.
- [ ] **Step 3: Implement** in `UnitFrames/Engine.lua`.
- [ ] **Step 4: Run** all checks → clean.
- [ ] **Step 5: Commit** `"Add data-driven skin engine for unit frames"`.

### Task 4: Media pipeline and skin validation

**Files:** Create `tools/media_manifest.txt`, `tools/fetch_media.mjs`, `Media/NOTICE.md`, `tests/test_skins.lua`, `Media/**`; modify TESTS, `.gitattributes` (already marks `*.blp`, `*.tga` binary).

**Interfaces:**
- Produces: manifest lines `source-repo-relative-path -> Media-relative-path  # conduit`; `node tools/fetch_media.mjs` shallow-clones `https://github.com/Karl-HeinzSchneider/WoW-DragonflightUI` (and DragonUI when a line says so) into `reference/`, copies each listed file, fails on any missing source; `tests/test_skins.lua` iterates `ns.UF` registered skins.

- [ ] **Step 1: Failing tests** in `test_skins.lua`: `every_texture_is_in_media` (each piece/bar texture of every registered skin exists on disk under `Media\` and in the manifest), `no_forward_slashes`, `every_piece_has_layer_size_point`. With no skins yet these pass trivially; add a fixture skin referencing `Unitframe\UI-HUD-UnitFrame-Player-PortraitOn-Bar-Health` to see `every_texture_is_in_media` FAIL before the copy.
- [ ] **Step 2: Run** → FAIL on the fixture.
- [ ] **Step 3: Implement** the fetch script; start the manifest with DragonflightUI `Textures/Unitframe/*`, `Textures/Partyframe/*`, `Textures/Bossframe/*` and its castbar art (only files a skin will use; later tasks append lines); write `Media/NOTICE.md` (Blizzard © artwork, personal/friends use, conduit per folder). Run `node tools/fetch_media.mjs`. Remove the fixture.
- [ ] **Step 4: Run** all checks → clean.
- [ ] **Step 5: Commit** `"Add media manifest, fetch script and copied Dragonflight art"`.

### Task 5: Text formatting

**Files:** Create `UnitFrames/Text.lua`, `tests/test_text.lua`.

**Interfaces:** Produces `ns.UF.FormatShort(n: number) -> string` and `ns.UF.StatusText(cur, max, format: "short"|"none") -> string|nil`.

- [ ] **Step 1: Failing tests:** `FormatShort(999) == "999"`, `(1500) == "1.5k"`, `(245300) == "245.3k"`, `(1000000) == "1m"`, `(12345678) == "12.3m"`, `(0) == "0"`; `StatusText(245300, 500000, "short") == "245.3k / 500k"`; `StatusText(5, 10, "none") == nil`; `StatusText(0, 0, "short") == nil`.
- [ ] **Step 2–4:** run → FAIL, implement, run all checks → clean.
- [ ] **Step 5: Commit** `"Add short-number status text"`.

### Tasks 6–13: Skins

Each skin task has the same shape:
- **Files:** `UnitFrames/Skins/<Name>.lua`, names appended to `UnitFrames/Names.lua` (re-probe if new), manifest lines appended (re-run fetch), TOC line.
- **Step 1:** add the skin's key to `tests/test_skins.lua`'s `EXPECTED_SKINS` → `skins_registered` FAILs.
- **Step 2:** write the skin. Crops/anchors/defaults: match DragonflightUI's on-screen result; its Lua (MIT) may be read for numbers, never copied as code.
- **Step 3:** all checks clean (the generic skin tests cover textures, names, structure).
- **Step 4: In-game check (owner)** via AskUserQuestion with the checklist below; read `..\..\Logs\taint.log` (owner enables `/console taintLog 1` once) and confirm no `BetterMoPFrames` lines.
- **Step 5:** commit.

| Task | Skin file / keys | Must handle | In-game checklist |
|---|---|---|---|
| 6 | `Player.lua` / `player` | vehicle art (hooks ToVehicle/ToPlayerArt), status/rest/combat glow, PvP, leader icons kept | login, `/reload`, combat in/out, vehicle, rest area |
| 7 | `TargetFocus.lua` / `target`, `focus` | `select` → normal/elite/rare/rareelite/worldboss; name strip; uses `TargetFrame_CheckClassification` hook | target player, elite, rare, boss; set focus |
| 8 | `Small.lua` / `targettarget`, `focustarget`, `pet` | ToT anchors follow target/focus skins; pet vehicle swap | ToT appears; hunter/warlock pet; vehicle |
| 9 | `Party.lua` / `party` (instances 4) | `PartyMemberFrame_UpdateMember` hook; offline/dead; leaves `CompactPartyFrame` alone | party of 2–5, member offline, raid-style option on → untouched |
| 10 | `BossArena.lua` / `boss` (5), `arena` (5, loadOnDemand `Blizzard_ArenaUI`) | boss shows only in encounters; arena prep frames | a boss encounter; arena skirmish |
| 11 | `ClassResources.lua` / `classres` | re-anchors stock frames per class under the player skin (no new art); `select` by class/spec | paladin, monk, warlock (all specs), druid (eclipse, alt mana), priest shadow, DK, rogue/feral combo |
| 12 | `Castbars.lua` / `castbar`, `targetcastbar`, `focuscastbar`, `petcastbar` | icon, timer, shield (uninterruptible) state via `CastingBarFrame_OnEvent` hook | cast, channel, interrupted, uninterruptible enemy cast |
| 13 | `Auras.lua` / `targetauras`, `focusauras` | border/size/spacing; re-apply after `TargetFrame_UpdateAuras`; cooldown text off | target with many buffs/debuffs |

### Task 14: Wrap-up

- [ ] **Step 1:** Full in-game pass of every checklist row in one session; taint log clean.
- [ ] **Step 2:** Update `CLAUDE.md` Architecture with the skin engine, name registry/probe and media pipeline (one bullet each).
- [ ] **Step 3:** All checks clean; commit `"Document unit frame engine"`.
