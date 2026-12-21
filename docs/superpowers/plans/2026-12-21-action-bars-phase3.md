# Action bars phase 3: key-down casting — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use `- [ ]`.

**Goal:** A per-profile "Cast on key down" setting, off by default, that drives 5.4.8's own `ActionButtonUseKeyDown` CVar.

**Architecture:** Replaces the spec's secure proxy buttons. The 5.4.8 client registers the CVar `ActionButtonUseKeyDown` ("Activate the action button on a keydown", client binary strings) and the owner proved in game on 2026-12-21 that `/console ActionButtonUseKeyDown 1` casts while the key is held. Blizzard's own `ActionButtonDown` then routes vehicles, the override bar and pet battles, shows the pushed art while the key is held, and never edits bindings. So no proxies, no override bindings, no state driver and no separate key-press flash.

**Tech Stack:** Lua 5.1, WoW 5.4.8 API, offline stub tests.

**Spec:** `docs/superpowers/specs/2026-12-21-action-bars-design.md` (Phase 3), as amended by the in-game proof above.

## Global Constraints

- Off by default. Per profile; a spec-driven profile change re-applies it.
- Writes go through `ns.Secure` so a change in combat waits for `PLAYER_REGEN_ENABLED`.
- Module off (`ns.ActionBars:Active()` false): the CVar is never written.
- Saved bindings are never touched.

## Review Focus

1. Toggled or profile switched in combat: CVar written after combat. Test `key_down_waits_for_combat`.
2. Profile switch between on and off profiles. Test `profile_switch_sets_key_down`.
3. Module off or Bartender loaded: CVar untouched. Test `key_down_untouched_when_module_off`.
4. Bars other than the main bar (MultiActionButtonDown): owner check only.
5. Player set the CVar by hand before: our setting owns it from login on (ruling).

---

### Task 1: Key-down setting
- `buttons` default `keys.down = false`; entry `{ key = "keys.down", kind = "check", label = "Cast on key down", group = "keys", scope = "look" }`; group title "Key presses", shown on frame pages.
- `ns.Buttons:ApplyKeyDown()` → `ns.Secure:Run("buttons:keydown", SetCVar("ActionButtonUseKeyDown", on and "1" or "0"))` at login, on Set/Reset of `buttons`, on `OnProfileChanged`.
- Tests: `key_down_follows_setting`, `key_down_waits_for_combat`, `profile_switch_sets_key_down`, `key_down_untouched_when_module_off`.

### Task 2: Docs and owner check
- CLAUDE.md line, spec amendment note, rulings. Owner check: main bar and a multi bar cast on press, vehicle if available, turning it off restores key-up.
