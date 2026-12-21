# Action bars phase 1 (bars and layout) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Blizzard's action bars re-anchored into a retail stack that closes gaps, with
retail main-bar art, restyled XP/reputation bars, page arrows, the micro menu and bags
moved to the bottom right, and every bar placed in `/bmf edit`.

**Architecture:** Bars are skins in the existing `ns.UF` engine, which already handles
placement, overrides, the combat queue and the editor. The engine gains three fields:
- `layout`, which lays out a group's members in a grid;
- `stack`, which anchors a group's lead to the first visible bar below it;
- `span`, which gives an editor box a first and last frame when they are not instances.

A module switch gates all bar skins.

**Tech Stack:** Lua 5.1, WoW 5.4.8 FrameXML (build 18414), offline tests in `tests/`.

**Spec:** `docs/superpowers/specs/2026-12-21-action-bars-design.md` (phase 1 only).

## Global Constraints

- **API:** 5.4.8 only. Every Blizzard name a skin touches goes into
  `UnitFrames/Names.lua`, and the probe must report it before it is used. Every global
  read must be in `tools/api548.txt`, with its source noted.
- **Moving bars:** all placement goes through the engine (`ns.Secure`), so in combat it
  waits for `PLAYER_REGEN_ENABLED`. Hooks are `hooksecurefunc` / `HookScript` only.
- **Saved data:**
  - Profiles store only changed values.
  - Overrides live in the `UnitFrames` overrides table under these skin keys:
    `mainbar`, `bottomleft`, `bottomright`, `right`, `right2`, `petbar`,
    `stancebar`, `xpbar`, `repbar`, `micromenu`, `bags` (`buttons` and `gcd`
    are reserved for phase 2).
- **Art:** Blizzard's retail art, via `tools/media_manifest.txt`, credited in
  `Media/NOTICE.md`. DragonflightUI first, then DragonUI's `Textures/ActionBars`.
  DragonUI's atlas coordinates (`reference/DragonUI/DragonUI/utils/atlas.lua`) may be
  copied, with credit.
- **Things that stay Blizzard's:** which bars are shown (Interface > ActionBars),
  paging, and the vehicle, override and extra bars.
