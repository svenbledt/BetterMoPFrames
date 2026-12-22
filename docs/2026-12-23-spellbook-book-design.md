# DragonUI spellbook, full replacement: design (2026-12-23)

Owner's call (2026-12-23): replace the restyled 5.4.8 book with DragonUI's own book (`modules/spellbook/`, MIT,
NeticSoul) for parity, a two-page spread with search and filters. Supersedes the "restyle, not replace" ruling in
`docs/2026-12-22-spellbook.md`; that restyle stays for Blizzard's book where it is still shown (below).

## What gets built

- A new book window, ported from DragonUI's `book_*.lua`: 1618 x 883 two-page spread (809 one-page mode), 3 x 9
  cards per page, section headers, page corner / pager with page-turn sound, mouse-wheel paging, scale setting.
- Secure core like DragonUI's `book_secure.lua`: a fixed pool of `SecureActionButtonTemplate` cards placed by
  restricted snippets from per-category/page/slot attributes, so opening, paging, tab switches, casting and dragging
  all work in combat. Attributes are written only out of combat; a dirty book rebuilds on `PLAYER_REGEN_ENABLED`.
- Categories for 5.4.8: General (spell tab 1), Class (spec tab, plus every tab with `offSpecID == 0` beyond tab 1),
  Pet (`BOOKTYPE_PET`, only when the player has a pet spellbook). Off-spec tabs are not shown (not castable).
- Search box and filters (DragonUI's `book_catalog.lua`): search by name, hide passives, hide unlearned. Unlearned
  means 5.4.8's own `FUTURESPELL` entries (with their level), not DragonUI's 3.3.5 trainer table.
- Cards: DragonUI's card look (icon frame, back plate, hover ring, "not on any bar" glow `highlightUnbound`),
  cooldown, passive marker, flyouts (secure `type = "flyout"` if 18414's SecureTemplates support it, proven first),
  pet autocast toggle on right click.
- Opening: the keys bound to `TOGGLESPELLBOOK` / `TOGGLEPETBOOK` and the spellbook micro button open the new book
  (DragonUI's `book_access.lua`: override binding clicks and a catcher over the micro button), Escape closes it.
- A "Professions" bottom tab (and a "Blizzard book" button) opens Blizzard's `SpellBookFrame` out of combat for
  professions, core abilities, what has changed, guild perks; Blizzard's book keeps the existing restyle.
- Options: module on/off (off = Blizzard's book exactly as today), one-page mode, scale, hide passives, hide
  unlearned, highlight unbound. Profile stores only changed values; no saved-shape migration needed (new keys).

## Not built

- Ranks and the rank selector (no spell ranks on 5.4.8), DragonUI's `trainerdata.lua` (3.3.5 AzerothCore data).
- Clique integration (Clique is not installed here; DragonUI's hook only matters with it loaded).
- Off-spec tabs in the new book (Blizzard's book still shows them).

## Rules

- Every restricted-environment function and secure template feature used is proven in 18414's FrameXML
  (`RestrictedEnvironment.lua`, `SecureHandlers.lua`, `SecureTemplates.lua`) before use; names go in
  `tools/api548.txt` and `UnitFrames/Names.lua`.
- Blizzard's `SpellBookFrame` and its protected buttons are never written to by the new book.
- Art: DragonUI `Textures/Spellbook/` is PentSec's contributed retail art (see its THIRD_PARTY_NOTICES line 43);
  prefer DragonflightUI's `Spellbook-Page-1/2.blp` / `Spellbook-Parts.blp` cuts, credit in `Media/NOTICE.md`.
- Needs a client restart (new files) and in-game proof: cast, drag, page, search in and out of combat.
