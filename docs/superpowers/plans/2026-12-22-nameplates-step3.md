# Nameplates Step 3 (Extras) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Quest marks on quest mobs, combo points on the target plate, totem icons in place of totem bars, and a larger click area.

**Architecture:** `Nameplates/Extras.lua` (new, needs a client restart) hooks `ns.PlateStyle:Sync` (0.1 s pass over shown plates) and carries settings skin `plateExtras` ("Extras" page).
- **Quest marks:** a set of names from the quest log's unfinished `monster` objectives (`GetQuestLogLeaderBoard`, text "<Name> slain: n/m"), rebuilt on `QUEST_LOG_UPDATE`. Plates whose name is in the set get the client's `Interface\GossipFrame\AvailableQuestIcon` right of the bar.
- **Combo points:** `GetComboPoints("player", "target")` on the target plate (alpha 1), with the client's `Interface\ComboFrame\ComboPoint` cells, under the bar.
- **Totems:** names from `GetSpellInfo` of the MoP totem summon spells (checked in the 5.4.8 spell data: 2062, 2484, 2894, 3599, 5394, 8143, 8177, 8190, 16190, 51485, 98008, 108269, 108270, 108273, 108280, 120668). A totem plate hides the bar and art and shows the spell icon.
- **Click area:** the plate frame is the click box. It is resized to `size.clickWidth` x `size.clickHeight` (160 x 45) out of combat through `ns.Secure`, and switched back to the size it had when first seen.

**Spec:** `docs/superpowers/specs/2026-12-22-nameplates-design.md`, goal 3.

## Global Constraints
- English quest text only (Whitemane's client); other locales get no quest marks.
- The owner can't check combo points or totems in game yet (owner's call: build all four anyway).

## Review Focus
- A reused plate drops its quest mark, combo points and totem icon.
- The click-area resize never runs in combat.
- Turning an option off restores the stock look (bar back on totem plates, native plate size).

### Task 1: Extras
**Files:** Create `Nameplates/Extras.lua` (TOC after `Nameplates\Auras.lua`); Modify `Nameplates/Style.lua` (totem hides the bar); Test `tests/test_nameplates.lua`.
- [ ] Tests: `quest_mark_on_objective_mob`, `combo_points_on_target_plate`, `totem_plate_shows_icon`, `click_area_enlarged`.
- [ ] Implement, run all checks, commit. Then owner check (client restart: new file).
