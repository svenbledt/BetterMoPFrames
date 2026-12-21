# Action bars phase 2: buttons — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** Retail button skin, hotkey/macro/count text, range and mana tint, cooldown numbers and a GCD indicator on Blizzard's own action buttons.

**Architecture:** One settings-only skin `buttons` (no frames) carries every button setting through the existing engine and options rows. `ActionBars/Buttons.lua` styles each button of `ns.ActionBarList` in code (like `UnitFrames/Auras.lua`), re-applying from `hooksecurefunc` on Blizzard's update functions. `ActionBars/Cooldowns.lua` hooks the shared Cooldown `SetCooldown` method. `ActionBars/GCD.lua` is a movable `gcd` skin on our own status bar.

**Tech Stack:** Lua 5.1, WoW 5.4.8 API, offline stub tests.

**Spec:** `docs/superpowers/specs/2026-12-21-action-bars-design.md` (Phase 2: buttons). DragonUI facts: `modules/buttons.lua`, `cooldowns.lua`, `gcd.lua`, `rage_indicator.lua`, `utils/atlas.lua` (MIT, credit NeticSoul).

## Global Constraints

- 5.4.8 API only; every Blizzard name in `UnitFrames/Names.lua`, probed in game.
- Hooks are `hooksecurefunc` only. No restyle of protected buttons in combat: queue through `ns.Secure`.
- Skin key prefix fixed: `buttons`, `gcd`. Profiles store only changed values.
- Masque or ButtonFacade loaded: no border/state art; text, tint, cooldown numbers still apply.
- Module switch: nothing here runs while `ns.ActionBars:Active()` is false.
- Range check throttle 0.2 s, no per-frame table allocation.

## Review Focus

1. Button restyle requested in combat (profile switch, option change): waits for regen. Test `restyle_in_combat_waits` (Task 2).
2. Masque loaded: art untouched, text and cooldown numbers still on. Test `masque_keeps_stock_art` (Task 2).
3. Cooldown hook sees non-action cooldowns (aura icons, items): ignored. Test `cooldown_text_only_on_action_buttons` (Task 5).
4. Hotkey abbreviation of unbound / modifier / mouse keys. Test `hotkey_short_forms` (Task 3).
5. Module off: no art, no tint, no cooldown text. Test `buttons_skip_when_module_off` (Task 2).

---

### Task 1: Groundwork
- Manifest: `ActionBars/uiactionbar2x_new.blp`, `uiactionbar2x_new2.blp` from DragonUI; fetch; NOTICE rows.
- Names: per button `Icon`, `HotKey`, `Count`, `Name`, `Border`, `Flash`, `Cooldown`, `NormalTexture` for the seven prefixes; functions `ActionButton_Update`, `ActionButton_UpdateUsable`, `ActionButton_UpdateHotkeys`.
- Engine: a skin with neither `frame` nor `instances` is a settings holder (validate skips it). Test `settings_only_skin_registers`.

### Task 2: Button art
- `ns.Buttons` with `Each(fn)` over all bar buttons. Frame (`ui-hud-actionbar-iconframe` on `_new`, OVERLAY, canvas TOPRIGHT +9c,+4c / BOTTOMLEFT −4c,−7c, c = width/79), pushed/highlight/checked/flash on `_new2`, equipped border (0,1,0,0.5), icon crop 0.05–0.95, slot fill on the main bar.
- Settings on `buttons`: none for art beyond the module. Masque/ButtonFacade → `ns.Buttons:SkinBlocked()` returns the name; art skipped.
- Tests: `buttons_get_retail_frame`, `masque_keeps_stock_art`, `restyle_in_combat_waits`, `buttons_skip_when_module_off`.

### Task 3: Text
- Settings: `text.hotkey` (show), `text.short` (short form), `text.hotkeySize` 8–20 (12), `text.macro` (show), `text.countSize` 8–20 (14).
- Short form: DragonUI's gsub list (s/c/a prefixes, M3/MU/MD, BAR, N for numpad, M for mouse buttons).
- Re-applied after `ActionButton_UpdateHotkeys`. Tests `hotkey_short_forms`, `macro_name_hides`.

### Task 4: Range and mana tint
- Setting `tint` (on). Icon vertex colour: no mana (0.5,0.5,1), out of range (0.8,0.2,0.2), else white. From `ActionButton_UpdateUsable` hook plus one 0.2 s OnUpdate over shown buttons. Tests `out_of_range_tints_red`, `out_of_mana_tints_blue`.

### Task 5: Cooldown numbers
- Settings `cooldown.text` (on), `cooldown.min` 0–10 (3), `cooldown.size` 10–24 (16).
- Hook the Cooldown method table's `SetCooldown`; only cooldowns whose parent is a bar button. Bands: ≤5 s `%.1f` red, ≤60 s seconds yellow, ≤3600 `Nm`, else `Nh`. Tests `cooldown_text_bands`, `cooldown_text_only_on_action_buttons`, `cooldown_under_min_hidden`.

### Task 6: GCD indicator
- Our StatusBar `BetterMoPFramesGCD`, movable `gcd` skin ("screen"), default above `CastingBarFrame`, 4 px high, 200 wide, colour (1,0.7,0); spell 61304 on `SPELL_UPDATE_COOLDOWN`; shown only while the GCD runs and in the editor. Setting `enabled` (on). Tests `gcd_bar_follows_spell_cooldown`, `gcd_off_stays_hidden`.

### Task 7: Options and docs
- Buttons page under Action bars; a line saying why the skin is off when Masque is loaded. CLAUDE.md, NOTICE, rulings. Owner check (client restart: new media).
