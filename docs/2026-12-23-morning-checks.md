# Morning check list (night of 2026-12-22, branch `buffs-tracker`, not merged)

Full client restart first: every port adds TOC files and media. Then `/console taintLog 1` and `/reload`.
Afterwards read `probe.missing` in `WTF\Account\ZALACAR\SavedVariables\BetterMoPFrames.lua`.

Each section's own list (more detail) is in the port's doc page under `docs/2026-12-22-*.md`.

## Must work (taint / combat)
1. Cast and drag spells from the spellbook, in and out of combat; flyouts; pet tab autocast; professions tab.
2. Equip by click and drag on the character panel, also in combat.
3. Bag item clicks in combat; open bags, character panel, Esc menu in combat: no "action blocked".
4. Profession side tabs cast the right profession; do nothing in combat.
5. Accept a party invite (with "auto accept" on, then off): the popup still works afterwards.
6. Esc menu → BetterMoPFrames button once in combat.

## Looks right
7. Buffs: layout, collapse arrow (collapse, expand: all icons return), debuffs, borders.
8. Quest tracker: placement, height, header art, arrows, "3/8 Name".
9. Retail window frame on Friends, PvE, PvP, Mail, Merchant, Talents, Macros, Journal, Pet Journal, Clock,
   Character, Spellbook, Professions, World map (windowed), Quest log, Taxi, Dress-up, Inspect, Trade, Game menu,
   Quest/Gossip; bags (shared frame over rock: check it fits the odd bag shapes).
10. Options `/bmf`: tabs don't overlap the title; Windows and Interface tabs list every module; "Extras" header.
11. Item quality rings and item level on bags, bank, character, merchant; no double ring on character slots.
12. Backpack: sort and sell-grey buttons don't overlap the money frame.
13. With Baganator (or Bagnon...) loaded: stock bags. With ElvUI: our window/buffs modules stand down.

## Older checks still open
14. Nameplates: targeting yourself shows no border on enemy plates; fill shrinks cleanly; micro talent flash sits
    on its button; combo points and totems.

## Dark mode (off by default)
15. General page → Dark mode on, `/reload`: frames, castbar borders, action-button borders, minimap border, window
    frames dark; icons, portraits, bar fills, glows, red close buttons not. Intensity/colour apply live; off restores.
    Decide: DragonUI leaves window frames bright; ours darkens them (drop one line in `DarkMode/Targets.lua` if not).
