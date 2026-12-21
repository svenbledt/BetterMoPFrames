# Action bars, micro menu and bags: design (2026-12-21)

## Intent

The unit frames now look like retail. The bottom of the screen still shows the
wide stock 5.4.8 bar. The owner wants the action bars, and the micro menu and bags
next to them, in the same retail style as DragonUI, placed with `/bmf edit` like
the unit frames. This is the first module ported from DragonUI under the owner's
2026-12-21 rule: port DragonUI modules one at a time, checked against 5.4.8, and
wire them into this addon's profiles and editor.

## Goals

The work ships in four phases, in this order. The owner checks each phase in game
before the next one starts. Each phase gets its own plan.

1. **Bars and layout.**
   - The retail stack: the main bar centred at the bottom, Bottom Left and Bottom
     Right stacked above it, Right and Right 2 vertical on the right edge, and the
     pet and stance bars above the stack.
   - Main bar art with gryphons (gryphons can be turned off), the XP and
     reputation bars restyled under the main bar, and the page arrows with the
     page number.
   - Every bar is a box in `/bmf edit`, with settings for position, scale,
     buttons per row and spacing.
2. **Buttons.**
   - The retail button skin: border, hotkey text, macro name, count, and
     colouring for out of range and out of mana.
   - Cooldown numbers on buttons, a GCD indicator, and a flash on key press.
   - The skin steps aside when Masque or ButtonFacade is loaded. Layout, art and
     cooldown numbers still work then.
3. **Key-down casting.** Action bar keys fire on key down, using secure proxy
   buttons and override bindings, as DragonUI's `keypress.lua` does.
4. **Micro menu and bags.** DragonUI's retail micro menu and bag bar, moved as a
   group to the bottom right and placed in the editor.

## Non-goals

- Vehicle, override, possess and pet-battle bars stay stock. 5.4.8 uses its own
  `OverrideActionBar`, and DragonUI's `vehicle.lua` targets 3.3.5's
  `VehicleMenuBar`.
- The extra action button stays stock.
- No new bars beyond Blizzard's five plus pet and stance. DragonUI's `extrabar.lua`
  (additional bars) is not ported.
- No paging rules of our own. Paging, stance swaps and possess stay Blizzard's.
- Which bars are shown stays Blizzard's Interface > ActionBars checkboxes.
- No `multicast.lua` (the shaman totem bar is gone in MoP).

## Anti-goals

These would count as failures even if everything else worked:
- A keybind, macro or action that stops working, or an addon that looks up
  `ActionButton1` and loses it.
- "Action blocked" or taint errors, in combat or after it.
- Bars that move in combat. A layout change made in combat waits until it ends.
- The owner's existing bindings being lost when key-down casting is turned off or
  the addon is disabled.

## Constraints

- The 5.4.8 API only, as `CLAUDE.md` describes. Every Blizzard name a skin touches
  goes into `UnitFrames/Names.lua` and is probed in game before use. The bar frame
  names are to be proven first:
  - `MainMenuBar`, `MainMenuBarArtFrame`, `ActionButton1..12`;
  - `MultiBarBottomLeft/Right`, `MultiBarRight/Left` and their `*Button1..12`;
  - `PetActionBarFrame`, `PetActionButton1..10`, `StanceBarFrame`, `StanceButton1..10`;
  - `MainMenuExpBar`, `ReputationWatchBar`, `MainMenuBarMaxLevelBar`;
  - `ActionBarUpButton`, `ActionBarDownButton`, `MainMenuBarPageNumber`;
  - `MainMenuBarLeftEndCap` and `MainMenuBarRightEndCap` (the gryphons);
  - the micro buttons and `MainMenuBarBackpackButton`, `CharacterBag0..3Slot`.
- Placement is secure: Blizzard's action buttons are protected. All moves go
  through `ns.Secure`, so in combat they wait for `PLAYER_REGEN_ENABLED`.
  `UIParent_ManageFramePositions` and similar Blizzard code re-anchor the bars, so
  bars use `pinned` / `placeHooks` and the foreign-SetPoint guard.
- Hooks are `hooksecurefunc` only. Nothing replaces a Blizzard function.
- Profiles store only changed values. Art is Blizzard's retail art, from
  DragonflightUI's textures first and DragonUI's `Textures/ActionBars` second, via
  `tools/media_manifest.txt`, credited in `Media/NOTICE.md`. DragonUI code may be
  copied with credit (MIT).

## Approaches considered

- **Move Blizzard's buttons and bars (chosen by the owner).** Blizzard's own
  `ActionButton*`, `MultiBar*`, pet and stance buttons are re-anchored into the
  retail stack and skinned. This is what DragonUI does, and it follows this
  addon's "restyle Blizzard's frames, do not replace them" rule. Keybinds, macros,
  paging, the vehicle hand-off and other addons keep working.
- **New secure bars (rejected).** Our own bars built from `ActionBarButtonTemplate`,
  as Bartender does, with the stock bars hidden. This gives a freer layout. But it
  breaks the restyle rule, needs our own bindings, paging and vehicle handling, and
  addons that look for `ActionButton1` lose track.

