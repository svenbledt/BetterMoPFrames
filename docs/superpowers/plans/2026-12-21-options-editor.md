# Options and Editor Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add in-game settings (text, colours, visibility, castbars, position and
scale) for every restyled frame. Show them in a bronze-styled options window with a
Profiles tab, and in a retail-style editor mode with drag boxes and preview frames.

**Architecture:** Each skin declares its settings once (`ns.Settings`). The options
window and the editor's per-frame panel both build their rows from that list, using
one widget kit (`Options/Widgets.lua`) dressed in DragonUI's ForeverUI art. Every
value goes through `UF:Get` / `UF:Set`, so profiles keep storing only changes.

**Tech Stack:** Lua 5.1 on the 5.4.8 client (Interface 50400). Offline tests via
`tests/run_tests.lua` with `tests/wow_stub.lua`. Checks are `tools/apilint.lua` and
`tools/comment_budget.mjs`.

**Spec:** `docs/superpowers/specs/2026-12-21-options-editor-design.md`

## Global Constraints

- 5.4.8 API only. Before any new global is added to `tools/api548.txt`, prove it in
  the client binary (`../../../Wow-64-rebuffed.exe`, for C functions) or with the
  in-game probe (for FrameXML functions), and note the source.
- Protected frames are never moved, shown or hidden in combat. Those changes go
  through `ns.Secure:Run`. The editor refuses to open in combat and closes when
  combat starts.
- Out-of-combat fade uses `SetAlpha`, never `Hide()`.
- Profiles store only changed values. All values go through `UF:Get` / `UF:Set`,
  with defaults in the skin's `defaults`.
- No `schemaVersion` bump. `groupPoint` is a new key; nothing existing changes meaning.
- Art: Blizzard art only, never code. The editor boxes come from DragonflightUI's
  `Textures/Editmode/*`. The controls and chrome come from DragonUI's six
  `Textures/ForeverUI/*` sheets. Credit both in `Media/NOTICE.md`. Coordinates are
  measured from the images, never copied from DragonUI's atlas tables.
- Comment budget: at most 2 consecutive comment lines.
- New TOC or media files need a full client restart. All of them land in Task 1.
- The look is shared: options window and editor panel controls come only from
  `ns.W` (`Options/Widgets.lua`).

## Review Focus

1. **A profile switch while a window or the editor is open.** Every visible control
   shows the new profile's value, and the boxes move to the new layout.
   Test: `editor_follows_profile_switch` (Task 12).
2. **Combat starting mid-drag.** The drag stops, the editor closes, and no protected
   call is made in combat. The partial position is saved and applied after combat.
   Test: `combat_during_drag_closes_and_defers` (Task 11).
3. **Imported or stale overrides for the new keys** (a `groupPoint` with a bad
   shape, an unknown text format, an unknown colour mode). These fall back to the
   default and never error on every update.
   Tests: `unknown_text_format_falls_back` (Task 3),
   `unknown_color_mode_falls_back` (Task 4), and the existing `sameShape` path for
   `groupPoint` (Task 2).
4. **Reset on a frame never moved.** "Reset this frame" is disabled and touches
   nothing. A group never moved stays where Blizzard puts it.
   Test: `reset_disabled_when_unchanged` (Task 13).
5. **Settings for frames that don't exist yet** (arena before Blizzard_ArenaUI
   loads, boss with no encounter). Rows still read and write values; applying waits
   for the frame. Test: `setting_before_frame_exists` (Task 2).

---

### Task 1: Scaffold, media and API proof (one client restart)

**Files:**
- Create (empty module shells, each `local _, ns = ...`): `UnitFrames/Settings.lua`,
  `Options/Widgets.lua`, `Options/Rows.lua`, `Options/Window.lua`,
  `Options/Editor.lua`, `Options/Previews.lua`
- Modify: `BetterMoPFrames.toc`. Add `UnitFrames\Settings.lua` after
  `UnitFrames\Text.lua`, then the five `Options\*.lua` files, in that order, after
  `UnitFrames\Auras.lua`.
