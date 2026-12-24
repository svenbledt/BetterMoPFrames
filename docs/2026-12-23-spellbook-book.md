# DragonUI spellbook, full replacement (2026-12-23)

Spec: `docs/2026-12-23-spellbook-book-design.md`. Code: `Spellbook/BookCatalog.lua`, `BookFrame.lua`, `BookCards.lua`,
`BookControls.lua`, `BookSecure.lua` (`ns.SpellbookBook`), ported from DragonUI's `modules/spellbook/` (MIT,
NeticSoul; `book_core`, `book_catalog`, `book_layout`, `book_frame`, `book_slots`, `book_bars`, `book_controls`,
`book_secure`, `book_access`). Tests: `tests/test_spellbook_book.lua`. Needs a client restart (new TOC files).

## What it does

- A 1618 x 883 two-page book (809 one-page), 3 x 9 cards a page, section headers, page corner, arrows, mouse-wheel
  paging, General / Class / Pet tabs on the wood strip, a search box.
- Secure core as DragonUI's: 54 `SecureActionButtonTemplate` slots placed by restricted snippets from per
  category/page/slot attributes. Keys bound to `TOGGLESPELLBOOK` / `TOGGLEPETBOOK` are taken by override binding
  clicks on a hidden secure toggle; a secure catcher lies over `SpellbookMicroButton`; Escape is bound to the close
  button while the book is shown. Opening, paging, tabs, casting and dragging all work in combat.
- Attributes are written only out of combat. Any change (`SPELLS_CHANGED`, talents, pet, options, search) marks the
  book dirty; the rebuild runs on the next frame out of combat, at `PLAYER_REGEN_DISABLED` (the last unlocked
  moment) or at `PLAYER_REGEN_ENABLED`.
- Options (`/bmf` → Windows → Spellbook, profile stores only changed values, no migration): "Use the DragonUI book"
  (default on), book scale (0.8), one page, hide passives, hide unlearned, and the shared unbound-spell glow.
- The glow is on by default (owner, 2026-12-24; DragonUI has it off). `SpellbookUI.IsOnBar` (`Spellbook/Cards.lua`)
  serves both books: action slots 1-120 by spell id and name, every spell a macro there can cast, and everything
  `GetShapeshiftFormInfo` lists (presences, forms, stances), since the stance bar always shows those.
  A slot event whose slot still holds the same action is dropped (macro modifiers fire one per key press); real
  changes repaint once a frame, and only while a book is open.

## 5.4.8 forms used (all proven in 18414 FrameXML or the client binary)

- Reading: `GetNumSpellTabs`, `GetSpellTabInfo` (name, texture, offset, numSlots, isGuild, offSpecID),
  `GetSpellBookItemInfo` (SPELL / FUTURESPELL / FLYOUT / PETACTION), `GetSpellBookItemName`,
  `GetSpellBookItemTexture`, `IsPassiveSpell`, `GetSpellAvailableLevel`, `HasPetSpells` + `PetHasSpellbook`
  (as `ToggleSpellBook` checks), `GetSpellAutocast`. All from `SpellBookFrame.lua`.
- Secure: `SecureHandlerSetFrameRef`, `SecureHandlerExecute`, `SecureHandlerWrapScript` (pre-body
  `self,button,down`, `owner` = header), `_ondragstart` via `SecureHandlerDragTemplate`, `RegisterStateDriver`;
  restricted `GetBindingKey`, `PlayerInCombat`, `SecureCmdOptionParse`, handle `SetBindingClick` / `ClearBindings` /
  `CallMethod`. From `SecureHandlers.lua`, `RestrictedEnvironment.lua`, `RestrictedFrames.lua` (fetched from
  wow-ui-source 86e516d0; the local `reference/FrameXML-18414/` lacks them). Action types `spell`, `macro`,
  `flyout` from `SecureTemplates.lua`. `[vehicleui]` / `[petbattle]` are strings in `Wow-64-rebuffed.exe`.

## Rulings (why; cost if wrong)

1. **Professions is the book's own fourth page** (owner, 2026-12-23: the old secure-macro tab opened Blizzard's
   book over this one). One section per `GetProfessions()` index, titled "Name (rank/max)", its spells read from
   `BOOKTYPE_PROFESSION` at `GetProfessionInfo`'s offset and cast by id like class spells, so crafting needs no
   write to `SpellBookFrame.bookType`. The professions key (`TOGGLEPROFESSIONBOOK`) clicks the toggle with the
   middle button. No rank bar, unlearn button or Archaeology/Fishing extras; Blizzard's page is swapped for ours
   only when the player has a profession. Cost if wrong: a profession spell that only works from Blizzard's
   button; then open it through Blizzard's book (`/bmf` book off).
