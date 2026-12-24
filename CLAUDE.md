# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

BetterMoPFrames: a full interface addon (unit frames, action bars, castbars, auras, minimap, chat, bags and the rest) for the **5.4.8 client, build 18414, `## Interface: 50400`**. It is written from scratch against the real 5.4.8 API.

It is **not a compat layer**. It does not depend on `../MoPCompat548`, does not shim retail APIs, and does not port retail code. When a retail feature has no 5.4.8 API behind it, build it from what 5.4.8 does have, or leave it out.

The folder sits live in the client's `Interface/AddOns`, so `/reload` in game loads the working tree. New *files*, whether listed in the TOC or added to `Media/`, need a client restart, because 5.4.8 reads addon folders only at launch. A texture file added after launch draws as a solid green square. Saved data, including `Dev/Probe.lua` results, is written to `..\..\..\WTF\Account\ZALACAR\SavedVariables\BetterMoPFrames.lua` on `/reload` or logout. Read it from there instead of asking for chat pastes. It is its own git repo (branch `main`), nested in the AddOns repo, which ignores it. Commit here, never in the parent.

## Design decisions (owner's calls, 2026-12-21)

- **Restyle Blizzard's frames; do not replace them.** Reposition, reskin and extend the stock 5.4.8 unit frames and action bars, as BetterBlizzFrames does, rather than building new secure frames and hiding Blizzard's. Exception (owner, 2026-12-22): where DragonUI replaces a Blizzard frame, a replacement is allowed too. When unsure, match the references (DragonUI, DragonflightUI, BetterBlizzFrames).
- **Retail-inspired look**, a Dragonflight-style layout like DragonUI's.
- **Art is Blizzard's retail art**, copied from DragonflightUI's cut textures (fall back to DragonUI's) into `Media/`, with a credit in `Media/NOTICE.md`. The repo is public on GitHub with this art included (owner's call, 2026-12-21; a takedown notice is the accepted risk). Pieces missing from both are extracted from the owner's Battle.net install. MoP class resources keep the 5.4.8 client's own art. Copy only Blizzard art, never code.
- **Positions are this addon's own.** Blizzard's drag/unlock for restyled frames is turned off.
- **Profiles store only the values the player changed.** Skin and look defaults stay in code.
- **Build order starts with unit frames**: player, target, focus, party, with health, power, portraits, castbars and auras.

## Reference sources (read, never copy)

- **BetterBlizzFrames 2.2.6** (`C:\Users\Admin\Downloads\BetterBlizzFrames-v2.2.6.zip`, a 5.5.4 build). `BetterBlizzFrames_Mists.toc` lists the MoP-Classic path: `classics/` plus `shared/`. License is **All Rights Reserved**: use it for the feature list and observed behaviour only. No code, locale strings or media.
- **DragonUI** (`github.com/NeticSoul/DragonUI`, 3.3.5a, MIT). Use it for scope and layout ideas: `DragonUI/modules/` is its feature list. Its `Textures/` mix Blizzard art with third-party work. Read `THIRD_PARTY_NOTICES.md` before copying any file.
- **DragonflightUI** (`github.com/Karl-HeinzSchneider/WoW-DragonflightUI`, MIT, supports MoP Classic 5.5). This is the primary art source, and also a reference for how a MoP client's frames (class resources and the rest) get re-anchored.

Both target other clients. An API call in either one proves nothing about 5.4.8.

Exception (owner's calls, 2026-12-21): DragonUI is MIT and its code may be copied, with credit.
- The options UI draws retail's Settings panel (owner, 2026-12-22: DragonUI's ForeverUI kit is gone). `Options/Kit.lua` (`ns.Kit`) cuts its pieces from the retail client's own sheets in `Media/Settings/` (manifest `retail:` lines, `tools/extract_retail.ps1`). Only `Options/Widgets.lua` (`ns.W`) and the window call it. The editor's Edit Mode boxes are `Options/EditBoxArt.lua` (DragonUI, MIT).
- The rest of the UI (minimap, action bars, chat, bags, micromenu, tooltip, ...) is built by porting DragonUI modules one at a time: each checked against 5.4.8, wired into this addon's profiles (only changed values, `schemaVersion`) and editor, and credited. Our unit-frame engine, settings and editor stay; DragonUI's core, AceDB profiles and editor are not adopted. Extract them under `/reference/`, which is git-ignored, or into the scratchpad.