- Modify: `tools/media_manifest.txt`. Add the four `dfui:Textures/Editmode/*.blp`
  files as `Editmode/<name>.blp`, and the six
  `dragonui:DragonUI/Textures/ForeverUI/*` sheets as `ForeverUI/<name>` (keep their
  extensions).
- Modify: `Media/NOTICE.md`, crediting both sources.
- Modify: `UnitFrames/Names.lua`. Add an `api` list that the probe checks:
  `InterfaceOptions_AddCategory`, `InterfaceOptionsFrame_OpenToCategory`,
  `UIDropDownMenu_Initialize`, `UIDropDownMenu_CreateInfo`,
  `UIDropDownMenu_AddButton`, `UIDropDownMenu_SetText`, `ToggleDropDownMenu`,
  `StaticPopup_Show`, `StaticPopupDialogs`, `RAID_CLASS_COLORS`,
  `FACTION_BAR_COLORS`, `UIParent_ManageFramePositions`, `PlayerFrame_SetLocked`,
  `TargetFrame_SetLocked`, `FocusFrame_SetLock`, `ChatFontNormal`,
  `GameFontNormal`, `GameFontHighlightSmall`. Add these to `methods`:
  `UIParent:SetPropagateKeyboardInput` and `UIParent:StartMoving`.
- Modify: `Dev/Probe.lua`, so it probes `ns.Names.api` the same way.
- Modify: `tools/api548.txt`, adding the C-side names proven by grepping the binary:
  `UnitClass`, `UnitReaction`, `UnitIsPlayer`, `IsInRaid`, `GetNumGroupMembers`,
  `GetCursorPosition`, `GetScreenWidth`, `GetScreenHeight`, `IsShiftKeyDown`.
  Drop any that the grep doesn't find and ledger it.
- Test: `tests/test_probe.lua`

- [ ] **Step 1: Write the failing test** `probe_checks_api_list`. It loads the
  addon with `G.InterfaceOptions_AddCategory = nil`, fires `PLAYER_LOGIN`, and
  asserts `ns.db.probe.missing` contains `"InterfaceOptions_AddCategory"`.
- [ ] **Step 2: Run it.** `lua tests\run_tests.lua test_probe` → FAIL.
- [ ] **Step 3: Implement** the shells, the TOC lines, the `api` list and the
  probe change.
- [ ] **Step 4: Fetch the art.** `node tools\fetch_media.mjs` → the ten files exist
  under `Media/Editmode` and `Media/ForeverUI`. Then run the full checks (suite,
  `lua tools\apilint.lua`, `node tools\comment_budget.mjs`) → all green.
- [ ] **Step 5: Commit** with "Options scaffold: new files, editor and ForeverUI
  art, API probe list".
- [ ] **Step 6: Ask the owner** for a **full client restart**, then a `/reload`.
  Read `probe` from SavedVariables. For each missing name, ledger a ruling: use the
  5.4.8 equivalent, or drop the feature that needed it. Add each present FrameXML
  name to `api548.txt` with the source "probe <date>".

### Task 2: Settings registry and engine fixes

**Files:**
- Modify: `UnitFrames/Settings.lua`, `UnitFrames/Engine.lua`, every skin file
  (defaults only)
- Test: `tests/test_settings.lua` (new; register it in `TESTS`) and
  `tests/test_engine.lua`

