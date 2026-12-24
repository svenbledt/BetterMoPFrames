# BetterMoPFrames

[![CI](https://github.com/svenbledt/BetterMoPFrames/actions/workflows/ci.yml/badge.svg)](https://github.com/svenbledt/BetterMoPFrames/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/svenbledt/BetterMoPFrames)](https://github.com/svenbledt/BetterMoPFrames/releases/latest)

A retail-style interface for the **Mists of Pandaria 5.4.8 client (build 18414)**. It restyles Blizzard's own
frames to look like the modern game, and lets you move and tune them in an in-game editor.

It is written for 5.4.8 only. It does not work on retail or on MoP Classic.

## Install

1. Download `BetterMoPFrames-<version>.zip` from the [latest release](https://github.com/svenbledt/BetterMoPFrames/releases/latest).
2. Unzip it into `Interface/AddOns`, so that you have `Interface/AddOns/BetterMoPFrames/BetterMoPFrames.toc`.
3. Restart the client. `/reload` is not enough: 5.4.8 only finds new files at launch.

No other addon is needed.

## Commands

| Command | What it does |
|---|---|
| `/bmf` | Opens the options |
| `/bmf edit` | Editor mode: drag frames, with previews of party, boss and arena frames |
| `/bmf kb` | Keybinding mode: hover a bar button and press a key |

## What it covers

- **Unit frames:** player, target, focus, pet, party, boss and arena frames, castbars, auras and class resources.
- **Action bars:** main, side, pet and stance bars, micro menu, bag bar, experience and reputation bars, cooldown text.
- **Nameplates**, with castbars and auras.
- **Interface:** minimap, chat, tooltip, buffs, quest tracker, item level and quality borders, item counts on alts.
- **Windows:** bags, loot, character, spellbook, professions, world map, mounts and pets, quests, merchant, mail,
  guild, talents and more.
- **Small extras:** swing timer, queue timer, low health alert, personal resource bar, dark mode and others.

Every part except the unit frames has its own switch on the General page of `/bmf`.

**Profiles** are shared by all characters on the account. You can use one per spec, and share them as text strings.

## With other addons

A part turns itself off when an addon that does the same job is loaded, for example:

| Part | Steps aside for |
|---|---|
| Action bars | Bartender4, Dominos, ElvUI |
| Minimap | SexyMap, Chinchilla, ElvUI |
| Chat | Prat, Chatter, ElvUI |
| Tooltip | TipTac, TinyTooltip, ElvUI |
| Nameplates | Plater, TidyPlates, Kui Nameplates, ElvUI |
| Bags | Bagnon, ArkInventory, AdiBags, Baganator, ElvUI and others |

With Masque or ButtonFacade loaded, action buttons keep that addon's art.

## Report a problem

[Open an issue](https://github.com/svenbledt/BetterMoPFrames/issues) with the version (shown on the General page of
`/bmf`), what you did, what happened, any Lua error text and your other addons.

## Development

You need Lua 5.1, Node and Python 3. Run these from the addon folder:

```
lua tests/run_tests.lua         # offline tests
lua tools/apilint.lua           # only API that exists in 5.4.8
node tools/comment_budget.mjs   # comment length
python tools/package.py         # release zip in dist/
```

To release, set `## Version` in `BetterMoPFrames.toc` and push a tag with the same number. CI builds and publishes the zip.

## Credits

- [DragonUI](https://github.com/NeticSoul/DragonUI) by NeticSoul (MIT): many modules are ported from it.
- [DragonflightUI](https://github.com/Karl-HeinzSchneider/WoW-DragonflightUI) by Karl-Heinz Schneider (MIT): layouts and cut art.
- BetterBlizzFrames: many options, some code used with permission.
- Libraries: LibStub, CallbackHandler-1.0, LibSharedMedia-3.0, LibDeflate and LibSerialize.

## License

BetterMoPFrames' own code is under the [MIT License](LICENSE). That does not cover the game art in `Media/`, which
belongs to Blizzard Entertainment ([details](Media/NOTICE.md)), the bundled libraries, or code ported from other addons,
which keep their own terms. [LICENSE](LICENSE) lists them, and [Licenses/](Licenses) holds the texts.

This is a fan project. It is not affiliated with or endorsed by Blizzard Entertainment.
