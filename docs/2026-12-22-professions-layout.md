# Professions window contents (2026-12-22, branch `port/professions-layout`)

The part of DragonUI's `modules/professions/` (3.3.5a, MIT, NeticSoul) that `docs/2026-12-22-maps-port.md` deferred:
the crafting page inside the window. Chrome and side tabs were already done (`Professions/Professions.lua`).

## Done
- `Professions/Art.lua` (`ns.ProfessionsArt`): the `prof_atlas.lua` cells the page uses, plus `prof_art.lua`'s
  three-slice, nine-slice, clip and sheet-shade helpers. New art: `ProfessionsUI2.tga`, `Fills.tga`, `Backdrop1.blp`,
  `CardBase.blp` (DragonUI's repack of Blizzard's WoW Forever art; `THIRD_PARTY_NOTICES.md` `Professions/` row).
- `Professions/Layout.lua` (`ProfessionsUI.layout`, option `layout`):
  - backdrop: `bg-crafting` over the window, cut to its proportions; stock `Bg`, `TradeSkillFrameInset`, the
    horizontal divider, expand tab, scroll-bar tracks and detail header hidden by alpha;
  - rows `TradeSkillSkill1..8`: retail header bar with its own +/- on the right, recipe hover and selected bars,
    DragonUI's skill-up pips (high/medium/low); Blizzard's difficulty text colours stay;
  - details card: parchment and `insideframe` border on `TradeSkillDetailScrollFrame`, round product icon in the
    ring frame or its quality ring, reagent quality frames on `TradeSkillReagent1..8`;
  - favourites: right-click a recipe row, or the star after the recipe name; a gold star marks favourite rows.
    Saved per character and profession in `BetterMoPFramesDB.recipeFavorites[realm][character][profession]`
    (account data outside profiles, like `owned`; additive, no migration). None for linked recipe lists.
- `Professions/RankBar.lua` (`ProfessionsUI.rankbar`, option `rankbar`): the retail bar, bg and border over
  `TradeSkillRankFrame` at its 236 px width, the profession's own fill and flare, easing to a new rank in 0.5 s, the
  flare fading when the rank is maxed, "Alchemy 500/600" text. Refreshed on `SKILL_LINES_CHANGED` and
  `TRADE_SKILL_UPDATE` too, because the rank frame's XML binds `SKILL_LINES_CHANGED` to the unhooked
  `TradeSkillFrame_Update`.
- Only `hooksecurefunc` on `TradeSkillFrame_Update` / `TradeSkillFrame_SetSelection` and `HookScript("OnClick")` on
  the rows. No Blizzard widget is re-parented, moved or resized; `TradeSkillCreateButton`, Create All, the count box,
  search, filter and link buttons are untouched. Nothing is written onto Blizzard frames (state in weak tables).

## Rulings
- Ruling: the window keeps Blizzard's 338 x 424 size and its stacked list-over-details layout instead of DragonUI's
  673 x 594 side-by-side page — the list is Blizzard's 8 fixed `TradeSkillSkill` rows driven by `TRADE_SKILLS_DISPLAYED`
  and a FauxScrollFrame; more rows means writing Blizzard globals (taint) or replacing the list, and a bigger frame
  would only add empty space — cost if wrong: the page is smaller and denser than retail's.
- Ruling: Blizzard's rows are restyled, not replaced, so DragonUI's "Favorites" group at the top of the list is not
  possible; favourites are starred in place — cost if wrong: no favourites-first list.
- Ruling: favourite toggling is a plain right-click (and the details star), not DragonUI's context menu — a
  `UIDropDownMenu` from our code would taint Blizzard's dropdowns — cost if wrong: no menu, one click toggles.
- Ruling: recipe rows keep Blizzard's difficulty text colours (orange/yellow/green/grey) and add DragonUI's pips;
  DragonUI draws all recipe names in one neutral colour — the task asked for difficulty colours.
- Ruling: recipe tracking is not ported — 5.4.8 has no recipe tracking API, DragonUI's own tracker block has no
  counterpart, and a `WatchFrame_AddObjectiveHandler` hook would run our code inside WatchFrame_Update and taint the
  quest item buttons — cost if wrong: no tracked reagents in the objective tracker.
- Ruling: DragonUI's rank-bar flipbook (`FxAdd*`/`FxMod*`, about 41 MB of BLPs) is not shipped; the bar animates by
  easing the fill and fading the flare — cost if wrong: no shimmer while the bar moves. To add it: the 68 sheets to
  the manifest plus DragonUI's `FillAnim` table and frame stepping in `RankBar.lua`.
- Ruling: the card's profession drawings (`Drawings*.blp`) are not shipped: DragonUI draws them 228 px down a
  484 px card, below the 174 px the stock detail pane shows — cost if wrong: plain parchment.
- Ruling: the cooldown line, required tools, description and product name are Blizzard's own text, unrestyled
  (DragonUI does not restyle them either).
- Ruling: DragonUI's search box, filter button, scroll bar and Create button skins are not ported: they replace or
  re-parent stock widgets that drive Blizzard's server-side filters — cost if wrong: stock 5.4.8 controls.
- Ruling: load-on-demand `Blizzard_TradeSkillUI` names are in `tools/api548.txt` (FrameXML-18414) but not in
  `UnitFrames/Names.lua`: the login probe would report them missing before the addon loads.

## In-game checks
1. Open a crafting profession: backdrop, header bars with +/-, pips, hover, selected bar; collapse/expand headers.
2. Select recipes: round product icon and ring colour (green/blue/purple item, grey for an enchant), reagent frames.
3. Create and Create All, the count box and +/- buttons; a craft with skill-up: the bar eases, the text updates.
4. Right-click a recipe and click the details star: star toggles; `/reload` keeps it; another character has none.
5. Shift-click a recipe row still links it; a linked recipe list (someone else's) has no stars.
6. Options: "Retail recipe list…" and "Animated rank bar" off restore the stock look without `/reload`.
7. `/console taintLog 1`, craft in and out of combat: no `ADDON_ACTION_BLOCKED` naming BetterMoPFrames.
