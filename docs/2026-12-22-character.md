# Character window (`CharacterUI`), 2026-12-22

Port of DragonUI's `modules/characterpanel/` (MIT, NeticSoul) to the 5.4.8 `CharacterFrame`, with
DragonflightUI's `ChangeCharacterFrameCata()` (its MoP path) as the tie-breaker.

## Why restyle, not rebuild

DragonUI's ~8700 lines mostly build, for 3.3.5a, what 5.4.8 already ships: the Inset/InsetRight panes, the
stats sidebar (`CharacterStatsPane`), the three sidebar tabs, the titles pane, the equipment manager pane, the
spec portrait and the class-coloured "Level N Spec Class" line. Those stay Blizzard's and get DragonUI's look.
DragonflightUI on MoP only puts its portrait frame chrome on the window, so nothing it does is lost.

## What it does

| File | Piece |
|---|---|
| `Character.lua` | module, settings, `ns.Chrome.Apply(CharacterFrame, "PortraitFrameTemplate")`, dark body tint, portrait style |
| `Tabs.lua` | retail `uiframetabs` art on `CharacterFrameTab1-4`, chained so a hidden Pet/Currency tab leaves no gap |
| `PaperDoll.lua` | retail ground on the inset (paperdoll tab only), UI-Frame-Inner trim round the model, the stats pane (below), quality borders on slots, model backdrop colour and model controls |
| `Lists.lua` | retail collapsible header bars on reputation and currency headers; Dialog chrome on the faction detail and currency popups |

Everything is post-hooks (`hooksecurefunc`, `HookScript`) and regions of our own; stock art is hidden with
`SetAlpha(0)`. Nothing replaces a Blizzard function or script, so slot clicks, drag-equip and the tab buttons
stay Blizzard's.

## Stats pane (2026-12-24)

The first pass squeezed the 40 px title bar into 26 px over a faint crest and kept the stock scroll bar. It now has
the proportions of DragonUI's `sidebar.lua`:

- The class crest fills the pane at full strength (retail; DragonUI uses 0.55), at its native 197x355.
- Title bars are 40 px, rows 15 px, with retail's `UI-Character-Info-Line-Bounce` band on every second row.
- An item level headline leads (`options.itemLevel`), coloured by the mean quality worn. The General row stays:
  dropping it would mean writing to Blizzard's `PAPERDOLL_STATCATEGORIES`.
- The highest of strength, agility and intellect gets a class-coloured row, in place of DragonUI's spec table.
- `Kit.CreateScrollBar` mirrors Blizzard's bar, which stays the scroll frame's own at alpha 0.

- The thumb of `Kit.CreateScrollBar` is an unseen texture with the art inside. Art as the thumb drew at its native
  1024 px on the first open, because a bar shown that frame has no height yet; it is sized again on the next frame.
- Titles and equipment sets (`Lists.lua`) share the crest, gutter, row band and bar. Their panes are hybrid scroll
  frames, so the thin bar drives Blizzard's hidden slider rather than the scroll frame.

Blizzard's categories are kept, so collapsing, drag-sorting and rows other addons add still work. Its heights
(22 + 13 a row, 18 collapsed) are corrected in post-hooks on the five `PaperDoll*` layout functions.

## Rulings

- Slot frames stay stock: 5.4.8 already draws retail's `Char-Paperdoll-Parts` slot metal, which DragonUI ships
  only because 3.3.5a lacks it.
- Quality borders live here (DragonUI's `itemquality` glow) until `port/bags` (`Items/Quality.lua`) is merged;
  while that module is active with its character option on, this one draws nothing, so there is never a second ring.
- Reputation and currency keep Blizzard's lists (DragonUI draws its own). Its standing filter, "hide inactive" and
  "hide empty currencies" settings are therefore not ported: 5.4.8 already moves inactive factions to their own
  header and lists only discovered currencies.
- Not ported, no 5.4.8 equivalent or already stock: the Skills and Honor tabs (gone in MoP), `class_level_text`
  (5.4.8 colours it already), `skills_hide_maxed`, GearScore (a Wrath formula), DragonUI's own
  model-control strip art (the stock 5.4.8 strip stays; only show/reset-only/hide is ported).
- `grey_model_backdrop` maps onto 5.4.8's own grey: on is stock (`PaperDollBgDesaturate(1)` plus the race shade);
  off clears both after Blizzard sets them.
- The monk crest is the unlabelled cell of `characterinfoclasses-a` (row 2, column 1); it shows the monk emblem.