## Design

### Bars are skins in the existing engine

Each bar registers as a skin with `ns.Settings:RegisterMovable(skin, "group", label)`.
That gives it the editor box, the panel, reset, profiles and the combat queue that
the unit frames already have.
- The skin's `instances` are the bar's buttons, e.g. `ActionButton%d`, 12 of them.
- `groupPoint` places the first button. The other buttons follow a **grid layout**:
  button *i* sits right of button *i−1*, or below button *i−columns* at the start
  of a new row.
- The engine gains a `layout = { columns, spacing }` field that computes each
  member's point from the columns and spacing. Those are new settings: columns
  1–12, spacing 0–10.
- Bar art (the main bar's background, the gryphons, the bottom bars' frames) is
  `pieces` on a holder, as with the unit frames.

Overrides go in the same `UnitFrames` overrides table, under keys such as
`mainbar.groupPoint`. This avoids a second engine and a saved-data migration.
Settings that apply to every button live under the skin key `buttons`, and the GCD
indicator under `gcd`. Neither key has frames of its own.
Renaming that module's slot later would need a `schemaVersion` migration, so the
key prefix is chosen once: bar skins are `mainbar`, `bottomleft`, `bottomright`,
`right`, `right2`, `petbar`, `stancebar`, `xpbar`, `repbar`, `micromenu`, `bags`,
`buttons` and `gcd`.

### The stack closes gaps (owner's call)

- Bars in the stack are anchored to the bar below them, not to the screen:
  - Bottom Left sits on the main bar, and Bottom Right on Bottom Left.
  - Pet and stance sit on the top visible bar.
