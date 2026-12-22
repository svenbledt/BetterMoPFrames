# Media notice

The textures in this folder are World of Warcraft user-interface artwork, © Blizzard Entertainment, Inc. They are not covered by any licence of this addon. They are included only so that BetterMoPFrames can display them inside World of Warcraft. The addon is for personal use and for friends, and is not published.

A file that was cropped, repacked or re-encoded on the way here is still Blizzard's artwork.

## Where the files came from

`tools/media_manifest.txt` lists every file, its source path and the addon it was obtained through. `node tools/fetch_media.mjs` reproduces the copy.

| Folder | Obtained via |
|---|---|
| `Unitframe/`, `Unitframe2x/`, `Partyframe/`, `Bossframe/`, `Castbar/`, `Shared/`, `Editmode/`, `Micromenu/`, `Bags/`, `Minimap/` | DragonflightUI by Karl-Heinz Schneider (github.com/Karl-HeinzSchneider/WoW-DragonflightUI) |
| `ForeverUI/` | DragonUI by NeticSoul (github.com/NeticSoul/DragonUI): Blizzard's "WoW Forever" menu art, repacked by DragonUI |
| `ActionBars/` | DragonUI by NeticSoul: Blizzard's action bar sheets as repacked by pretty_actionbar (s0h2x); `uiactionbar2x_forever` cut by DragonUI from WoW Forever's end-cap sheet |
| `Nameplates/` | DragonUI by NeticSoul: its `Textures/Nameplates/Retail/` files, cut from Blizzard's retail nameplate and casting bar sheets (DragonUI `THIRD_PARTY_NOTICES.md`, "Retail nameplate artwork"); the atlas coordinates and slice layout in `Nameplates/Atlas.lua` are ported from DragonUI (MIT). `elite-icon.tga` and `rare-icon.tga` come from DragonUI's `Textures/Nameplates/`, whose source DragonUI does not record (owner's call to use them, 2026-12-22) |
| `Windows/` | Retail window chrome (`uiframemetal*`, `redbutton2x`) via DragonflightUI by Karl-Heinz Schneider; the dialog and inset sheets (`uiframe-diamondmetal*`, `uiframe-inner*`, `uiframeinner`) via DragonUI by NeticSoul, which took them from DragonflightUI (DragonUI `THIRD_PARTY_NOTICES.md`). The atlas cells and nine-slice layouts in `Windows/Chrome.lua` are ported from DragonUI's `utils/atlas.lua` and `utils/nineslice.lua` (MIT) |
| `Dialogs/` | DragonUI by NeticSoul: `redbutton3slice` (retail's red panel button, from DragonflightUI / DragonUI_NewEra frame chrome), the quest-giver icons (`*questicon*`, via New Era by Ashgaroth; `repeatablequesticon` is retail's `DailyActiveQuestIcon`), `merchant-pack` and `commonicons` and the class dressing-room backdrops `DressingRoom/` (via DragonUI_NewEra), `dragonbreath.tga` (the dragon head of WoW Forever's elite dragon sheet with its jaw re-posed, plus two fire sprites DragonUI generated); `questbackgroundparchment` via DragonflightUI by Karl-Heinz Schneider. The red-button slices and the dragon animation are ported from DragonUI's `utils/redbutton.lua` and `modules/gamemenu_dragons.lua` (MIT) |
| `XP/`, `Reputation/` | DragonUI by NeticSoul: DragonflightUI's experience and reputation art; `uiexperiencebar.blp` via pretty_actionbar / RetailUI |

The addons named here are credited as conduits, not as authors of the art.

The piece coordinates for the `ForeverUI/` sheets live in DragonUI's atlas files, vendored with its ForeverUI kit under `Options/ForeverUI/` (MIT License, © NeticSoul; see `Options/ForeverUI/NOTICE.md`).

MoP class resources (holy power, chi, shards, embers, demonic fury, eclipse, shadow orbs, runes) use the 5.4.8 client's own art in place and are not copied here.