- **Defaults** (from DragonUI's `database.lua`): spacing 7, bar scale 0.9, main bar 12
  columns in one row, Right / Right 2 one column.
- **Checks:** `lua tests\run_tests.lua`, `lua tools\apilint.lua` and
  `node tools\comment_budget.mjs` must be green before each commit. Each task ends
  with the owner's in-game check where it says so.

## Review Focus

1. **A bar shown or hidden in combat** (a vehicle, a stance change, the Interface
   checkbox). The re-stack waits for combat to end, and no protected call happens in
   combat. Test: `restack_in_combat_waits` (Task 3).
2. **Imported layout values out of range** (`columns` 0 or 99, `spacing` -5). These
   fall back to the default. Test: `bad_layout_values_fall_back` (Task 2).
3. **Changing the main bar away from one row of 12.** The background and gryphons hide
   instead of floating beside a grid. Test: `art_hides_unless_one_row_of_twelve`
   (Task 5).
4. **A profile switch with bars moved out of the stack.** Bars rejoin or leave the
   stack to match the new profile. Test: `profile_switch_restacks` (Task 3).
5. **The module turned off, or Bartender4 / Dominos / ElvUI loaded.** No bar skin is
   applied, and nothing is moved. Test: `bar_skins_skip_when_module_off` (Task 7).

---

### Task 1: Names, API proof and art (one client restart)

**Files:**
- Modify: `UnitFrames/Names.lua`, `tools/api548.txt`, `tools/media_manifest.txt`, `Media/NOTICE.md`
- Test: `tests/test_skins.lua` (existing media checks cover the new art)

**Interfaces:**
- Produces: probed names for every frame later tasks touch, and art under
  `Media/ActionBars/`.

- [ ] **Step 1: Add the names to `Names.lua`.**
  - Bar frames: `MainMenuBar`, `MainMenuBarArtFrame`, `MultiBarBottomLeft`,
    `MultiBarBottomRight`, `MultiBarRight`, `MultiBarLeft`, `PetActionBarFrame`,
    `StanceBarFrame`.
  - Buttons: `each("ActionButton%d", 12)`, the four `MultiBar*Button%d` x12,
    `each("PetActionButton%d", 10)`, `each("StanceButton%d", 10)`.
  - Stock art to hide: `MainMenuBarTexture0..3`, `MainMenuBarLeftEndCap`,
    `MainMenuBarRightEndCap`, `MainMenuMaxLevelBar0..3`, `MainMenuXPBarTexture0..3`,
    `ReputationWatchBarTexture0..3`, `ReputationXPBarTexture0..3`, `StanceBarLeft`,
    `StanceBarMiddle`, `StanceBarRight`, `SlidingActionBarTexture0..1`.
  - Bars and arrows: `MainMenuExpBar`, `ReputationWatchBar`, `MainMenuBarMaxLevelBar`,
    `ActionBarUpButton`, `ActionBarDownButton`, `MainMenuBarPageNumber`.
  - Micro menu and bags: every 5.4.8 micro button (`CharacterMicroButton`,
    `SpellbookMicroButton`, `TalentMicroButton`, `AchievementMicroButton`,
    `QuestLogMicroButton`, `GuildMicroButton`, `PVPMicroButton`, `LFDMicroButton`,
    `CompanionsMicroButton`, `EJMicroButton`, `StoreMicroButton`, `MainMenuMicroButton`,
    `HelpMicroButton`), `MainMenuBarBackpackButton`, `CharacterBag0Slot`..`3Slot`.
  - api list: `UIParent_ManageFramePositions`, `MultiActionBar_Update`,
    `MainMenuBar_UpdateExperienceBars`, `ReputationWatchBar_Update`,
    `MoveMicroButtons`, `UpdateMicroButtons`, `UnitHasVehicleUI`, `C_PetBattles`,
    `GetNumShapeshiftForms`, `IsAddOnLoaded`.
- [ ] **Step 2: Art.**
  - Add manifest lines for DragonUI's `ActionBars\uiactionbar2x_` (main bar
    background, gryphons, page arrows) and `ActionBars\uiactionbar2x_forever`
    (wyverns).
  - Add DragonflightUI's `uiactionbar2x` and the `XP` bar art if listed there.
  - Run `node tools/fetch_media.mjs`, then credit the files in `Media/NOTICE.md`.
- [ ] **Step 3: Run the checks.** Expected: all green, and `test_skins` finds every
  manifest file.
- [ ] **Step 4: Commit** "Action bars: names, API list, art".
- [ ] **Step 5: Owner check:** a full client restart, then log in.
  - Read `probe` from SavedVariables. Expected: `missing = {}`.
  - Any missing name is dropped from later tasks and recorded with a ledger
    `Ruling:`.
  - Add the api names to `api548.txt` only once the probe has found them, with the
    note "probe 2026-12-21".

### Task 2: Grid layout in the engine

**Files:**
- Modify: `UnitFrames/Engine.lua` (place / member points, `saneValue`), `UnitFrames/Settings.lua`
- Test: `tests/test_engine.lua`

**Interfaces:**
- Produces:
  - Skin field `layout = true`. The skin's defaults then carry
    `layout = { columns = N, spacing = S }`.
  - Member points are computed. Member *i* > 1 goes to `LEFT` → `RIGHT` of member
    *i−1*, offset `(spacing, 0)`, except when `(i−1) % columns == 0`. Then it goes
    to `TOP` → `BOTTOM` of member *i−columns*, offset `(0, −spacing)`.
  - Member 1 keeps `groupPoint` (or `stack`, from Task 3).
  - `Settings:RegisterLayout(skinKey, maxColumns)` adds the entries `layout.columns`
    (slider 1..maxColumns, step 1) and `layout.spacing` (slider 0..10, step 1), both
    in group `position`, scope `place`.
  - `saneValue` rejects `layout.columns` outside 1..12 and `layout.spacing` outside
    0..10.

