# Options and editor mode — design

Date: 2026-12-21. Owner-approved approach: **A** (one settings list, built from
basic widgets). The owner chose to dress it now in DragonUI's look: the bronze
"WoW Forever" menu art. The editor boxes use retail Edit Mode art.
Builds on `2026-12-21-unit-frames-design.md` (merged to `main`).

## Intent

The unit frames look right, but nothing can be changed in game. The owner wants
BetterBlizzFrames-style customisation and a DragonUI-style editor mode, which is the
retail Edit Mode: boxes over every frame that you drag, with a panel of that
frame's settings next to it. The work is for the owner and friends. They will set up
their layouts, share them as strings, and keep one per spec.

## Goals

1. **Settings for every restyled frame**, in four groups (owner's choice, all four):
   - **Text:** health/power text format per frame, hide name, hide level, font size.
   - **Colours:** health bar colour mode (as now / class / reaction for NPCs), class-coloured names.
   - **Visibility toggles:** hide the PvP icon, rest/combat icons and portrait status glow;
     hide party frames in a raid; fade a frame out of combat.
   - **Castbars:** width/height, show icon, show the timer text, and the target/focus
     castbar offset from its frame.
   Every frame also gets position and scale.
2. **Options window** from `/bmf`, also listed under Interface → AddOns. Tabs:
   General, Unit frames, Castbars, Profiles. The Profiles tab is a screen for what
   `Core/Profiles.lua` already does: choose, new, copy, reset, delete, per-spec
   profiles, export, import.
3. **Editor mode** from `/bmf edit` and from a button in the options window.
4. **Preview frames** while editing (owner's choice): 4 party members with pets,
   4 bosses and 3 arena frames, with dummy names and bars. They hide again on exit.

## Non-goals

- Action bars, minimap, chat, bags and auras layout. Those are later modules; each
  will add its own settings and editor boxes through the same list.
- Layout presets separate from profiles. A profile is the layout, so it already
  travels in export strings.
- Undo or cancel in the editor. Changes save at once, as in DragonUI.

## Anti-goals

- **No taint or combat errors.** Opening options or the editor must never leave
  Blizzard's frames tainted or cause "action blocked" errors, in combat or after it.
- **Never two places that disagree.** The options window and the editor panel show
  the same value for the same setting, always.
- **No setting that saves a full copy.** Profiles keep storing only changed values.

## Constraints

- 5.4.8 API only, under the lint. Every new global (`InterfaceOptions_AddCategory`,
  `UIDropDownMenu_*`, `OptionsSliderTemplate`, `StaticPopup*`, keyboard methods) is
  proven in game or in the client binary before it is added to `tools/api548.txt`.
- Protected unit frames cannot be moved, shown or hidden in combat. Opening the
  editor is refused in combat. Entering combat closes it with a chat line, ends any
  drag, and keeps what was saved. The options window may stay open in combat, but
  placement and visibility changes made there wait in `ns.Secure`. Look-only changes
  (text, colour) apply at once.
- Out-of-combat fading uses alpha (`SetAlpha`), never `Hide()`, so it works on
  protected frames in combat too. *Builder:* confirm `SetAlpha` on a protected frame
  in combat is not blocked on 5.4.8.
- New files (Lua or media) need a full client restart. Group the new TOC files and
  media into as few restarts as possible.
- The comment budget and the "only changed values" profile rule apply as today.

## Approaches considered

- **A. One settings list, basic widgets (chosen).** Each frame declares its settings
  once (key, kind, range, default, label). Both the options window and the editor
  panel are generated from that list. One source of truth, the least code.
  - The owner then chose to dress the widgets in retail art now rather than later.
    That is what DragonUI does: its own widget kit ("ForeverUI") builds basic 3.3.5
    widgets and reskins them with the retail Settings and Edit Mode look. It does not
    use AceConfig or AceGUI.
- **B. Ace3 (AceConfig/AceGUI).** The window is nearly free, but the editor panel
  would be a second, hand-built system. It brings in libraries, and it has the Ace look.
- **C. Every widget hand-made in retail art, as a separate system.** Folded into A
  as the styling step below instead.

## Design

### The settings list (`UnitFrames/Settings.lua`, new)

- `ns.Settings:Register(skinKey, list)`. Each entry is
  `{ key, kind = "slider"|"check"|"select", label, min, max, step, choices, group, apply }`.
  - `key` is an engine path (`"scale"`, `"options.healthText"`), read and written
    only through `UF:Get` / `UF:Set`. Defaults live in the skin's `defaults` as now,
    so profiles store only changes.
  - `apply` says how far the change goes: `"look"` (Restyle), `"place"` (Place) or
    `"both"`.
- The skin's own `defaults.options` table holds the feature values. Each skin
  registers only the entries that make sense for it. For example, party gets
  "hide in raid" and castbars get the castbar group.
- Shared groups (the text group, the colour group) are helper functions that return
  entries, so each frame doesn't repeat them.

### Features behind the settings

- **Text:** `UF.StatusText` gains the formats `short`, `full`, `percent`,
  `shortpercent` and `none`. Font size scales the restyled font strings. Hide name
  and hide level set the alpha of those regions. The dead/ghost blanking stays.
- **Colours:**
  - The health colour mode is applied through the existing `coloredBars` hook, so
    Blizzard's recolouring can't undo it.
  - Class colours come from `RAID_CLASS_COLORS`; reaction colours come from
    `UnitReaction` → `FACTION_BAR_COLORS`. The current fixed colour is the default.
- **Visibility:**
  - Hiding an icon is a per-region alpha hide, re-applied by the existing hooks.
  - "Hide party in raid" is placement-class: protected, so it is queued.
  - "Fade out of combat" sets the frame's alpha on `PLAYER_REGEN_ENABLED` and
    `PLAYER_REGEN_DISABLED`.
- **Castbars:**
  - Width and height go through `size`.
  - Show icon is a region alpha.
  - The timer text is a new piece: a font string updated from the bar's value and
    max-value in the bar's own `OnUpdate` hook (`HookScript`). Castbars are
    unprotected.
  - The target/focus offset is the existing `point` offsets.

### Positions

- **Attached frames stay attached** (owner's call): the target and focus castbars
  stay on their frames, and the class resource bar stays on the player frame.
  - Dragging one keeps its default anchor and relative frame, and changes only the
    x and y offsets.
  - The bar still follows its owner when the owner moves.
  - The target castbar's `Target_Spellbar_AdjustPosition` slide under auras keeps
    working, applied on top of the offset.
  - The "castbar offset" setting is that same pair of offsets, so the options
    window and the editor stay in agreement.
- Every other frame writes its `point` override as `{ anchor, "UIParent", anchor, x, y }`.
  The anchor is picked by screen thirds (a corner or edge near the screen edges,
  CENTER in the middle), so a layout survives a resolution change sensibly.
- **Movable boxes:** player, target, focus, target-of-target, focus-target, pet,
  party, boss and arena (each as one group), the class resource bar, and the four
  castbars. Party pets stay attached to their owner and get no box.
- **Group frames (Claude's call):**
  - Party, boss and arena move by their first frame. That frame gets its own
    override key (`groupPoint`), and the others keep following through `$prev`.
  - Until it is moved, the first frame stays exactly where Blizzard puts it. For
    boss frames, that includes Blizzard moving them with the objective tracker.
  - "Reset" clears the key, and placement hands the frame back to Blizzard by
    re-running its layout (`UIParent_ManageFramePositions`) out of combat.
  - Players who never open the editor see no change.
- Engine fixes this needs, from the unit-frames final review:
  - Every movable skin gets a `point` and `scale` default. Boss, arena and castbar
    scale don't have them yet, and `UF:Set` ignores keys with no default.
  - Blizzard's own drag is fully turned off (lock hooks, including focus), so it
    cannot fight the editor.
- No `schemaVersion` bump: `point` overrides already exist in this shape, and
  `groupPoint` is a new key that older data simply lacks. Nothing existing changes
  meaning.

### Retail widget look (`Options/Widgets.lua`, new)

- One file creates every control: slider (with − / + steppers and a value box),
  checkbox, dropdown, button, edit box, tab, and the window and panel frames.
  - They are plain `CreateFrame` widgets dressed in retail art. A stock template is
    used only where it is the only way to get the behaviour, such as dropdown menus.
  - Both the options window and the editor panel get all their controls from here,
    so the look lives in one place.
  - Sizes follow retail's Settings panel and Edit Mode dialog (rows about 32 px high).
- **Art source**, per the project's art rules (Blizzard art only, never code):
  - Edit-mode boxes: DragonflightUI `Textures/Editmode/*` (retail Edit Mode art).
  - Controls and window chrome (owner's call: DragonUI's look): DragonUI's six
    `Textures/ForeverUI/` sheets (`controls-basic`, `controls-dropdown`,
    `chrome-frame`, `chrome-dialog`, `chrome-buttons`, `chrome-options`).
    - These are Blizzard's "WoW Forever" bronze menu art, repacked by DragonUI
      (commit 18b3643, "Forever bronze artwork"). Credit them in `Media/NOTICE.md`
      as Blizzard art via DragonUI.
    - Copy only the image files. Measure the coordinates from the images yourself;
      never copy DragonUI's atlas tables or layout code.
    - Swapping to true retail art later means changing only `Options/Widgets.lua`
      and the media list.
  - All of it goes in `tools/media_manifest.txt`. The fetch script needs a DragonUI
    source alongside DragonflightUI.

### Options window (`Options/Window.lua`, new)

- `/bmf` toggles it, and it's registered with `InterfaceOptions_AddCategory`.
- Its tabs are General, Unit frames, Castbars and Profiles. Each tab lists frames
  with their generated rows.
- **Profiles tab:**
  - a dropdown of profiles; New (name prompt), Copy from, Reset and Delete (Yes/No
    via `StaticPopup`);
  - a "profile per spec" check with two dropdowns;
  - Export opens a box with the selected string;
  - Import opens a box to paste into, then asks for a name.
  - Errors from `DecodeProfile` are shown as text in the box.
- In combat, profile actions are refused as today, with the reason shown.

### Editor mode (`Options/Editor.lua`, `Options/Previews.lua`, new)

- `/bmf edit` opens it. In combat it refuses, with a chat line.
- **Screen:**
  - a 30% dark tint with a 32 px grid and red centre lines;
  - a "Show grid" checkbox in a small, draggable window at the top centre, with a
    profile dropdown, Reset all positions (Yes/No) and Exit.
- **Boxes:**
  - One box over each movable frame, drawn with Blizzard's retail edit-mode art
    (`Textures/Editmode/*` from DragonflightUI, added to the media manifest).
  - Each box is labelled with the frame's name. A selected box is green.
  - Boxes are plain frames in a high strata, never parented to protected frames.
- **Interaction:**
  - Drag a box to move its frame. The `point` is saved when you let go.
  - Click to select; click empty space to deselect.
  - Arrow keys nudge the selected frame by 1 px (owner left this as Claude's call).
  - Holding Shift while dragging snaps to the grid (Claude's call).
- **Per-frame panel:**
  - Opens on the roomier side of the selected box.
  - Shows typed X/Y with 1 px arrow buttons, the generated rows for that frame, and
    a "Reset this frame" button. The button clears that frame's overrides, and is
    disabled when nothing is changed.
- **Previews:** while the editor is open, party (with pets), boss and arena frames
  that have no unit show dummy names, levels and full bars. On exit they return to
  Blizzard's normal state.
  - *Builder:* which way works on 5.4.8 without taint is unproven. Showing
    Blizzard's own frames out of combat with dummy values (and blocking their update
    functions while editing), or skinned look-alike frames, are both acceptable.
  - Prove one with a small in-game spike first and record the result in a dated
    `docs/` page.

## Build order

1. Settings list plus the four feature groups, and the engine fixes (defaults, drag off).
2. The retail widget kit, then the options window with all tabs. This is usable on
   its own.
3. Editor mode: preview spike, then boxes, drag, panel, previews.

Each step ends with a green suite, clean lint, and an in-game check by the owner.

## Testing

- **Offline:**
  - the registry (entries, defaults, only-changes storage);
  - each text format;
  - colour mode resolution;
  - that a setting's `apply` reaches Restyle or Place;
  - that the editor's move writes the right `point` by screen thirds;
  - editor refused in combat, and closed on combat start;
  - the profile tab actions call the profile API.

  The stub grows only with API verified in game.
- **In game:** every toggle on and off, profile switch with the options open,
  editor in and out of combat, previews solo, a full restart for the new files.

## Left to the builder

- Exact spacing within the retail sizes, and label wording.
- Slider ranges, within the bounds above (scale 0.5–2.0).
- How the preview frames are built (see the spike note).
- Exact file split inside `Options/`.