## Commands

All run from the addon root. Lua 5.1 (`lua`, `luac`) and Node are on PATH.

| Task | Command |
|---|---|
| All offline tests | `lua tests\run_tests.lua` |
| One test file | `lua tests\run_tests.lua test_core` |
| 5.4.8 API lint, whole addon | `lua tools\apilint.lua` |
| API lint, one file | `lua tools\apilint.lua Core\Init.lua` |
| Comment budget sweep | `node tools\comment_budget.mjs` |
| Release zip into `dist/` | `python tools\package.py` |
| In game: options window | `/bmf` |
| In game: editor mode (drag frames, previews) | `/bmf edit` |

Run all three before claiming work is done. Offline tests prove logic only. Anything touching frames, layout, taint or events also needs an in-game `/reload` check, so say whether one was done.

**Releases.** `tools/package.py` packs the TOC's files, `Media/` and the licences, and drops `Dev/` from the packed TOC, so
nothing outside `Dev/` may depend on it. `.github/workflows/ci.yml` checks every push, runs the tests against the packed
copy too, and on a tag such as `0.0.1` publishes the zip as a GitHub release. The tag must equal the TOC's `## Version`.

## Architecture

- **The TOC is the module list and the load order.** Every file receives `local addonName, ns = ...`; `ns` is the shared private namespace. Nothing goes in `_G` except the SavedVariables `BetterMoPFramesDB` and names prefixed `BetterMoPFrames`, `SLASH_` or `BINDING_`. The API lint enforces this.
- **`Core/Init.lua` owns the lifecycle.** `ns:RegisterEvent(event, fn)` is the single event bus, one hidden frame for the whole addon. `ns:NewModule(name, defaults)` returns a plain table. At `ADDON_LOADED`, `ns:LoadDB()` binds each module's `mod.db` and then `OnInitialize` runs. At `PLAYER_LOGIN`, `OnEnable` runs.
- **`Core/Profiles.lua` owns saved data.** The shape is `BetterMoPFramesDB = { schemaVersion, profiles[name].modules[modName], characters["Char - Realm"] = { profile, bySpec, specProfiles[1|2] } }`. All characters on the account share one set of named profiles. Each character uses one profile, or with `bySpec` on, one per dual-spec group, switched on `ACTIVE_TALENT_GROUP_CHANGED`. `mod.db` is the active profile's slice for that module, with defaults filled in. Profile switch, copy and reset rebind every `mod.db` and call `mod:OnProfileChanged()`, so a module must re-read `self.db` there, never cache values out of it. User-driven changes are refused in combat. A spec-driven change waits for `PLAYER_REGEN_ENABLED`. Login re-settles the spec profile before `OnEnable`, without notifying.
- **Import/export** uses `!BMF1!` + LibDeflate print-encoding of a deflated LibSerialize payload. Exports drop values equal to the defaults. Imports are untrusted: only strings, numbers, booleans and tables with string or number keys survive, nesting is capped, and a newer `schemaVersion` is rejected. Imported data must never be executed, so there is no custom-code setting.
- **SavedVariables carry `schemaVersion`.** A change to a saved shape, or to an export payload, needs a migration keyed on it, because players' existing data and shared strings must survive.
- **`Libs/`** holds LibStub (public domain), LibDeflate (zlib), LibSerialize (MIT), CallbackHandler-1.0 (BSD) and LibSharedMedia-3.0 (LGPL 2.1). They are copied verbatim from the `WeakAuras` and `BigWigs` folders here, which already run on this client, and loaded first by the TOC. Never depend on another addon's copy (owner, 2026-12-23).
- **Fonts and bar textures go through `ns.Media`** (`UnitFrames/Media.lua`, LibSharedMedia): settings store media names (old file paths still resolve), `Media.Font(fallback)` / `Media.Bar(fallback)` give the addon-wide choice (`/bmf` → General → Fonts and textures), `Media.Use(fn)` re-applies on change. No hard-coded font or bar texture without it. Do not edit them. Replace a library only with a newer upstream copy.
- **Unit frames are data-driven skins.** `UnitFrames/Engine.lua` (`ns.UF`) applies skin tables from `UnitFrames/Skins/*.lua` to Blizzard's frames:
  - what a skin covers: hide stock regions, add `pieces`, and restyle `regions`, `bars` (power textures, colour) and `texts` (status format);
  - `variants` swap art by a `select(frame)` state, and `hooks` re-apply after the Blizzard function that undid the look;
  - placement (`scale`, `size`, `point`, with `$parent`, `$i` and `$prev`) goes through `ns.Secure` (`Core/SecureQueue.lua`), so in combat it waits for `PLAYER_REGEN_ENABLED`. `placeHooks` re-place after Blizzard moves a frame;
  - only values the player changed live in `overrides`.
  Aura icons are made on demand, so `UnitFrames/Auras.lua` hooks `TargetFrame_UpdateAuras` instead of using a skin.
