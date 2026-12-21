# Media notice

The textures in this folder are World of Warcraft user-interface artwork, © Blizzard Entertainment, Inc. They are not covered by any licence of this addon. They are included only so that BetterMoPFrames can display them inside World of Warcraft. The addon is for personal use and for friends, and is not published.

A file that was cropped, repacked or re-encoded on the way here is still Blizzard's artwork.

## Where the files came from

`tools/media_manifest.txt` lists every file, its source path and the addon it was obtained through. `node tools/fetch_media.mjs` reproduces the copy.

| Folder | Obtained via |
|---|---|
| `Unitframe/`, `Unitframe2x/`, `Partyframe/`, `Bossframe/`, `Castbar/`, `Shared/`, `Editmode/` | DragonflightUI by Karl-Heinz Schneider (github.com/Karl-HeinzSchneider/WoW-DragonflightUI) |
| `ForeverUI/` | DragonUI by NeticSoul (github.com/NeticSoul/DragonUI): Blizzard's "WoW Forever" menu art, repacked by DragonUI |

The addons named here are credited as conduits, not as authors of the art.

The piece coordinates for the `ForeverUI/` sheets (the `ATLAS` table in `Options/Widgets.lua`) come from DragonUI's atlas files (`utils/forever_atlas_controls.lua`, `utils/forever_atlas_chrome.lua`), MIT License, © NeticSoul. DragonUI packed those sheets, so its table is the only exact record of where each piece sits.

MoP class resources (holy power, chi, shards, embers, demonic fury, eclipse, shadow orbs, runes) use the 5.4.8 client's own art in place and are not copied here.
