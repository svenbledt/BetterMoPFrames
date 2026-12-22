# Spellbook (`SpellbookUI`), 2026-12-22

Superseded for the spell and pet pages by DragonUI's own book (`docs/2026-12-23-spellbook-book.md`, option on by
default); this restyle stays for Blizzard's book wherever it is still shown (professions, core abilities, off-spec).

`Spellbook/Spellbook.lua` and `Spellbook/Cards.lua` give 5.4.8's own `SpellBookFrame` DragonUI's spellbook look
(`modules/spellbook/`, MIT, NeticSoul): retail metal chrome (`ns.Chrome`), the evergreen paper with ribbon, wooden
header strip and page corner, retail bottom tabs, retail side-tab backing, and DragonUI's spell cards (icon frame,
back plate, hover ring, trainer halo, "not on any bar" glow).

## Why restyle, not replace

DragonUI builds its own book of `SecureActionButtonTemplate` cards with secure paging snippets, because 3.3.5's book
had nothing to build on. 5.4.8's book has much more (spec tabs, core abilities, what has changed, professions, pet,
flyouts, off-spec greying, guild perks), all fed by Blizzard's own secure `SpellButton_OnClick` -> `CastSpell` and
`SpellButton_OnDrag` -> `PickupSpellBookItem` paths. A replacement would have to rebuild all of that and keep its
secure attributes in step out of combat. Restyling keeps every Blizzard code path, so casting, dragging, flyouts and
the professions and pet tabs keep working in and out of combat.

## Taint rules the code follows

- `SpellButton1..12` are protected (`SpellButtonTemplate` inherits `SecureFrameTemplate`). The addon only adds
  textures to them and sets alpha, texture and text colour on their regions. It never moves, sizes, shows or hides a
  button, never sets a script, and never writes a field onto a Blizzard object (`tests/test_spellbook.lua` guards
  every fake with a `__newindex` trap).
- The addon never calls `SpellButton_UpdateButton` or `SpellBookFrame_Update`. Those write `self.isPassive`,
  `offSpecID` and `SpellBookFrame.selectedSkillLine*`, which Blizzard's click and drag handlers read; called from
  addon code they would be tainted and casting would be blocked. Cards are painted in `hooksecurefunc` post-hooks
  and read what Blizzard just drew (icon shown, trainer frame shown, unlearned frame shown).
- The back plate's hover uses `HookScript("OnEnter"/"OnLeave")`, installed out of combat through `ns.Secure`.
- `SpellBookFrame` has protected children, so its scale goes through `ns.Secure` (applied after combat).

## Rulings

- Restyle (option b), not replacement: the closest DragonUI look with zero taint; replacement would rebuild 5.4.8
  features DragonUI never had.
- Blizzard's 2 x 6 grid and 550 x 525 frame stay; DragonUI's three-column flow is not copied, because moving the
  protected buttons is combat-locked and the frame size is set by `UIPanelWindows`.
- The professions tab keeps Blizzard's profession book pages: its rank bars and icons are laid out on that art.
- Settings kept from DragonUI's `database.lua`: `scale` (default 1, not DragonUI's 0.8, which shrinks its 1618 px
  book) and `highlightUnbound`. Dropped: `minimized` and `forceWide` (one fixed frame), `hidePassives` and
  `hideUnlearned` (would mean overriding `SpellBook_GetSpellBookSlot`, which taints), `rankSelector*` (no ranks
  on 5.4.8). Also not ported: search, trainer catalogue, Clique hooks, page-corner animation.
- Passive spells use the square icon frame: DragonUI's round ring comes from its NewEra talent art, not Blizzard's.
- The portrait stays Blizzard's spellbook icon (DragonUI's class icons are not confirmed Blizzard art).
- Off-spec names are a dark grey (0.38, 0.34, 0.30) instead of Blizzard's light grey, which is unreadable on paper.
- The pet autocast shine and flyout arrow stay Blizzard's.
- Turning the module off restores the art at once. Spell name colours come back with Blizzard's next update
  (any page turn or reopen), because the addon may not call that update itself.

## Check in game

See the in-game list in the port report; the essentials are casting and dragging from the book in and out of
combat, flyouts, the pet and professions tabs, and the tab widths with all five tabs shown.
