# Porting brief for DragonUI parity (2026-12-22, owner asleep)

Every agent porting a DragonUI (or DragonflightUI) module reads this and `CLAUDE.md` first.

## Owner's rules (verbatim where quoted)
- "we want full dragonui parity before we implement all bbf features".
- "the call if youre unsure is parity with the references (DragonUI DFUI or BBF)".
- "if dragonui replaces something youre allowed to do it like that too".
- Talents follow DragonflightUI ("talents will be dfui probably as it supports mop while dragonui doesnt").
- "no coauthor of claude in any commit". Commits are authored by the repo's configured git user; never add
  `Co-Authored-By` or any Claude trailer.
- Work on your own branch. Never merge, push, or touch `main`.

## Where things are (absolute paths; `reference/` is git-ignored, so worktrees don't have it)
- Main checkout: `D:/WoW/Whitemane/whitemane-18414/Interface/AddOns/BetterMoPFrames`
- DragonUI (3.3.5a, MIT, code may be copied with credit): `<main>/reference/DragonUI/DragonUI/`
  (`modules/`, `utils/`, `Textures/`, `THIRD_PARTY_NOTICES.md`)
- DragonflightUI (MIT, supports MoP Classic): `<main>/reference/WoW-DragonflightUI/`
- Blizzard's own 5.4.8 FrameXML, build 18414: tekkub/wow-ui-source commit
  `86e516d0bdadbab82bf2b65752038b7a1656eaef`. Fetch any file you need with
  `curl -sfL https://raw.githubusercontent.com/tekkub/wow-ui-source/86e516d0bdadbab82bf2b65752038b7a1656eaef/<path> -o <main>/reference/FrameXML-18414/<path>`
  (load-on-demand UIs live under `AddOns/Blizzard_*/`). Read it, never copy it. This is the authority on
  every 5.4.8 frame, region and function name; a name in DragonUI proves nothing about 5.4.8.

## How a port lands
- A module folder (e.g. `Spellbook/`), files listed in `BetterMoPFrames.toc` after `Tracker\Tracker.lua`.
  Module pattern: copy `Buffs/Buffs.lua` or `Tracker/Tracker.lua` (`ns:NewModule`, `Blocker()`/`Active()`,
  settings via `ns.Settings:Register`/`RegisterMovable`, install at PLAYER_LOGIN or on the load-on-demand
  addon's ADDON_LOADED, re-read settings on `ns.UF.Restyle` and `ns.UF.OnProfileChanged`).
- Options: add one entry to `MODULES` in `Options/Window.lua` with `tab = "windows"` (windows) or
  `tab = "ui"` (on-screen pieces). A module with no settings still gets an on/off switch there.
- Globals: every global read must be in `tools/api548.txt`. FrameXML-18414 names go on the line marked
  `# FrameXML build 18414` (append to that line or add a new line under it with the same comment). Also add
  the Blizzard frame/function names you touch to `UnitFrames/Names.lua` (static ones only; buttons made on
  demand are not listed) so the in-game probe confirms them at login.
- Art: add lines to `tools/media_manifest.txt` (format: `dragonui:<path> -> <Folder>/<file>   # source`),
  run `node tools/fetch_media.mjs` from the worktree root (it clones into `reference/` there; that's fine),
  credit in `Media/NOTICE.md`. Check DragonUI's `THIRD_PARTY_NOTICES.md` for where a texture came from;
  only Blizzard art (incl. RetailUI/DFUI cuts of it) may be used.
- Tests: `tests/test_<module>.lua`, registered in the `TESTS` list in `tests/run_tests.lua`; add your folder
  to `UI_DIRS` there. Fake only the Blizzard frames you touch, shaped as FrameXML-18414 builds them.
  TDD: write the test, watch it fail, then the code. Grow `tests/wow_stub.lua` only with API the addon calls.
- Before each commit, from the worktree root (PowerShell; bash has no lua):
  `powershell -NoProfile -Command "lua tests\run_tests.lua; lua tools\apilint.lua; node tools\comment_budget.mjs"`
  All three must be clean. Comment budget: max 2 consecutive comment lines except a file header at line 1.
- 5.4.8 traps: no `SetColorTexture` (use `SetTexture(r,g,b,a)`), no `SetAtlas` (use file + texcoords; DragonUI's
  atlas tables in `utils/atlas.lua` give the coords), backslashes in texture paths, no `BackdropTemplate`,
  `C_Timer` does not exist, secure frames can't be moved/shown in combat (queue via `ns.Secure:Run(key, fn)`),
  never replace Blizzard functions (hooksecurefunc / HookScript only, or build your own frame).
- Record every judgment call in your final report as `Ruling: <what> — <why> — <cost if wrong>`, and list
  what the owner must check in game.
