# Minimap, chat and tooltip (phase A) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** Retail minimap, chat conveniences and a retail tooltip on Blizzard's own 5.4.8 frames.

**Architecture:** One folder per area (`Minimap/`, `Chat/`, `Tooltip/`), each a module gated like `ns.ActionBars`
(`ns.Minimap:Active()` etc.: General-page switch, off when a replacement addon is loaded). Placement through
`ns.Settings:RegisterMovable`; art and behaviour in code modules like `ActionBars/MicroArt.lua`. Every Blizzard
name goes in `UnitFrames/Names.lua`; frames are read through `_G["..."]`.

**Spec:** `docs/superpowers/specs/2026-12-22-minimap-chat-tooltip-design.md`.

## Global Constraints

- 5.4.8 only: no `SetTextureSliceMode` (three textures instead), no `C_DateAndTime` (`CalendarGetDate`), no masks.
- hooksecurefunc / HookScript only. New media needs a client restart.
- Owner check after each task before the next.

## Review Focus

1. Blizzard re-anchors the minimap cluster pieces (`MinimapCluster` on UIParent_ManageFramePositions, tracking/mail
   on updates): our spot wins. Test `minimap_pieces_survive_updates`.
2. Module off or replacement addon loaded: stock look. Tests `*_untouched_when_module_off`.
3. Chat filters never error on odd messages (nil, links, colour codes) and never change a message the feature
   does not own. Test `url_filter_leaves_plain_text`.
4. Tooltip hooks on `OnTooltipSetUnit` for a unit that vanished (`mouseover` gone): no error. Test `tooltip_no_unit`.
5. Profile switch re-reads every option. Tests `*_profile_switch`.

### Task 1: Minimap
Module `ns.Minimap` (switch on General). Movable `minimap` (frame `MinimapCluster`, screen, default TOPRIGHT -10,-10).
Art `uiminimap2x.blp` (DFUI): border on `Minimap` 156x162 at tc (0.00195, 0.85742, 0.05664, 0.50586); info bar 140x18
above the map from the 39x38 cell (0.861328, 0.9375, 0.392578, 0.429688) as left/middle/right slices; zone text, clock
(Blizzard_TimeManager), tracking (Up 0.291016-0.349609 x 0.507812-0.535156, Highlight 0.228516-0.287109), mail
(0.08203-0.15820 x 0.50781-0.53711) and difficulty on the bar; calendar button (micro sheet cell, day from
`CalendarGetDate`) right of the bar calling `GameTimeFrame_OnClick`; zoom buttons at scale 0.55 (In 0.00195-0.06836 x
0.53906-0.57227, Out 0.35352-0.41992 x 0.5-0.5332). Hidden: MinimapBorder, MinimapBorderTop, MiniMapWorldMapButton,
MinimapNorthTag, GameTimeFrame. Options: scale (movable), show clock, show calendar, show zoom buttons, wheel zoom.
Tests: `minimap_gets_retail_border`, `minimap_stock_art_hidden`, `minimap_info_bar_holds_zone_text`,
`minimap_wheel_zooms`, `minimap_options_toggle_pieces`, `minimap_untouched_when_module_off`, `minimap_pieces_survive_updates`.

### Task 2: Chat
Module `ns.Chat`. Toggles: class-coloured names (`ToggleChatColorNamesByClassGroup` for each chat type), URL copy
(message filter wraps URLs in a `|Hurl:` link, click opens a copy box), copy window (double-click tab), wheel scroll
(Shift = top/bottom), edit box above/below, idle fade of tabs/background, `/tt`.
Tests: `url_filter_wraps_urls`, `url_filter_leaves_plain_text`, `copy_window_collects_lines`, `tt_whispers_target`,
`chat_options_profile_switch`, `chat_untouched_when_module_off`.

### Task 3: Tooltip
Module `ns.Tooltip`. Retail backdrop, health bar restyle, class-coloured name and border, target-of-target line,
cursor anchor or movable default anchor (`tooltip` movable), aura caster and spell ID lines (toggles).
Tests: `tooltip_class_colours_name`, `tooltip_target_line`, `tooltip_no_unit`, `tooltip_cursor_anchor`,
`tooltip_spell_id_line`, `tooltip_untouched_when_module_off`.

### Task 4: Docs, rulings, final review, owner check.