- **Action bars (`ActionBars/`, ported from DragonUI) are skins on the same engine**, with extra skin fields:
  - `layout` lays `instances` out in a grid from `layout.columns` and `layout.spacing` (`Settings:RegisterLayout`);
  - `stack = { on = {keys...}, point }` anchors a bar to the first shown skin in `on`, so a hidden bar closes its gap. A dragged bar leaves the stack; Reset rejoins it. `watch` names the frame whose OnShow/OnHide restacks;
  - `span = { first, last }` gives the editor box of a row that is not `instances` (micro menu, bags). `placeWhen()` skips re-placing (vehicle, pet battle);
  - `module = "ActionBars"` skips the skin while `ns.ActionBars:Active()` is false: the General-page switch, or Bartender4/Dominos/ElvUI loaded.
  - 5.4.8's XP/reputation art is hidden by walking the bar's regions, since its names differ from 3.3.5's.
  - A skin with neither `frame` nor `instances` only holds settings: `buttons` carries every button option.
    `ActionBars/Buttons.lua` (`ns.Buttons`) styles all bar buttons in code (art queued out of combat, text any time),
    `Cooldowns.lua` hooks each button cooldown's own `SetCooldown`, `GCD.lua` is the movable `gcd` bar.
    Masque/ButtonFacade loaded: no button art, everything else stays.
  - `ActionBars/MicroArt.lua` (`ns.MicroArt`) draws retail micro buttons and bags in code and re-chains the shown
    micro buttons after `UpdateMicroButtons` (hidden ones leave no gap; skipped in vehicles and pet battles).
    The bag arrow toggles `bags` `options.collapsed`. On the target server the "?" is `MainMenuMicroButton` (Help hidden); its latency bar is hidden.
  - "Cast on key down" (`buttons` `keys.down`, off by default) writes 5.4.8's own `ActionButtonUseKeyDown` CVar,
    queued out of combat. No proxy buttons or override bindings: Blizzard keeps vehicle and pet-battle routing.
- **Minimap, chat and tooltip** (`Minimap/`, `Chat/`, `Tooltip/`) are modules `ns.MinimapUI`, `ns.ChatUI`, `ns.TooltipUI`,
  gated like `ns.ActionBars` (`Active()`: General-page switch, `Blocker()` for SexyMap/Prat/TipTac and others).
  Their skins (`minimap`, `chat`, `tooltip`) carry `module = "<Module>"`; the options window lists one section per
  entry in `MODULES` (`Options/Window.lua`). `guardDefault = true` (minimap) re-places the frame after a foreign
  `SetPoint` even when the player never moved it. Chat and tooltip art is drawn in code (no reference ships any).
  - Chat `url:` links are caught in `ItemRefTooltip.SetHyperlink`, where the client would raise "Unknown link type";
    the chat frames' own link handler stays Blizzard's (wrapping it tainted player-name menus). The copy window reads our own `AddMessage` history (300 lines since login).
  - The tooltip's default spot is `BetterMoPFramesTooltipAnchor` (movable `tooltip`), set in a post-hook on
    `GameTooltip_SetDefaultAnchor`. Spell IDs are skipped when another addon already shows the number.