2. **Blizzard's book is swapped only on its own OnShow with the spell, pet or professions page**, a frame later, out of combat.
   Core Abilities and What Has Changed stay Blizzard's; switching to Blizzard's Spellbook tab inside
   an open Blizzard book is left alone, so off-spec tabs stay reachable. Cost: none known.
3. **Class = every tab after General with `offSpecID == 0` and not `isGuild`.** Off-spec tabs cannot be cast;
   guild perks are passive and stay in Blizzard's book.
4. **Unlearned = 5.4.8's FUTURESPELL entries**, shown grey after the learned ones of their tab with "Level N".
   DragonUI's trainer table (3.3.5 AzerothCore data) is not ported; neither are ranks or the rank selector.
5. **Player spells cast by spell id** (`CastSpellByID` via `type=spell`), pet abilities by name, flyouts as
   `type=flyout` (`SpellFlyout:Toggle`, direction RIGHT). Cost if wrong: a talent-replaced spell might cast its
   base form; then cast by name instead (one line in `BookCatalog.lua`).
6. **Drag**: in combat the secure `_ondragstart` returns `"spell", id`, which 18414's `PickupAny` turns into
   `PickupSpell(id)`. Out of combat a plain hook runs Blizzard's own `PickupSpellBookItem(index, book)`. Pet
   abilities and flyouts drag out of combat only (no restricted pickup for them).
7. **Rebuild whenever dirty, open or not** (DragonUI rebuilds a closed book only on open), so a book first opened in
   combat is never stale. Cost: one coalesced rebuild per `SPELLS_CHANGED` burst out of combat.
8. **The whole root is scaled** (DragonUI keeps the frame at 1 and scales a content stage). Cards and secure slots
   then share one unit, so no stage-shift arithmetic; the metal frame scales with the book. Default book scale 0.8
   (DragonUI's), separate from the Blizzard book's scale; two pages drop to one when they would overflow the screen.
9. **Art reuses `Media/Spellbook/`** (DragonUI's PentSec cut, already credited): divider, list backplate, full page
   corner flipbook and pet autocast corners are new atlas cells on the same files. DragonflightUI's
   `Spellbook-Page-*.blp` were not added: same retail art, and a new media file costs a restart and a manifest line.
10. **Tabs** are drawn with the retail tab cells turned over (they hang from the wood strip), not
    `CharacterFrameTabButtonTemplate` (its OnClick targets CharacterFrame).
11. **Not ported**: the settings gear menu and the one/two-page red button (the options live in `/bmf`), "show all
    ranks", the action-bar pulse on hover (`MarkBars`), showing empty action slots while open (`showgrid` writes on
    action buttons), raising bars over the book while dragging, tab flash on a new spell, the pet autocast sparks
    (their texture is unproven on 5.4.8; the autocast corners pulse instead), Clique, ranks, trainer data.
12. **Passives keep the square icon frame** (as the restyle ruled: the round ring is NewEra talent art).

## Unproven on 5.4.8 (needs the in-game check, `docs/2026-12-23-morning-checks.md` 22-25)

- Override binding clicks reach the hidden toggle with `RegisterForClicks("AnyUp")` (DragonUI's 3.3.5 setting): one
  press must open, not open-and-close. Same for Escape on the close button.
- `CastSpellByID(spellbook id)` casts talent-replaced spells as the action bar does.
- `PickupSpell(id)` from the combat drag puts the same thing on a bar as `PickupSpellBookItem`.
- `type=flyout` from our slot opens the flyout beside the card (`SpellFlyout` reparents to the slot).
- Profession spells cast by id from our slot (Tailoring opens its window; Fishing, Survey cast), and
  `PickupSpellBookItem(index, BOOKTYPE_PROFESSION)` drags them out of combat.
- `SpellbookMicroButton` keeps the rectangle the catcher copies after `ActionBars/MicroArt.lua` re-chains it.
- Book frame levels: cards, slots and tab catchers must stack as listed in `Book.LEVEL`.
- Self-cast: `checkselfcast` and the `self-` prefix with the SELFCAST modifier.