- [ ] **Step 1: Write the failing tests** in `tests/test_engine.lua`, with a 12-instance skin `bar`, `layout = true`,
  defaults `{ columns = 6, spacing = 7 }`:
  - `grid_row_wraps`:
    - member 2's point is `{ "LEFT", Button1, "RIGHT", 7, 0 }`;
    - member 7's point is `{ "TOP", Button1, "BOTTOM", 0, -7 }`;
    - member 8 is `LEFT` of member 7.
  - `grid_follows_settings`: `UF:Set("bar", "layout.columns", 12, "place")` puts
    member 7 to the `RIGHT` of member 6, and saves only `bar.layout.columns`.
  - `bad_layout_values_fall_back`: overrides `columns = 0`, `columns = 99` and
    `spacing = -5` all read back as the defaults.
- [ ] **Step 2: Run** `lua tests\run_tests.lua test_engine`. Expected: the three tests
  FAIL.
- [ ] **Step 3: Implement** in `Engine.lua`. Member points come from the layout when
  `skin.layout` is set, ignoring `point` for members > 1. Add `RegisterLayout` to
  `Settings.lua`.
- [ ] **Step 4: Run the full checks.** Expected: green.
- [ ] **Step 5: Commit** "Engine: grid layout for groups".

### Task 3: Stack anchoring that closes gaps

**Files:**
- Modify: `UnitFrames/Engine.lua`
- Test: `tests/test_engine.lua`

**Interfaces:**
- Consumes: Task 2's layout (member 1 is the lead).
- Produces:
  - Skin field `stack = { on = { skinKey, ... }, point = { p, rp, x, y } }`.
  - When the player has no `groupPoint` override, the lead is anchored with
    `point[1]` to `point[2]` of the lead frame of the first skin in `on` whose lead
    is shown, offset `point[3], point[4]`. If none is shown, it uses the skin's
    default `groupPoint`.
  - `UF:Restack()` re-places every stacked skin, through `ns.Secure` for protected
    frames.
  - Called on `HookScript("OnShow"/"OnHide")` of each stacked skin's
    `stack.watch` frame (the bar frame, e.g. `MultiBarBottomLeft`), after
    `MultiActionBar_Update`, and in `OnProfileChanged`.
  - Dragging a stacked bar saves a `groupPoint` (it leaves the stack).
    `ResetPosition` clears it (it rejoins).

- [ ] **Step 1: Write the failing tests:**
  - **Setup:** three group skins `low`, `mid` and `top`.
    - `mid.stack = { on = { "low" } }`, `top.stack = { on = { "mid", "low" } }`.
    - `point = { "BOTTOMLEFT", "TOPLEFT", 0, 4 }`.
    - The watch frames are the members' parents.
  - `stack_anchors_to_bar_below`: `top`'s lead is anchored to `mid`'s lead.
  - `stack_closes_gap_when_bar_hidden`: hiding `mid`'s watch frame re-anchors `top`'s
    lead to `low`'s lead; showing it again restores the anchor to `mid`.
  - `dragged_bar_leaves_stack`: `UF:Set("mid", "groupPoint", {...}, "place")`, then
    hiding `low`, leaves `mid` at its saved point.
  - `reset_rejoins_stack`: after `UF:ResetPosition("mid")`, `mid` is anchored to
    `low`.
  - `restack_in_combat_waits`: with `world.inCombat = true`, hiding `mid` makes no
    SetPoint call (the stub raises on protected calls). After `PLAYER_REGEN_ENABLED`,
    `top` is on `low`.
  - `profile_switch_restacks`: profile A has `mid` dragged out of the stack and
    profile B has no overrides. `ns:SetProfile("B")` puts `mid` back on `low`.