**Interfaces:**
- Produces:
  - `ns.Settings:Register(skinKey, entries)`.
    - Each entry is `{ key = <UF path>, kind = "slider"|"check"|"select", label,
      min, max, step, choices = { {value, label}, ... }, group = "position"|"text"|
      "color"|"visibility"|"castbar", scope = "look"|"place"|"both" }`.
    - It errors if `lookup(defaults, key)` is nil.
  - `ns.Settings:For(skinKey) -> entries` (in registration order).
  - `ns.Settings:Keys() -> skinKeys` (in registration order).
  - `UF:Set(skinKey, path, value, scope)`: `"look"` calls `Restyle`, `"place"`
    calls `Place`, and nil or `"both"` calls `Apply`.
  - `UF:Reset(skinKey)` clears every override with prefix `skinKey .. "."` and
    applies.
  - `UF:IsChanged(skinKey) -> boolean`.
  - `UF:Default(skinKey, path)` returns the default.
  - Skin flags for the editor:
    - `skin.movable = "screen"` for frames moved freely.
    - `"attached"` for the target/focus castbars and the classres skins: offsets
      only.
    - `"group"` for party, boss and arena: moved by `groupPoint`.
    - Absent means no box.
- `ns.Settings.PositionEntries(skinKey)`: a `scale` slider (0.5–2.0, step 0.05,
  group `position`, scope `place`). It is registered on every skin with `movable`;
  X and Y belong to the editor panel, not the rows.
- Engine rules:
  - Every skin with `movable` has `scale` and `point` defaults. Boss and arena
    `point` defaults stay **nil**, because they use `groupPoint`.
  - `groupPoint` defaults to `false`, meaning "Blizzard places the first instance".
    When `groupPoint` is a table, `place()` applies it to instance 1 only.
  - `Set` accepts a key whose default is `false`, and `sameShape` accepts a
    5-element point table for a `false` default.
- Blizzard drag off: hook `PlayerFrame_SetLocked`, `TargetFrame_SetLocked` and
  `FocusFrame_SetLock` (whichever Task 1 proved). When Blizzard unlocks, re-lock
  out of combat through `ns.Secure`.

- [ ] **Step 1: Write failing tests.**
  - `register_rejects_key_without_default`
  - `set_scope_look_does_not_place`: set with `"look"` in combat, then assert
    `ns.Secure:Pending() == 0`.
  - `reset_clears_only_that_skin`
  - `group_point_moves_first_instance_only`: instance 2 keeps its `$prev` anchor.
  - `group_point_false_leaves_blizzard_position`: no `SetPoint` on instance 1.
  - `setting_before_frame_exists`: `Set` on arena with no frames registers the
    override without error. After the frames appear and `Apply` runs, they take it.
  - `blizzard_unlock_is_relocked`
- [ ] **Step 2: Run** `lua tests\run_tests.lua test_settings test_engine` → those
  FAIL.
- [ ] **Step 3: Implement** the registry, the scope routing, Reset, IsChanged,
  groupPoint, the `movable` flags and defaults, and the lock hooks.
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Settings registry, set scopes, reset, group points,
  Blizzard drag off".

### Task 3: Text settings

**Files:**
- Modify: `UnitFrames/Text.lua`, `UnitFrames/Engine.lua` (the text and region
  `hidden` and `fontSize` fields), `UnitFrames/Settings.lua` (the helper), and the
  skin files (registration)
- Test: `tests/test_text.lua` and `tests/test_settings.lua`

**Interfaces:**
- Produces:
  - `UF.StatusText(cur, max, format) -> string|nil`. The formats:
    - `"short"` → `"5.3k / 5.3k"`
    - `"full"` → `"5300 / 5300"`
    - `"percent"` → `"100%"`
    - `"shortpercent"` → `"5.3k (100%)"`
    - `"none"` → `""`
    - any other value → the same as `"short"`
  - `ns.Settings.TextEntries(texts)`, where
    `texts = { health = <name>, power = <name>, name = <name>, level = <name> }`
    (any may be nil). It returns entries for `texts.<health>.format` and
    `texts.<power>.format` (select, with the five formats),
    `texts.<name>.hidden` and `texts.<level>.hidden` (check), and `fontSize`
    (slider 8–18, step 1, path `texts.<health>.fontSize`, applied to all four).
- `hidden` on a text or region means `SetAlpha(0)` when true and `SetAlpha(1)` when
  false. `fontSize` replaces element 2 of the `font` default.

