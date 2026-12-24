# Morning check list (night of 2026-12-22, branch `buffs-tracker`, not merged)

Full client restart first: every port adds TOC files and media. Then `/console taintLog 1` and `/reload`.
Afterwards read `probe.missing` in `WTF\Account\ZALACAR\SavedVariables\BetterMoPFrames.lua`.

Each section's own list (more detail) is in the port's doc page under `docs/2026-12-22-*.md`.

## Must work (taint / combat) -- WORK
1. Cast and drag spells from the spellbook, in and out of combat; flyouts; pet tab autocast; professions tab.
2. Equip by click and drag on the character panel, also in combat.
3. Bag item clicks in combat; open bags, character panel, Esc menu in combat: no "action blocked".
4. Profession side tabs cast the right profession; do nothing in combat.
5. Accept a party invite (with "auto accept" on, then off): the popup still works afterwards.
6. Esc menu → BetterMoPFrames button once in combat.

## Looks right -- WORKS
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
15. General page → Dark mode on, `/reload`: unit frames, castbar borders, action-button borders, minimap border dark;
    icons, portraits, bar fills, glows and windows not (windows stay bright, as in DragonUI and BBF).
    Intensity/colour apply live; off restores.

## Added 2026-12-23 (each package's doc has its full list)
16. Combined bag window (Bags page, off by default): `docs/2026-12-22-bagster.md` — clicks in combat, bank, no stray
    Blizzard bag windows.
17. World map extras: `docs/2026-12-22-maps-port.md` — quest panel, zoom (enter combat while zoomed), arrow, pins.
18. Professions layout: `docs/2026-12-22-professions-layout.md` — Create/Create All still work, favourites.
19. BBF A unit frames (options on each frame page): centred names are now the default on player, target, focus.
20. BBF B auras: `docs/2026-12-23-bbf-auras.md`. C castbars: `docs/2026-12-23-bbf-castbars.md`.
    D party/arena: `docs/2026-12-23-bbf-party.md` (queue alarm with sound effects off). E misc: `docs/2026-12-23-bbf-misc.md`.
21. With "Show XP from completed quests" on: the quest log doesn't flicker and the tracker doesn't refresh twice a second.
22. Minimap queue eye and addon-button rings (client restart: new files and art): `docs/2026-12-23-minimap-eye-rings.md`.
    Queue for a dungeon: the retail eye at the minimap's lower left plays its intro, then searches; hover shows the
    mouseover eye; a proposal plays the found eye; right-click menu and the status tooltip are Blizzard's. No green
    eye or square border behind it. Addon buttons (BigWigs, AtlasLoot, BugSack) show the icon in a gold ring, in and
    out of the collector; drag one still works. Minimap page "Retail queue eye" / "Gold ring on addon buttons" off
    hands the stock look back live.
23. Nameplate castbar: the spell icon hangs under the bar's left end (not over the bar), the spell name runs beside it; both stay put across casts and target changes.
24. Main bar on page 2 (or any page with empty slots): every one of the 12 slots shows its empty background; drag a spell onto an empty slot and off again; no "action blocked" when the page changes in combat (stance/form swap).
29. Minimap collector: toggle has the gold ring over the dragon portrait; box slides open/shut; icons centred in their cells, square icons stay inside their rings, no stray backing behind WIM or any other button.

## DragonUI spellbook (new book, on by default; `docs/2026-12-23-spellbook-book.md`)
25. Client restart (five new files). `P` and the micro button open the new book; `Shift-P` (pet book key) the pet
    page; Escape and the red X close it. Then all of that again in combat.
26. Cast a spell (left and right click), a flyout (mage portals / hunter pets), Shift-click link into chat, shift-drag
    and plain drag onto a bar, in and out of combat. Pet: cast, right-click toggles autocast.
27. Page arrows, mouse wheel and the General / Class / Pet tabs, in combat. Search "fire", hide passives / unlearned
    (`/bmf` Windows → Spellbook), one-page mode, scale: the book shrinks to the screen.