- When a bar is hidden (Blizzard's checkbox, or the vehicle bar taking over), the
  bars above it re-anchor to the next visible bar down. Re-placing runs on
  `ACTIONBAR_SHOW_GRID`/`HIDE_GRID`, after the Interface option is changed, and
  after vehicle enter and exit, queued out of combat.
- Dragging the main bar carries the whole stack with it. Dragging a stacked bar
  takes it out of the stack: it saves a screen point and stays where it is put.
  Its own reset puts it back in the stack.
- Right and Right 2 form their own vertical stack on the screen edge, with the
  same rule.

### Phase 1: bars and layout

- **Default layout (retail stack):**
  - the main bar centred at the bottom, its 12 buttons in one row;
  - Bottom Left directly above it, then Bottom Right above that;
  - Right and Right 2 as vertical columns at the right screen edge, centred
    vertically;
  - pet and stance bars above the stack, left-aligned with the main bar;
  - the XP bar and reputation bar under the main bar.
- **The stock wide bar:**
  - The stock `MainMenuBar` background textures are hidden.
  - The micro menu and bags (until phase 4) are moved as a group to the bottom
    right, without art.
- **Main bar art:** DragonUI's retail main bar art and the two gryphons. A setting
  picks Gryphons, Wyverns or None, so the 5.4.8 faction feel is a choice.
  - The art is `pieces` on the main bar and follows its position and scale.
  - The art shows only while the main bar is one row of 12. With any other
    layout, the background and gryphons hide (builder's call, recorded here).
- **XP and reputation bars:** separate editor boxes, attached under the main bar
  by default. A stack of their own: the reputation bar sits on the XP bar when
  both show.
- **Page arrows:** `ActionBarUpButton`, `ActionBarDownButton` and the page number
  move to the right end of the main bar.
- **Visibility:** each bar shows when Blizzard's checkbox says so; we never force
  one on.
  - Settings: an alpha per bar, and "Fade out of combat" like the unit frames.
  - This reuses the visibility group in `ns.Settings`.
- **Editor:**
  - Every bar that is turned on gets a box. Bars turned off in Interface >
    ActionBars get none; the manager says so.
  - The pet and stance boxes show their buttons even with no pet or stance,
    using the preview mechanism.
- **Module switch and other bar addons:**
  - "Action bars" can be turned off as a whole in the options window. Turning it
    off takes effect after a `/reload`, which restores the stock bars.
  - When Bartender4, Dominos or ElvUI's action bars are loaded, the module stays
    off, and the options window says why.

### Phase 2: buttons

- **Skin:** retail border, normal/pushed/highlight/checked textures, and the
  equipped (green) border.
  - Hotkey text: show/hide, font size, and a short form (e.g. "S-1" for
    Shift-1).
  - Macro name: show/hide. Count: font size.
  - Done through `hooksecurefunc` on `ActionButton_Update`,
    `ActionButton_UpdateUsable` and `ActionButton_UpdateHotkeys`.
- **Range and mana colouring:** the icon turns red when out of range and blue when
  out of mana.
  - Driven from 5.4.8's own range check (`ActionButton_OnUpdate`'s range flag,
    via `hooksecurefunc` on `ActionButton_UpdateUsable` and a throttled check).
  - No per-frame table allocation.
- **Cooldown numbers:** text on each button's cooldown that hides under a minimum
  duration (the GCD).
  - From DragonUI's `cooldowns.lua`, adapted to 5.4.8's `CooldownFrame_SetTimer`.
  - Settings: on/off, minimum seconds, font size.
- **GCD indicator:** DragonUI's `gcd.lua`, a thin bar near the player castbar
  driven by spell 61304. Its spell ID must be proven on 5.4.8. Movable in the
  editor.
- **Key-press flash:** the pressed button flashes for 0.12 s. It hooks
  `ActionButtonDown` / `MultiActionButtonDown`; the hook only animates.
- **Masque / ButtonFacade:** when either is loaded, the button skin (borders and
  textures) is not applied. Hotkey text, range colouring, cooldown numbers and the
  flash still apply. The options window says why the skin is off.

### Phase 3: key-down casting

> **Amended 2026-12-21.** 5.4.8 registers the CVar `ActionButtonUseKeyDown`, and the owner proved
> in game that it casts on key press. Phase 3 is built on that CVar instead of the proxies below;
> see `docs/superpowers/plans/2026-12-21-action-bars-phase3.md`. The text below is kept as history.

- A setting "Cast on key down", **off by default**. The owner turns it on, so a
  bad first release cannot break play.
- When it is on and out of combat:
  - for each bound key of each action button, a hidden
    `SecureActionButtonTemplate` proxy with `RegisterForClicks("AnyDown")` and a
    `clickbutton` attribute pointing at the real button;
  - `SetOverrideBindingClick(owner, true, key, proxy)` maps the key to the proxy.
- **Vehicles, the override bar and pet battles.** The proxies bypass
  `ActionButtonDown`'s own routing to `OverrideActionBarButtonN` and the pet
  battle frame. Those states often begin in combat, so:
  - the binding owner is a `SecureHandlerStateTemplate` frame;
  - its state driver on `[vehicleui][overridebar][possessbar][petbattle]` clears
    the override bindings in restricted code and restores them afterwards;
  - those states keep Blizzard's key-up path.
- The key-press flash (phase 2) also hooks the proxies' clicks, so it still
  flashes with key-down casting on.
- The setting is per profile like every other. A spec-driven profile change
  re-applies it after combat.
- It is re-applied on `UPDATE_BINDINGS` and on profile change, queued out of
  combat. Turning it off calls `ClearOverrideBindings(owner)`, which restores the
  player's own bindings untouched. The saved bindings are never edited.
- Ported from DragonUI's `keypress.lua` (MIT, credited). The 3.3.5-only paths
  (vehicle bar, bonus bar, totem bar) are dropped. The override bar on 5.4.8 keeps
  key-up casting.
- Every API it uses (`SetOverrideBindingClick`, `ClearOverrideBindings`,
  `GetBindingKey`, `RegisterForClicks("AnyDown")` on 5.4.8) is proven in game
  before it ships.

### Phase 4: micro menu and bags

- DragonUI's `micromenu.lua` and its bags bar are ported: retail micro buttons
  and bag slots, with their art from DragonUI's `Textures/Micromenu` and `Bags`.
- They form two groups, `micromenu` and `bags`, movable and scalable in the
  editor. They default to the bottom-right corner, bags above the menu.
- 5.4.8's micro buttons differ from 3.3.5's (Achievements, Guild, Encounter
  Journal, Pet Journal, Store). Each one is checked against the probe; buttons
  that do not exist are skipped.
- `UpdateMicroButtons` and `MoveMicroButtons` (pet battles and vehicles move the
  micro menu) are handled with `placeHooks` so our spot wins, except during pet
  battles and vehicles, where Blizzard's own temporary spot is kept.

## Build order

Phase 1, then 2, then 3, then 4. Each phase is one plan with TDD tasks and an
owner check, followed by a merge. Each phase starts with a probe pass that adds
its names to `Names.lua`, and a client restart for new media and files.

## Testing

- **Offline (`tests/`):**
  - the grid layout maths (columns, spacing, row wrap);
  - each bar's default points;
  - only changed values are saved;
  - placement queued in combat;
  - re-placement after a foreign SetPoint and after `UIParent_ManageFramePositions`;
  - Masque detection skipping the skin;
  - cooldown text thresholds;
  - key-down proxies created and cleared without touching saved bindings.
  The stub grows only with API verified in game.
- **In game (owner), per phase:**
  - layout and dragging every bar, a reload, a combat while editing;
  - paging with shift+wheel and stances;
  - entering a vehicle (stock bar takes over and comes back);
  - a pet appearing and disappearing;
  - phase 3: every bound key fires on press, and turning it off restores
    key-up casting;
  - a taint log after combat.

## Left to the builder

- Exact pixel offsets of the default stack (taken from DragonUI's defaults,
  adjusted for 5.4.8's button size).
- How the XP and reputation bars share the space when both show.
- The throttle for the range check (DragonUI's value is a fine start).
- Whether page arrows get retail art or stay stock in phase 1.