- [ ] **Step 1: Write failing tests.**
  - `format_full`, `format_percent`, `format_shortpercent`, `format_none`
  - `unknown_text_format_falls_back`: `"bogus"` gives the `"short"` output.
  - `hidden_name_text_alpha_zero`
  - `font_size_applies`
- [ ] **Step 2: Run** `lua tests\run_tests.lua test_text test_settings` → FAIL.
- [ ] **Step 3: Implement** these, and register the text entries for player,
  target, focus, targettarget, focustarget, pet, party, boss and arena.
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Text settings: formats, hide name/level, font size".

### Task 4: Colour settings

**Files:**
- Modify: `UnitFrames/Engine.lua` (colour resolution), `UnitFrames/Settings.lua`,
  and the skin files
- Test: `tests/test_engine.lua`

**Interfaces:**
- Produces:
  - Bar default field `colorMode = "fixed"|"class"|"reaction"` (default
    `"fixed"`, which uses `color` as today).
    - `"class"` uses `RAID_CLASS_COLORS[select(2, UnitClass(unit))]` for players
      and falls back to reaction for NPCs.
    - `"reaction"` uses `FACTION_BAR_COLORS[UnitReaction(unit, "player")]`.
    - Anything unresolvable falls back to `color`.
  - Text default field `classColor = false`. When true, the name text uses the
    unit's class colour (players only).
  - `ns.Settings.ColorEntries(healthBarName, nameTextName)`.
- The unit is `frame.unit` (5.4.8 unit frames set it). The `HealthBar_OnValueChanged`
  shared hook re-resolves the colour, so Blizzard's recolouring can't undo it.

- [ ] **Step 1: Write failing tests.**
  - `class_color_mode_uses_class`: stub `UnitClass` → `"Paladin", "PALADIN"`, and
    `RAID_CLASS_COLORS.PALADIN`.
  - `reaction_mode_for_npc`
  - `unknown_color_mode_falls_back`
  - `class_colored_name`
- [ ] **Step 2: Run** → FAIL. Grow the stub with `UnitClass`, `UnitReaction`,
  `UnitIsPlayer`, `RAID_CLASS_COLORS` and `FACTION_BAR_COLORS`, using in-game
  shapes.
- [ ] **Step 3: Implement**, and register the entries on every skin that has a
  health bar.
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Colour settings: class/reaction health, class names".

### Task 5: Visibility settings

**Files:**
- Modify: `UnitFrames/Engine.lua`, `UnitFrames/Settings.lua`,
  `UnitFrames/Skins/Player.lua`, `TargetFocus.lua` and `Party.lua`
- Test: `tests/test_engine.lua`

**Interfaces:**
- Produces:
  - Region `hidden` (from Task 3), used for:
    - the PvP icons;
    - `PlayerRestIcon` together with `PlayerAttackIcon` and
      `PlayerAttackBackground` (one entry, "Hide rest/combat icons");
    - `PlayerStatusTexture` (portrait status glow).
  - `options.hideInRaid` (party, default false, scope `"place"`). When true and
    `IsInRaid()`, the party frames get `SetAlpha(0)` and their mouse is disabled
    out of combat. This is queued, and re-checked on `GROUP_ROSTER_UPDATE`.
  - `options.fadeOutOfCombat` (every movable skin, default false). Alpha is 0.35
    out of combat and 1 in combat, switched on `PLAYER_REGEN_DISABLED` and
    `PLAYER_REGEN_ENABLED`.
  - `ns.Settings.VisibilityEntries(skinKey, regionNames)`.

- [ ] **Step 1: Write failing tests.**
  - `hide_pvp_icon`
  - `hide_in_raid_waits_for_combat_end`
  - `fade_out_of_combat_switches_alpha`
  - `fade_uses_alpha_not_hide`: the frame is protected, combat is on, and no
    error is raised.
- [ ] **Step 2: Run** → FAIL. Stub `IsInRaid` and `EnableMouse`.
- [ ] **Step 3: Implement** and register the entries.
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Visibility settings: icon toggles, hide party in
  raid, out-of-combat fade".