28. Superseded by 40 (Professions is now the book's own page). Book option off: `P` opens Blizzard's book as before.
30. Quest greeting: accept quests from an NPC with several; the "Current Quests" icons are the retail ones right away (no stock or oddly cropped icon until reopening).
31. WIM with unread messages: the tinted disk and the count sit inside its gold ring (not spilling to the bottom-right). Details and other see-through icons have a dark disk behind them.
32. (confirmed 2026-12-23) Enemy nameplate channels (e.g. a caster mob channelling): the fill drains without its art squeezing, in the channel colour; shielded channels use the uninterruptible fill; normal casts unchanged.
33. Nameplates: no full-health plate drawn empty: kill a mob, walk past fresh ones and through a city (reused plates), all bars match their health.
34. Collections (Shift+P): Toy Box, Heirlooms and Appearances tabs wear the same retail tab art as Mounts and Pet Journal, in one strip 1 px apart; switching tabs keeps the selected look; turning "Retail tabs" off puts all five back to stock.
35. (confirmed 2026-12-23) Nameplate casts keep their art colour: normal casts gold, uninterruptible ones (shield shown, e.g. Crypt Crawler's Crypt Scarabs) grey-white, not green.
36. Uninterruptible enemy casts: the small shield sits where the spell icon is (icon hidden meanwhile), not under the bar.
37. (confirmed 2026-12-23) Enemy cast start: no single frame with the bar lower/wider and a big shield; the first frame already shows our layout.
38. (confirmed 2026-12-23) Guild window (J): retail frame like the other windows, guild emblem in the portrait ring (no square tabard around it), five retail tabs in one strip that stay laid out after reopening; "Retail frame on Guild" off restores the stock window and tab overlap.
39. World map with the quest list hidden (narrow): the folded-crumb button between World and the zone shows its gold "<" in full and opens the hidden levels on click.
40. **Spellbook Professions page.** New book: the Professions tab switches pages inside the book (no Blizzard book behind it); each profession is a section with its rank; clicking Tailoring/Smelting/Fishing opens or casts it, also in combat; the professions key opens and closes that page; Blizzard's Professions tab, opened any other way, turns into ours.
41. **Retail tabs on every tabbed window** (owner: "all of them"): Friends (4), Mail (2), Merchant (2), Dungeon finder (2), Talents (3, hunters 4), Inspect (4), besides Character, Guild, Collections. One strip 1 px apart under the window, selected tab taller; switching tabs, levelling past the talent/glyph levels and Mail on a trial account keep the strip; a window's check off in `/bmf` Windows puts its stock tabs back. PvP has no bottom tabs on 5.4.8.
42. **Shared media (client restart: new library files).** `/bmf` → General → Fonts and textures: the Font and Bar texture lists show SharedMedia's fonts and textures (and any other addon's); picking a font changes unit frame texts left on Default, action-bar hotkeys, counts and cooldown numbers, nameplate names, cast and aura text, item levels, aura timers; picking a bar texture changes the GCD bar, personal resource bars and the tooltip health bar. Per-frame Font / Bar texture lists (unit frame pages) and the XP bar texture list offer the same media. Old saved choices (Arial Narrow etc.) still apply.
43. **Breath / fatigue bar (client restart: new file and art).** Swim under water: the Breath bar has the retail castbar frame, a blue crafting fill, "Breath" at the left and "45 / 60" at the right; fatigue (far out at sea) the gold fill. Movable in `/bmf edit`; `/bmf` → Castbars → Breath and fatigue bars → "Retail castbar look" off gives the stock bar back.
44. **Map filter button and room for the breadcrumb (client restart: new art).** Windowed map: "Map Options" is now a round filter button right of the nav bar; it opens the same menu (quest objectives, digsites…). Northrend › Borean Tundra shows every crumb without the `<` fold. Fullscreen map: the stock Map Options box is back.
45. **Font / texture previews.** `/bmf` → General → Fonts and textures: each font in the list is drawn in that font, each bar texture shows a strip of itself; other menus (editor, profiles) show no strips.
46. **Options overview.** `/bmf` → Unit frames → Player: tabs Look / Text / Indicators / Visibility along the top of the page, each short, no row cut off under the tabs; Target adds the same. Short pages (pet castbar, minimap…) keep one list. The search box above the left list: type "flip" → results "Target > Indicators > Flip portrait" etc.; clicking one opens that page on that tab; clearing the box returns to the page you were on.
47. **Pixel-border frames (client restart: new file).** Also on target-of-target, focus-target and pet (65×15 / 65×7, 3 px apart) and party (100×22 / 100×8, 4 px apart). `/bmf` → Player → Look → Frame style "Pixel border": frame art gone; round portrait with a thin black ring; flat health 130×22 and power 130×8 in 1 px black boxes, 1 px apart, right of the portrait; name and level above the health bar. Target and focus: same, mirrored (bars left of the portrait). Width / heights / border size sliders work; power height 0 hides the power bar. Vehicle: no leftover art. "Retail art" brings the old look back. Report how the ring looks (it is a black disc one pixel larger than the portrait).
48. **Smooth bars (client restart: new file).** `/bmf` → Player (and Target, Focus) → Look → "Smooth bar changes": taking damage slides the health and power fills instead of jumping; health text still on top of the bar; switching target snaps straight to the new unit; works with Retail art and with Pixel border. Off: Blizzard's own fill is back.
49. **BBF small extras.** Target (and Focus) → Indicators → "Combat swords over the level": in combat the target's level becomes crossed swords, back to the number after. Player → Indicators → "Dispel glow": "Debuffs I can dispel" glows the frame in the debuff colour (e.g. blue for Magic on a priest), nothing for debuffs you cannot remove; "Any" glows for every typed debuff. Party → Indicators → "Show level": level at the portrait's lower left, "??" for skull-level.
50. **Minimap zone name / absorb font.** `/bmf` → Minimap → Visibility → "Show zone name" off hides the zone name above the minimap. Player → Indicators → Absorb amount: the shield number uses the frame's Font choice, outlined.
51. **Game menu border.** Escape: the retail diamond-metal border with the dark fill ending under its rail, no grey band or second frame round it.
52. **Buff timers / text order.** `/bmf` → Buffs → Text: Timer font, size, outline change the countdown under each buff; "Blizzard's" gives the stock look back. Any frame's text format "100% (5.3k)" puts the percentage first.
53. **Raid-style frames.** `/bmf` → Raid frames: Target highlight "Aggro frame" + colour Green tints the selected member's highlight; Style → Pixel border draws a black box round health and power (size 1–3); Text → Name alignment Centre and Name height move the names. All of it in a group, and after `/reload`.
54. **/d Darnassian.** Night elf (or anyone who knows it): `/bmf` → Chat → "/d speaks Darnassian" on, then `/d hello` in say, a whisper and a channel: the line arrives in Darnassian. A character without Darnassian gets a one-line notice.
55. **Bar colours.** `/bmf` → General → Fonts and textures → Bar colours tab: each swatch opens Blizzard's colour picker (Cancel gives the old colour back). With a frame's Health colour on Reaction or Class: "Own reaction colours" recolours friendly/neutral/hostile NPCs, "Colour NPCs by rank" colours bosses, rares, elites, minor mobs, "One colour for every class" paints all players one colour. "Raid-style frame background colour" tints the compact frames' background.
56. **Healer icon.** Player/Target/Focus → Indicators → "Healer icon on the portrait": a green cross on the portrait's outer top corner for group members with the healer role, arena healers (by spec), and yourself in a healing spec.
57. **Maelstrom Weapon.** Enhancement shaman: `/bmf` → Maelstrom Weapon (class resources) → "Show Maelstrom Weapon points": five blue pips under the player frame light with the buff's stacks, hidden at 0. Movable in `/bmf edit`.
58. **Big debuffs (needs a client restart: new file).** Player/Target/Focus/Party → Auras → "Big debuffs on the portrait": a stun, poly, fear, silence, root, immunity (Divine Shield, Ice Block...) or big defensive replaces the portrait, round, with a countdown (red under 3 s). Priority: immunity > CC > silence > defensive > root. "Big debuff timer" off hides the number.
59. **Icon tweaks (needs a client restart: new file).** Player/Target/Focus/Party → "Icon tweaks" tab: across, up/down and size for the level text and each icon (leader, PvP, raid marker, pet battle, quest, combat, role, ready check, out of range). Moving one several times and `/reload` must not make it creep; Reset puts it back.
60. **Extras tab (needs a client restart: new file `Options/ExtrasList.lua`).** `/bmf` has a last tab "Extras" holding every option that came from BetterBlizzFrames, grouped by where it came from (General, Unit frames, Castbars, Action bars, Interface...). The normal pages no longer show them (Player is back to Look/Text/Indicators/Visibility). Search finds both and says "Extras" for the BBF ones. DragonUI's extras header on the Interface tab is now "Utilities"; the nameplate "Extras" page is "Marks and click area".
61. **Retail options look (needs a client restart: new files and art).** `/bmf`, `/bmf edit` and the chat copy box use retail's Settings panel: metal frame, dark inner frame with the category column, gold selected row, minimal check boxes and sliders, retail dropdowns and thin scroll bars, red buttons. Check: nothing draws green (missing art), dropdown lists open and scroll with the wheel, sliders drag and step, tabs sit on the inner frame's top edge, the category banners fit the column.
62. **Gossip window ground (`/reload`).** Talking to an NPC: the window is solid everywhere (title strip, strip above the page, right of the page beside the scroll bar, bottom), only the parchment page in the middle. The old brown QuestBG page must not show either.
63. **Minimap addon-button ring (needs a client restart: new art).** The buttons in the minimap collector wear DragonUI's thin ring (23 px) instead of the thick gold tracking border; the toggle on the minimap rim keeps its gold ring. Nothing green.

## Spellbook glow (2026-12-24)

- **Spells on no bar glow.** Open the book: learned spells on no action bar pulse; passives, unlearned spells and everything
  on the stance bar (death knight presences, druid forms, warrior stances) do not. Drag one onto a bar: its glow stops.
  Spells named anywhere in a macro on a bar do not glow. Off: `/bmf` → Windows → Spellbook.