- [ ] **Step 2: Run** the test file. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** `stack` in `placeGroupLead`, plus `UF:Restack` and its
  triggers.
- [ ] **Step 4: Run the full checks.** Expected: green.
- [ ] **Step 5: Commit** "Engine: stacked bars close gaps".

### Task 4: Bar skins and the retail stack

**Files:**
- Create: `ActionBars/Bars.lua` (TOC: after `UnitFrames\Skins\Castbars.lua`)
- Modify: `BetterMoPFrames.toc`, `tests/run_tests.lua` (TESTS list)
- Test: `tests/test_actionbars.lua` (new)

**Interfaces:**
- Consumes: `layout` (Task 2), `stack` (Task 3), `RegisterMovable(skin, "group", label)`.
- Produces:
  - **Bar skins** (key, instances, label):
    - `mainbar`: `ActionButton%d` x12, "Main bar";
    - `bottomleft`: `MultiBarBottomLeftButton%d` x12, "Bottom left bar";
    - `bottomright`: `MultiBarBottomRightButton%d` x12, "Bottom right bar";
    - `right`: `MultiBarRightButton%d` x12, "Right bar";
    - `right2`: `MultiBarLeftButton%d` x12, "Right bar 2";
    - `petbar`: `PetActionButton%d` x10, "Pet bar";
    - `stancebar`: `StanceButton%d` x10, "Stance bar".
  - **Each bar skin:** `layout = true`, scale 0.9, spacing 7, `pinned = true`, and
    `RegisterVisibility(key, {})` (gives Fade out of combat).
  - **Stack defaults:**
    - `mainbar` `groupPoint = { "BOTTOM", "UIParent", "BOTTOM", -230, 22 }` (left edge
      of a centred 12-button row; the builder tunes x so the row is centred at scale
      0.9).
    - `bottomleft.stack.on = { "mainbar" }`,
      `bottomright.stack.on = { "bottomleft", "mainbar" }`.
    - `petbar` and `stancebar`: `stack.on = { "bottomright", "bottomleft", "mainbar" }`.
      Stance is the first in its row; pet goes to its right when both show. The
      builder decides, and records a ruling.
    - `right`: `groupPoint = { "RIGHT", "UIParent", "RIGHT", -5, 0 }`, 1 column.
      `right2.stack.on = { "right" }`, with `point = { "TOPRIGHT", "TOPLEFT", -5, 0 }`.
  - Each stacked skin's `stack.watch` is its Blizzard bar frame (`MultiBarBottomLeft`
    ...).

- [ ] **Step 1: Write the failing tests.** `test_actionbars.lua` builds stub frames
  for every name the skins use:
  - `bars_registered_as_groups`: all 7 keys are in `Settings:Keys()` with kind
    `group`, and each has `layout.columns` and `layout.spacing` entries.
  - `default_stack`:
    - after login, `MultiBarBottomLeftButton1` is anchored to `ActionButton1` and
      `MultiBarBottomRightButton1` to `MultiBarBottomLeftButton1`;
    - hiding `MultiBarBottomLeft` re-anchors Bottom Right to `ActionButton1`.
  - `main_bar_drag_carries_stack`: `UF:Set("mainbar", "groupPoint", {...}, "place")`
    leaves Bottom Left anchored to `ActionButton1`.
  - `only_changes_saved`: after login, the `overrides` table is empty.
- [ ] **Step 2: Run** `lua tests\run_tests.lua test_actionbars`. Expected: FAIL (no
  file / no skins).
- [ ] **Step 3: Implement** `ActionBars/Bars.lua` with the skins above, and register
  the test file.
- [ ] **Step 4: Run the full checks.** Expected: green.
- [ ] **Step 5: Commit** "Action bars: bar skins in the retail stack".