### Task 6: Castbar settings

**Files:**
- Modify: `UnitFrames/Skins/Castbars.lua`, `UnitFrames/Settings.lua`
- Test: `tests/test_skins.lua`

**Interfaces:**
- Produces:
  - Size sliders on `size` (width 100–400, height 8–30).
  - `regions.<bar>Icon.hidden`, shown as "Show icon", with the check inverted in
    the row.
  - `options.timer` (default true): a font string piece right-aligned inside the
    bar, showing `"%.1f"` of the remaining time. It is updated by
    `bar:HookScript("OnUpdate")` from `bar.maxValue - bar.value` while casting, or
    `bar.value` while channelling, and is empty when idle.
  - For the target and focus castbars (`movable = "attached"`), sliders on the
    offsets: `point` elements 4 and 5, x −100..100 and y −100..50. The path is
    `point`; the row writes the whole 5-element point with only x and y changed.

- [ ] **Step 1: Write failing tests.**
  - `castbar_timer_counts_down`: the stub bar has `casting`, `value = 0.5` and
    `maxValue = 2`, and OnUpdate is fired, giving `"1.5"`.
  - `castbar_timer_off_hides_text`
  - `attached_offset_keeps_anchor`: setting x on the target castbar leaves
    elements 1–3 equal to the default.
- [ ] **Step 2: Run** → FAIL. Stub `HookScript`.
- [ ] **Step 3: Implement** and register the entries.
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Castbar settings: size, icon, timer, attached offset".

### Task 7: Widget kit in ForeverUI art

**Files:**
- Modify: `Options/Widgets.lua`
- Create: `tools/measure_atlas.py` (it decodes a BLP or TGA alpha map and prints
  the opaque rectangles, as was done for the rest flipbook). Run it on the six
  sheets and record the measured rectangles as `ATLAS` entries in
  `Options/Widgets.lua`.
- Test: `tests/test_widgets.lua` (new; register it in `TESTS`)

**Interfaces:**
- Produces `ns.W`:
  - `ns.W.Window(name, title, w, h) -> frame` is the bronze chrome frame. It can be
    dragged and closed with Escape (`tinsert(UISpecialFrames, name)`, if proven in
    Task 1; otherwise a close button only).
  - `ns.W.Slider(parent, label, min, max, step, onChange) -> row` has `row:SetValue(v)`
    and `row:GetValue()`, plus − / + steppers and a value box.
  - `ns.W.Check(parent, label, onChange) -> row` has `SetChecked` and `GetChecked`.
  - `ns.W.Select(parent, label, choices, onChange) -> row` has `SetValue` and
    `GetValue`, and is built on `UIDropDownMenu_*`.
  - `ns.W.Button(parent, label, onClick) -> button`.
  - `ns.W.EditBox(parent, w, h, multiline) -> editbox`.
  - `ns.W.Tabs(parent, names, onSelect) -> tabs` has `tabs:Select(i)`.
  - Every row is 32 px high. `onChange(value)` fires on user changes only, never
    from `SetValue`.

