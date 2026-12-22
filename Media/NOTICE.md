# Media notice

The textures in this folder are World of Warcraft user-interface artwork, © Blizzard Entertainment, Inc. They are not covered by any licence of this addon. They are included only so that BetterMoPFrames can display them inside World of Warcraft. The addon is for personal use and for friends, and is not published.

A file that was cropped, repacked or re-encoded on the way here is still Blizzard's artwork.

## Where the files came from

`tools/media_manifest.txt` lists every file, its source path and the addon it was obtained through. `node tools/fetch_media.mjs` reproduces the copy.

| Folder | Obtained via |
|---|---|
| `Unitframe/`, `Unitframe2x/`, `Partyframe/`, `Bossframe/`, `Castbar/`, `Shared/`, `Editmode/`, `Micromenu/`, `Bags/`, `Minimap/` | DragonflightUI by Karl-Heinz Schneider (github.com/Karl-HeinzSchneider/WoW-DragonflightUI) |
| `Settings/` | The retail World of Warcraft client's own Settings panel sheets (`options`, `minimalsliderbar`, `minimalcheckbox`, `commondropdown`, `minimalscrollbar*`), extracted from a local install with `tools/extract_retail.ps1` and converted to TGA; piece coordinates from the client's UiTextureAtlasMember table |
| `ActionBars/` | DragonUI by NeticSoul: Blizzard's action bar sheets as repacked by pretty_actionbar (s0h2x); `uiactionbar2x_forever` cut by DragonUI from WoW Forever's end-cap sheet |
| `Nameplates/` | DragonUI by NeticSoul: its `Textures/Nameplates/Retail/` files, cut from Blizzard's retail nameplate and casting bar sheets (DragonUI `THIRD_PARTY_NOTICES.md`, "Retail nameplate artwork"); the atlas coordinates and slice layout in `Nameplates/Atlas.lua` are ported from DragonUI (MIT). `elite-icon.tga` and `rare-icon.tga` come from DragonUI's `Textures/Nameplates/`, whose source DragonUI does not record (owner's call to use them, 2026-12-22) |
| `Character/` | DragonUI by NeticSoul: its `Textures/CharacterPanel/` sheets (retail character panel ground, stat title bar and class crests, list headers), obtained by DragonUI via DragonUI_NewEra (DragonUI `THIRD_PARTY_NOTICES.md`). The atlas cells in `Character/PaperDoll.lua` and `Character/Lists.lua` are DragonUI's `utils/atlas.lua` (MIT). `Windows/uiframetabs.blp` (retail bottom tabs) via DragonflightUI |
| `Windows/` | Retail window chrome (`uiframemetal*`, `redbutton2x`, the tab sheet `uiframetabs`) via DragonflightUI by Karl-Heinz Schneider; the dialog and inset sheets (`uiframe-diamondmetal*`, `uiframe-inner*`, `uiframeinner`) via DragonUI by NeticSoul, which took them from DragonflightUI (DragonUI `THIRD_PARTY_NOTICES.md`). The atlas cells and nine-slice layouts in `Windows/Chrome.lua`, and the tab cells in `Collections/Tabs.lua`, are ported from DragonUI's `utils/atlas.lua` and `utils/nineslice.lua` (MIT) |
| `WorldMap/` | DragonUI by NeticSoul: its `Textures/WorldMap/` breadcrumb sheets (`navbar`, `navbar-tile`, `squarebuttons`), group pin circles (`whitecircle-raidblips`, `whitedotcircle-raidblips`), quest log ground (`questlog-background`) and side-panel toggle (`questcollapse`), cut from Blizzard's retail map sheets (DragonUI `THIRD_PARTY_NOTICES.md`, "World map artwork"); `poi-player` is retail's minimap player arrow from DragonUI's `Textures/Minimap/` (via pretty_minimap); atlas cells in `WorldMap/NavBar.lua` and `WorldMap/QuestPanel.lua` ported from DragonUI's `utils/atlas.lua` (MIT) |
| `Professions/` | DragonUI by NeticSoul: `ProfessionsUI.tga`, `ProfessionsUI2.tga`, `Fills.tga`, `Backdrop1.blp` and `CardBase.blp`, its repack of Blizzard's "WoW Forever" profession art (DragonUI `THIRD_PARTY_NOTICES.md`, `Professions/` row); the side tabs, recipe rows, details card, rank bar fills and page backdrop are drawn from them, their coordinates ported from DragonUI's `modules/professions/prof_atlas.lua` (MIT) |
| `Spellbook/` | DragonUI by NeticSoul: Blizzard's retail spellbook art (paper, ribbon, header strip, page corner, spell icon frames), cropped and re-encoded by PentSec for DragonUI (DragonUI `THIRD_PARTY_NOTICES.md`, `Spellbook/`); the atlas cells in `Spellbook/Spellbook.lua` are DragonUI's `utils/atlas.lua` (MIT). `spellbook-skilllinetab.blp` (retail side tab) via DragonflightUI by Karl-Heinz Schneider. The replacement book (`Spellbook/Book*.lua`, code ported from DragonUI under MIT) draws more cells of the same files: divider, list backplate, page-corner flipbook, pet autocast corners |
| `Dialogs/` | DragonUI by NeticSoul: `redbutton3slice` (retail's red panel button, from DragonflightUI / DragonUI_NewEra frame chrome), the quest-giver icons (`*questicon*`, via New Era by Ashgaroth; `repeatablequesticon` is retail's `DailyActiveQuestIcon`), `merchant-pack` and `commonicons` and the class dressing-room backdrops `DressingRoom/` (via DragonUI_NewEra), `dragonbreath.tga` (the dragon head of WoW Forever's elite dragon sheet with its jaw re-posed, plus two fire sprites DragonUI generated); `questbackgroundparchment` via DragonflightUI by Karl-Heinz Schneider. The red-button slices and the dragon animation are ported from DragonUI's `utils/redbutton.lua` and `modules/gamemenu_dragons.lua` (MIT) |
| `Minimap/border_buttons.tga` | DragonUI by NeticSoul: the addon-button ring, Blizzard art obtained via pretty_minimap (s0h2x) (DragonUI `THIRD_PARTY_NOTICES.md`, `Minimap/` row) |
| `XP/`, `Reputation/` | DragonUI by NeticSoul: DragonflightUI's experience and reputation art; `uiexperiencebar.blp` via pretty_actionbar / RetailUI |

`Minimap/` also holds retail's queue eye flipbooks (`groupfinder-eye-flipbook-*`) and the gold button ring
(`minimap-trackingborder`), from DragonflightUI's `Textures/`; the flipbook grids and rates in `Minimap/QueueEye.lua`
are DragonflightUI's `Mixin/LFG.mixin.lua` (MIT), the button layout in `Minimap/Rings.lua` DragonUI's (MIT).

The addons named here are credited as conduits, not as authors of the art.


MoP class resources (holy power, chi, shards, embers, demonic fury, eclipse, shadow orbs, runes) use the 5.4.8 client's own art in place and are not copied here.