### Task 5: Main bar art, page arrows, XP and reputation bars

**Files:**
- Create: `ActionBars/MainBarArt.lua`
- Modify: `BetterMoPFrames.toc`
- Test: `tests/test_actionbars.lua`

**Interfaces:**
- Consumes: `mainbar` (Task 4), art from Task 1.
- Produces:
  - **Skin `mainbarart`** on `MainMenuBarArtFrame`, not movable:
    - `hide` the stock textures listed in Task 1;
    - `pieces` for the background and the left/right end caps, anchored to
      `ActionButton1` / `ActionButton12`;
    - `regions` moving `ActionBarUpButton`, `ActionBarDownButton` and
      `MainMenuBarPageNumber` to the right of `ActionButton12`.
  - Setting `options.endCaps` = `"gryphon"` (default), `"wyvern"` or `"none"`, as a
    select row on the `mainbar` page, label "End caps".
  - Variants with `select(frame)`:
    - returns `"none"` unless `mainbar` has `layout.columns == 12`;
    - otherwise returns the end-caps setting;
    - the background piece hides in `"off"` (not one row of 12).
  - **Skins `xpbar`** (`MainMenuExpBar`) and **`repbar`** (`ReputationWatchBar`):
    - movable `"attached"`, `size` 12 buttons wide;
    - `xpbar` point `{ "TOPLEFT", "ActionButton1", "BOTTOMLEFT", 0, -4 }`, and
      `repbar.stack.on = { "xpbar" }` (so it sits under the main bar when XP is
      hidden at max level);
    - `placeHooks = { "MainMenuBar_UpdateExperienceBars", "ReputationWatchBar_Update" }`;
    - the retail bar texture from Task 1's art.

- [ ] **Step 1: Write the failing tests:**
  - `art_follows_end_caps_setting`: setting `"wyvern"` sets the left cap texture to
    the wyvern file; `"none"` hides both caps.
  - `art_hides_unless_one_row_of_twelve`: `mainbar.layout.columns = 6` hides the caps
    and the background; 12 shows them again.
  - `xp_and_rep_under_main_bar`:
    - `MainMenuExpBar` is anchored to `ActionButton1`;
    - with `MainMenuExpBar` hidden, `ReputationWatchBar` is anchored to
      `ActionButton1` (stack fallback).
  - `page_arrows_follow_main_bar`: `ActionBarUpButton` is anchored to `ActionButton12`.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks.** Expected: green.
- [ ] **Step 5: Commit** "Action bars: main bar art, page arrows, XP and reputation".

### Task 6: Micro menu and bags to the bottom right

**Files:**
- Create: `ActionBars/MicroBags.lua`
- Modify: `UnitFrames/Engine.lua` (`UF:Frames` honours `span`), `Options/Editor.lua` (box uses `span`)
- Test: `tests/test_actionbars.lua`, `tests/test_editor.lua`

**Interfaces:**
- Produces:
  - Skin field `span = { "FirstName", "LastName" }`. `UF:Frames(key)` returns those
    two frames for a skin with `span`, so the editor box covers the whole row.
  - **Skin `micromenu`:** `frame = "CharacterMicroButton"`, movable `"screen"`,
    label "Micro menu", default point `{ "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT",
    -10, 4 }` adjusted so the row's right edge sits 10 px from the screen edge (the
    builder computes it from the button count), `span = { "CharacterMicroButton",
    "HelpMicroButton" }`.
    - `placeHooks = { "MoveMicroButtons", "UpdateMicroButtons" }`.
    - Re-placing is skipped while `UnitHasVehicleUI("player")` or
      `C_PetBattles.IsInBattle()`, so Blizzard keeps its temporary spot.
  - **Skin `bags`:** `frame = "MainMenuBarBackpackButton"`, movable `"screen"`, label
    "Bags", default above the micro menu,
    `span = { "MainMenuBarBackpackButton", "CharacterBag3Slot" }`.