- [ ] **Step 1: Write failing tests.**
  - `slider_setvalue_does_not_fire_onchange`
  - `slider_step_buttons_clamp`: at max, + keeps max.
  - `check_click_fires_onchange`
  - `select_reports_chosen_value`
  - `widgets_use_media_textures`: every texture path set by `ns.W` starts with the
    `ForeverUI\` media root.
- [ ] **Step 2: Run** → FAIL. Grow the stub minimally: `Slider` (`SetMinMaxValues`,
  `SetValueStep`, `SetValue`, `GetValue`, `OnValueChanged`), `CheckButton`, and
  `EditBox` `SetText` and `GetText`.
- [ ] **Step 3: Implement**, with the atlas from the measurements.
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Widget kit in ForeverUI bronze art".

### Task 8: Settings rows

**Files:**
- Modify: `Options/Rows.lua`
- Test: `tests/test_options.lua` (new; register it in `TESTS`)

**Interfaces:**
- Consumes: `ns.Settings:For` (Task 2) and `ns.W` (Task 7).
- Produces:
  - `ns.Rows.Build(parent, skinKey, groups) -> rows` creates one widget per entry
    (filtered by `groups` if given) and returns the list. Each row has
    `row:Refresh()`, which re-reads `UF:Get`.
  - `ns.Rows.RefreshAll()` refreshes every live row. It is called from a
    `UF:OnProfileChanged` post-hook, and after any `UF:Set` made by a row.
  - A user change calls `UF:Set(skinKey, entry.key, value, entry.scope)`.

- [ ] **Step 1: Write failing tests.**
  - `row_shows_current_value`
  - `row_change_sets_override`
  - `two_rows_same_key_stay_in_sync`: the window row and the panel row for the
    same entry; changing one updates the other.
  - `rows_refresh_on_profile_switch`
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Settings rows shared by window and editor".

### Task 9: Options window and slash commands

**Files:**
- Modify: `Options/Window.lua`
- Test: `tests/test_options.lua`

**Interfaces:**
- Consumes: `ns.W` and `ns.Rows`.
- Produces:
  - `SLASH_BETTERMOPFRAMES1 = "/bmf"`. With no argument it toggles the window;
    `edit` calls `ns.Editor:Toggle()` (Task 11). Anything else prints the usage.
  - `ns.Options:Toggle()`.
  - Tabs:
    - General: the "Open editor mode" button and the version.
    - Unit frames: one collapsible section per unit-frame skin from
      `ns.Settings:Keys()`, with all groups except `castbar`.
    - Castbars: the castbar skins.
    - Profiles: Task 10.
  - A small panel registered with `InterfaceOptions_AddCategory`, holding one
    button that opens the window.

- [ ] **Step 1: Write failing tests.**
  - `slash_toggles_window`
  - `slash_edit_calls_editor`
  - `unit_frames_tab_lists_every_skin`
- [ ] **Step 2: Run** → FAIL. Stub `SlashCmdList` and `InterfaceOptions_AddCategory`.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Options window with /bmf".
- [ ] **Step 6: Owner check** (`/reload`): open `/bmf`, flip a setting in each
  group, and confirm that it takes effect and survives a `/reload`.

### Task 10: Profiles tab

**Files:**
- Modify: `Options/Window.lua`
- Test: `tests/test_options.lua`

**Interfaces:**
- Consumes the profile API in `Core/Profiles.lua`: `GetProfileName`,
  `GetProfileNames`, `SetProfile`, `CopyProfile`, `ResetProfile`, `DeleteProfile`,
  `GetSpecProfiles`, `SetSpecProfilesEnabled`, `SetSpecProfile`, `ExportProfile`,
  `DecodeProfile` and `ImportProfile`. Use the signatures in that file.
- Produces:
  - Rows: Profile (select), New (name edit box with OK), Copy from (select), Reset
    and Delete (confirmed with `StaticPopup_Show` on dialogs
    `BETTERMOPFRAMES_RESET` and `BETTERMOPFRAMES_DELETE`), "Profile per spec"
    (check) with two selects, and Export and Import (multiline edit box with Import
    name and OK).
  - A refused action (a false return or error text from the API) shows its reason
    in a red status line under the rows.

- [ ] **Step 1: Write failing tests.**
  - `profile_select_switches`
  - `delete_asks_first`: `StaticPopup_Show` is called and the profile still exists
    until accept.
  - `export_fills_box`
  - `import_bad_string_shows_error`
  - `profile_change_in_combat_shows_reason`
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Profiles tab".
- [ ] **Step 6: Owner check:** create, copy, export, re-import as a new name, enable
  per-spec profiles and switch spec, then delete.

### Task 11: Editor shell

**Files:**
- Modify: `Options/Editor.lua`
- Test: `tests/test_editor.lua` (new; register it in `TESTS`)

**Interfaces:**
- Produces:
  - `ns.Editor:Open()` returns false in combat and prints
    "BetterMoPFrames: editor mode is not available in combat."
  - `ns.Editor:Close()` and `ns.Editor:Toggle()`.
  - `ns.Editor:IsOpen()`.
  - `ns.Editor.dragging`, the box being dragged or nil.
  - On `PLAYER_REGEN_DISABLED` while open: stop the drag, save the last position
    with `UF:Set` (this queues the placement), close, and print
    "BetterMoPFrames: editor mode closed for combat."
  - Screen: a full-screen tint at 30% black and a 32 px grid of white lines at 30%
    alpha, symmetric from the centre, with red centre lines at 80% alpha. The
    `options.editorGrid` setting toggles the grid; it lives in a small
    `ns:NewModule("Editor", { grid = true })` module.
  - Manager window (`ns.W.Window`), top centre and draggable: Profile select,
    "Show grid" check, "Reset all positions" (confirmed; calls `UF:Reset` for every
    movable skin), and Exit.

- [ ] **Step 1: Write failing tests.**
  - `open_refused_in_combat`
  - `combat_during_drag_closes_and_defers`: drag a box on a protected frame, enter
    combat, and check that the editor is closed, the override is saved,
    `Pending() == 1`, and that after `PLAYER_REGEN_ENABLED` the frame has the new
    point.
  - `reset_all_asks_then_clears`
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Editor shell: open/close, combat, grid, manager".

### Task 12: Editor boxes and dragging

**Files:**
- Modify: `Options/Editor.lua`
- Test: `tests/test_editor.lua`

**Interfaces:**
- Produces:
  - `ns.Editor.PointFor(left, bottom, width, height, screenW, screenH) ->
    { anchor, "UIParent", anchor, x, y }`. The anchor comes from the box centre's
    screen third in each axis: left, centre or right third gives LEFT, "" or RIGHT;
    bottom, middle or top gives BOTTOM, "" or TOP. These combine to TOPLEFT, TOP,
    TOPRIGHT, LEFT, CENTER, RIGHT, BOTTOMLEFT, BOTTOM or BOTTOMRIGHT. x and y are
    the box's matching point minus the same point of the screen. Values are rounded
    to whole pixels.
  - One box per skin with `movable`, made of nine slices of `Editmode` art.
    - The box is sized to the frame times its scale, and labelled with
      `skin.label`. Add a `label` to each movable skin ("Player", "Target",
      "Party", ...).
    - The box sits at strata `FULLSCREEN_DIALOG` and is never parented to a
      protected frame.
  - Drag a box with `StartMoving`. On release:
    - `"screen"` frames: `UF:Set(key, "point", PointFor(...))`.
    - `"group"` frames: `UF:Set(key, "groupPoint", PointFor(...))`.
    - `"attached"` frames: keep elements 1–3 of the current point, and set x and y
      to the old values plus the drag delta.
  - While Shift is held, snap the box's chosen anchor to the nearest grid line (32
    px from centre).
  - Arrow keys nudge the selected box by 1 px. Other keys pass through
    (`SetPropagateKeyboardInput`, if proven; otherwise the arrow keys work only
    while the mouse is over the box).
  - Click a box to select it (green, using the selected art). Clicking empty space
    deselects.
  - Boxes follow frames on every `Place`, and rebuild on a profile switch.

- [ ] **Step 1: Write failing tests.**
  - `point_for_corners_and_center`: check the nine screen positions on a 1920×1080
    screen. For example, a box centred at (960, 540) of size 100×50 gives
    `{"CENTER","UIParent","CENTER",0,0}`. A box with left=10 and top=1070 gives
    TOPLEFT `{.., 10, -10}`.
  - `drag_screen_frame_writes_point`
  - `drag_group_writes_group_point`
  - `drag_attached_keeps_anchor`
  - `shift_snaps_to_grid`
  - `arrow_nudges_one_pixel`
  - `editor_follows_profile_switch`
- [ ] **Step 2: Run** → FAIL. Stub `StartMoving`, `StopMovingOrSizing`,
  `GetLeft`, `GetBottom`, `GetWidth`, `GetHeight`, `GetScreenWidth`,
  `GetScreenHeight` and `IsShiftKeyDown`.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Editor boxes: drag, snap, nudge, select".

### Task 13: Per-frame panel

**Files:**
- Modify: `Options/Editor.lua`
- Test: `tests/test_editor.lua`

**Interfaces:**
- Consumes `ns.Rows.Build` and `ns.W`.
- Produces:
  - A panel (`ns.W.Window`) opens on the side of the selected box with more screen
    room, and never overlaps the manager.
  - Contents: the title, X and Y edit boxes with 1 px − / + buttons (these write
    the same values as dragging), `ns.Rows.Build(panel, key)` for that skin, and
    "Reset this frame" (`UF:Reset(key)`). Reset is disabled when
    `not UF:IsChanged(key)`.
  - Typing X or Y and pressing Enter moves the frame.

- [ ] **Step 1: Write failing tests.**
  - `panel_shows_rows_for_selected`
  - `typed_x_moves_frame`
  - `reset_disabled_when_unchanged`
  - `reset_enabled_after_drag`
- [ ] **Step 2: Run** → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run the full checks** → green.
- [ ] **Step 5: Commit** with "Editor per-frame panel".
- [ ] **Step 6: Owner check:** open `/bmf edit`, drag every box, use nudge, snap and
  typed X/Y, reset one frame, reset all, and enter combat while editing.

### Task 14: Preview frames

**Files:**
- Modify: `Options/Previews.lua`
- Create: `docs/2026-12-21-editor-previews.md` (the spike result)
- Test: `tests/test_editor.lua`

**Interfaces:**
- Produces `ns.Previews:Show()` and `ns.Previews:Hide()`, called by
  `Editor:Open()` and `Close()`.
  - While shown, party members 1–4 (with pets), Boss1–4 and Arena1–3 that have no
    unit are visible. They show dummy names ("Party 1", "Boss 1", ...), level 90,
    and full health and power bars, in the restyled look.
  - `Hide()` restores each frame to Blizzard's state: it calls the frame's
    Blizzard update function, such as `PartyMemberFrame_UpdateMember(frame)`.

- [ ] **Step 1: Spike (throwaway, in game).** Try way (a): out of combat, `Show()`
  Blizzard's frames, set the dummy values, and suppress their update functions while
  the editor is open (a flag checked in a `hooksecurefunc` that re-hides
  overwrites). Check for taint, with `/console taintLog 1` and the log after combat.
  If (a) taints or fights Blizzard, try way (b): skinned non-secure look-alikes
  built from the same skin pieces. Record the result and the reason in
  `docs/2026-12-21-editor-previews.md`, and ledger the ruling.
- [ ] **Step 2: Write failing tests** for the chosen way.
  - `previews_show_without_group`
  - `previews_hidden_on_close`
  - `previews_never_touch_frames_with_units`
- [ ] **Step 3: Run** → FAIL. **Implement.** Run the full checks → green.
- [ ] **Step 4: Commit** with "Editor preview frames".
- [ ] **Step 5: Owner check:** solo, open the editor and check that party, boss and
  arena previews appear. Then exit, join a group, and check the real frames are
  normal. Look for no taint messages after a combat.

### Task 15: Docs and wrap-up

**Files:**
- Modify: `CLAUDE.md`. Add an Architecture bullet for `ns.Settings`, `ns.W`,
  `ns.Rows` and `ns.Editor`, plus the rule that new settings are declared in the
  skin's `defaults` and registered with `ns.Settings`. Add `/bmf` and `/bmf edit` to
  the Commands table as in-game commands.
- Modify: the `UnitFrames/Names.lua` header, with the probe result.

- [ ] **Step 1: Update the docs.** Run the full checks → green.
- [ ] **Step 2: Commit** with "Docs: options and editor architecture".
