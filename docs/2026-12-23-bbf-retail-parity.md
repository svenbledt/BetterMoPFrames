# BetterBlizzFrames parity, phase 2: retail-only modules (2026-12-23)

Phase 1 (`2026-12-23-bbf-phase.md`, packages A–E) covered BBF's MoP-Classic build. This phase covers the modules BBF
ships only in its retail build. BBF code may be ported, credited as "Ported from BetterBlizzFrames, used with
permission". It is written for retail frames, so each feature is rebuilt on our engine (skins, `ns.Settings`,
profiles, editor) against 5.4.8, using BBF's options, defaults and numbers.

## Order

1. **Pixel border frames** (`noPortrait.lua` pixel mode + `shared/pixelBorderLayout.lua`): per frame a look
   choice "Retail art" / "Pixel border". Pixel: frame art hidden, portrait kept with a thin ring, flat bars in
   1 px black boxes on a 0.45 black background, health over power with a 1 px gap (player/target/focus 130×22 and
   130×8, ToT/pet 65×15 and 65×7 gap 3, party 100×22 and 100×8 gap 4), border size 1–3, per-group bar sizes.
   Name above the health bar, level beside it. Target and focus mirror the player.
2. **Phase-1 leftovers**: smooth bars, bigger health bars, mini focus frame.
3. **Small ports**: buff duration font, level text tweaks, swap status texts, party name position, party level,
   party target highlight, raid-frame pixel border, player dispel glow, target/focus combat swords, hide the
   minimap zone title, absorb text font, `/d` Darnassian.
4. **Medium**: health colours (custom friendly/neutral/hostile, NPC type, power colours, one class colour,
   party/raid background), healer indicator (arena spec, group role), Maelstrom Weapon points (spell 53817).
5. **Large**: big debuffs on portraits (our own CC list, 5.4.8 spell IDs), icon tweaks (move/scale icons,
   level, threat and status text inside each frame).

## Skipped (retail-only or against the retail look)

Classic frames, Camelot/bronze frames and buffs, classic minimap, retail big-health/no-mana layouts, druid
overcharges, Tip of the Spear, retail damage meter, 12.x health mirror, frame masks and party secure helpers,
new skull icon (5.4.8 already has it), pet happiness (gone since 4.1).

## Already covered

Absorb text (Indicators), legacy combo points and empty-point visibility (ClassResources), personal resource
(Extras/PersonalResource), minimap scale/position/calendar (Minimap + editor), retail textures (our skins),
centred and moved names (Settings).

## Progress and rulings

- Step 1 done: pixel border on player, target, focus, target-of-target, focus-target, pet, party (`UnitFrames/PixelBorder.lua`).
- Step 2: smooth bars done (`UnitFrames/SmoothBars.lua`; 5.4.8 has no StatusBar interpolation, so our own
  fill texture glides). Ruling: "bigger health bars" is covered by the pixel style's health height. BBF's
  version swaps in a classic-client art sheet that has no retail equivalent. Ruling: "mini focus frame" is not
  a BBF option; it was a slip in the phase-1 list. The focus page's Scale slider covers it.
- Step 3 (part): combat swords (target/focus), dispel glow (player, via the 5.4.8 RAID debuff filter, refreshed
  from `BuffFrame_Update` so UNIT_AURA stays off the shared bus), party level. Extended `Indicators.lua` and the
  party skin, no new module.
- Step 3 (rest): buff timer font (Buffs), swapped status text = a new text format "100% (5.3k)" (5.4.8's BOTH
  is one string, so there are no left/right texts to swap), raid target highlight (5.4.8's own aggro/target pieces
  and preset colours, no colour picker kind exists), raid pixel border, raid name alignment and height.
  Level text tweaks move to step 5 with icon tweaks (same BBF option set).
- Step 4 (part): bar colours on the Fonts and textures page, with a new `color` setting kind (swatch → 5.4.8
  ColorPickerFrame). They apply to bars whose Health colour is Class or Reaction; NPC melee/caster colours skipped
  (5.4.8 gives NPCs no role). One power colour applies to flat bar textures (retail art carries its own colour).
- Step 4 done: healer icon (group role, arena spec, own spec; others unknown on 5.4.8), Maelstrom Weapon pips
  (stock combo point art tinted blue, off by default, own UNIT_AURA frame only while on).
- Step 5 (part): big debuffs (`UnitFrames/BigDebuffs.lua`): own list of 5.4.8 aura IDs, each checked against
  the 5.4.8 spell data (Survival Instincts' real aura is 50322). No cooldown swipe (a Cooldown frame would draw
  over the frame art) and no interrupt lockouts (would need the combat log on the bus).
- Step 5 done: icon and level tweaks (`UnitFrames/IconTweaks.lua`): offsets ride on the last foreign placement
  (no drift); textures resize by size, text by font size (5.4.8 textures have no SetScale). BBF's ring scale and
  status-text moves are left out: the retail level ring does not exist here, status text has its own settings.
  BBF parity phase 2 is complete apart from these rulings.