- [ ] **Step 1: Write the failing tests:**
  - `micro_menu_bottom_right`: after login, `CharacterMicroButton` has a
    `BOTTOMRIGHT`-relative point on `UIParent`.
  - `micro_menu_left_alone_in_vehicle`: with `UnitHasVehicleUI` returning true, a
    `MoveMicroButtons` call leaves Blizzard's point.
  - `span_box_covers_row` (test_editor): the micromenu box's TOPLEFT is on
    `CharacterMicroButton` and its BOTTOMRIGHT is on `HelpMicroButton`.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks.** Expected: green.
- [ ] **Step 5: Commit** "Action bars: micro menu and bags moved bottom right".

### Task 7: Module switch, other bar addons, editor previews

**Files:**
- Create: `ActionBars/Module.lua` (TOC: before `ActionBars\Bars.lua`)
- Modify: `UnitFrames/Engine.lua` (skip skins whose `module` is off), `Options/Window.lua` (General page row), `Options/Previews.lua` (pet and stance slots), `Options/Editor.lua` (boxes only for shown bars, manager note)
- Test: `tests/test_actionbars.lua`, `tests/test_editor.lua`

**Interfaces:**
- Produces:
  - `ns.ActionBars = ns:NewModule("ActionBars", { enabled = true })`.
  - `ns.ActionBars:Active()` is true when `db.enabled` is set and none of
    `Bartender4`, `Dominos` or `ElvUI` is loaded (`IsAddOnLoaded`).
  - `ns.ActionBars:Blocker()` returns the name of the addon that blocks it, or nil.
  - Each bar skin carries `module = "ActionBars"`. `UF:Apply` skips the skin when
    `ns.ActionBars:Active()` is false.
  - The General page gets a check "Action bars (needs /reload)", plus a red line
    naming the blocker if there is one.
  - **Previews:** a pet slot shows `PetActionBarFrame` when `not UnitExists("pet")`.
    A stance slot shows `StanceBarFrame` when `GetNumShapeshiftForms() == 0`. Both
    are restored on close.
  - **Editor:** a bar skin gets a box only if its watch frame (or lead) is shown
    after previews. The manager shows "Bars turned off in Interface > ActionBars
    have no box."

- [ ] **Step 1: Write the failing tests:**
  - `bar_skins_skip_when_module_off`: with `enabled = false`, `ActionButton1` keeps its
    stub point after login.
  - `bartender_blocks_module`: with `IsAddOnLoaded("Bartender4")` true, the skins are
    skipped and `Blocker()` returns `"Bartender4"`.
  - `pet_and_stance_previewed` (test_editor): with no pet and no forms, opening the
    editor shows `PetActionBarFrame` and `StanceBarFrame`, and closing hides them.
  - `hidden_bar_has_no_box` (test_editor): with `MultiBarRight` hidden, `boxes.right`
    is nil or hidden.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks.** Expected: green.
- [ ] **Step 5: Commit** "Action bars: module switch, blockers, editor previews".
- [ ] **Step 6: Owner check:** `/reload`.
  - The bars sit in the retail stack.
  - Turning off Bottom Left in Interface > ActionBars closes the gap.
  - Every bar drags in `/bmf edit`.
  - Shift+wheel paging and stance swaps work.
  - Get on a vehicle and off again.
  - Summon and dismiss a pet.
  - The micro menu and bags sit at the bottom right.
  - No taint message after a fight.

### Task 8: Docs

**Files:**
- Modify: `CLAUDE.md` (Architecture bullet for `ActionBars/` and the `layout` /
  `stack` / `span` / `module` skin fields), the `UnitFrames/Names.lua` header (probe
  count), `Media/NOTICE.md`

- [ ] **Step 1: Update the docs.** Run the full checks. Expected: green.
- [ ] **Step 2: Commit** "Docs: action bars phase 1".
