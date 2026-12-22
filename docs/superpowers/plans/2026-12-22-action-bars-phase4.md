# Action bars phase 4: micro menu and bags look — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** Retail art on 5.4.8's micro buttons and bag slots. Placement already shipped in phase 1 (`ActionBars/MicroBags.lua`).

**Architecture:** One code module, `ActionBars/MicroArt.lua` (`ns.MicroArt`), styles Blizzard's own buttons the way `Buttons.lua` styles action buttons: state textures set in code, a background texture per micro button, and a chain re-laid after Blizzard's `UpdateMicroButtons`. Micro buttons and bag slots are not protected, so no Secure queue is needed. Art from DragonflightUI (`uimicromenu2x.blp`, `micropvp.blp`, `bagslots2x.blp`); cells measured by the research pass (DFUI `Mixin/Micromenu.mixin.lua:247-269, 760-842`; DUI `utils/atlas.lua:264-271`, `modules/micromenu.lua:1285-1531`).

**Spec:** `docs/superpowers/specs/2026-12-21-action-bars-design.md`, Phase 4.

## Global Constraints

- `module = "ActionBars"`: nothing is touched while `ns.ActionBars:Active()` is false.
- No masks (`CreateMaskTexture`, `SetMask`): 7.0+. Portrait follows DUI (`MicroButtonPortrait` 18x24).
- Help: on this client the "?" button is the game menu and `MainMenuMicroButton` is hidden (owner screenshot 2026-12-22). Both get the GameMenu cell; hidden buttons are skipped by the chain.
- New media needs a full client restart.

## Cells (uimicromenu2x, 1024x512; cell 64x82, drawn 32x40)

Columns u: c0=1, step 66 (c_n = 1+66n .. 65+66n). Rows v: r0=1, step 84 (r_n = 1+84n .. 83+84n).
Up/Down/Highlight/Disabled: Spellbook c8r0 c7r4 c7r5 c7r3; Talent c7r2 c7r0 c7r1 c6r5; Achievement c0r3 c0r1 c0r2 c0r0;
QuestLog c6r0 c5r4 c5r5 c5r3; Guild c4r5 c3r5 c4r4 c3r4; LFD c3r3 c3r1 c3r2 c3r0; Companions c2r1 c1r5 c2r0 c1r4;
EJ c1r1 c0r5 c1r0 c0r4; Store c6r4 c6r3 c6r2 c6r1; MainMenu/Help c2r5 c2r3 c2r4 c2r2. Background c1r2 (up) c1r3 (pushed).
PVP: micropvp.blp, Alliance u 0..118/256, Horde u 118/256..236/256, v 0..151/256.

## Bags (bagslots2x, 512x128)

Backpack 50x50: icon 1-97 x 1-97; highlight 99-195 x 1-97 (ADD). Slots 28x28: ring 295-356 x 1-62 at 34x34 OVERLAY;
background 295-356 x 64-125; highlight 358-419 x 1-62 ADD; icon texcoord 0.08-0.92. First slot RIGHT to backpack LEFT (-14,-2), then -4 apart.
Arrow 484-504 x 1-33 at 12x18, LEFT of backpack; open = same cell with u flipped. Collapsed state is the `bags` setting `options.collapsed` (default false).

## Review Focus

1. Blizzard re-anchors or re-textures after `UpdateMicroButtons` / guild tabard / PvP faction: re-apply. Test `micro_art_survives_update`.
2. Hidden buttons (MainMenu here, Store when off) leave no gap. Test `chain_skips_hidden_buttons`.
3. Module off: stock look. Test `micro_untouched_when_module_off`.
4. Vehicles / pet battles: Blizzard's stacked spot; our chain is skipped then (placeWhen). Owner check.
5. Collapse toggle persists per profile. Test `bag_collapse_saved`.

### Task 1: Media + names
Manifest lines for the three DFUI files; fetch; Names.lua adds MicroButtonPortrait, GuildMicroButtonTabard, PVPMicroButtonTexture, bag icon/normal textures, `CharacterMicroButton_SetPushed`, `CharacterMicroButton_SetNormal`.

### Task 2: Micro menu art + chain
Tests: `micro_cells_well_formed`, `micro_buttons_get_retail_art`, `chain_skips_hidden_buttons`, `micro_art_survives_update`, `pvp_uses_faction_cell`, `micro_untouched_when_module_off`.

### Task 3: Bag art + collapse arrow
Tests: `bags_get_retail_art`, `bag_collapse_saved`, `bag_collapse_hides_slots`.

### Task 4: Docs, rulings, owner check (restart; micro menu hover/click/disabled; pet battle; bags toggle).