- **Settings, options window and editor.**
  - A new setting is declared in the skin's `defaults` and registered with `ns.Settings` (`UnitFrames/Settings.lua`: group, kind, label). `RegisterMovable(skin, kind, label)` with kind `screen`, `attached` or `group` makes a frame draggable.
  - `ns.W` (`Options/Widgets.lua`) is the only adapter over the retail kit (`ns.Kit`). `ns.Rows` builds a setting row per registered entry. `Options/Window.lua` is `/bmf`.
  - `ns.Editor` (`Options/Editor.lua`) is `/bmf edit`: boxes over movable frames, drag/snap/nudge, a per-frame panel, closed in combat. `ns.Previews` shows Blizzard's empty party/boss/arena frames with dummy values while it is open (`docs/2026-12-21-editor-previews.md`).
  - Placed frames re-place after any foreign `SetPoint`, because stock code re-anchors without clearing and stretched moved frames.
- **Every Blizzard name a skin touches is listed in `UnitFrames/Names.lua`.** `RegisterSkin` refuses a name missing from it. `Dev/Probe.lua` checks the whole list at login and writes `probe = { present, missing }` to SavedVariables. Read it from there after a client restart; its header records the last result.
- **Art comes from `tools/media_manifest.txt`.** `node tools/fetch_media.mjs` clones DragonflightUI under `reference/` and copies the listed files into `Media/`. Skins name textures relative to `Media/`. `tests/test_skins.lua` fails on a texture that is missing or not in the manifest. To use new art, add a manifest line, then run the fetch.
- **`tests/run_tests.lua` loads the addon the way the client does.** It reads the TOC, loads each `.lua` file in a fresh `setfenv` world from `tests/wow_stub.lua`, and passes `("BetterMoPFrames", ns)`. Each test file returns `name -> function(load)`. Register new test files in the `TESTS` list. Grow the stub only with API the addon calls, behaving as verified in game.

## 5.4.8 API discipline

`tools/apilint.lua` lists every global each addon file reads or writes, using `luac -l`. It fails on:
- any read of a name in `tools/retail_only.txt`, which also gives the 5.4.8 replacement;
- any read of a name missing from `tools/api548.txt`, the allowlist;
- any write to a global outside the allowed prefixes.

A PostToolUse hook runs the lint on every edited addon `.lua` file.

Add a name to `api548.txt` only after proving it exists in this client, and note the source:
- in game: `/dump Name` or `/run print(type(Name))`, or a probe in the sibling `../MoPProbe548`;
- the client binary `../../../Wow-64-rebuffed.exe` (IDA database `.i64` alongside), where Lua C API names are registered as strings;
- `../MoPCompat548/tests/measured-*.txt` holds past in-game measurements;
- the client's own FrameXML for build 18414: tekkub/wow-ui-source commit `86e516d0` ("Build 18414"), fetched into the git-ignored `reference/FrameXML-18414/` (owner, 2026-12-22). Also list such names in `UnitFrames/Names.lua` so the login probe confirms them.

These are **not** proof: retail docs, wiki pages without a patch note, BBF or DragonUI code, and anything MoPCompat548 defines. MoPCompat548 is a shim, not the client.

The lint sees globals only, not methods. Known gaps:
- `Texture:SetColorTexture` is 7.0; use `SetTexture(r, g, b, a)`.
- `SetBackdrop` is native on 5.4.8 frames; no `BackdropTemplate`.
- Texture paths need backslashes. In this install, forward-slash paths drew as solid green.

Check any other method you are unsure of in game the same way.

**Combat lockdown.** Secure frames (action buttons, secure unit frames, anything built on a `Secure*Template`) cannot be created, moved, re-parented, shown or hidden while `InCombatLockdown()` is true. Queue those changes and apply them on `PLAYER_REGEN_ENABLED`. Never hook or replace Blizzard secure code paths in a way that spreads taint.

## Comment budget

At most **2 consecutive comment lines** anywhere except a file header (a run starting at line 1). `---@` annotations do not count. The rule covers `.lua`, `.xml` and `tools/*.mjs`, and `Libs/` is exempt. A PostToolUse hook (`tools/comment_budget_hook.mjs`, via `.claude/settings.json`) blocks edits that break it.

Comments state only the non-obvious *why*. Longer reasoning goes in a dated page under `docs/`, with a one-line pointer to it in the code.
