# BBF package C: castbars (2026-12-23)

BetterBlizzFrames' castbar features, written fresh for 5.4.8 as options on the existing castbar
skins (`UnitFrames/Skins/Castbars.lua`). Behaviour lives in `UnitFrames/Skins/CastbarFeatures.lua`.
BBF was read for the feature list and defaults only.

## Where each option lives
- Target and Focus castbar pages: interrupt cooldown colour, interrupt cooldown icon, interrupt range
  colour, edge highlight, recolour between edges, edge start/end seconds, cast target text, highlight
  casts on me, detach from frame, raise strata, show tradeskill casts.
- Player castbar: cast target text (the player's target). Pet castbar: show pet casts.
- Party castbars (new page): show party castbars, cast target text, highlight casts on me, plus the
  usual width/height/icon/timer/offset rows.

Defaults follow BBF: tradeskill casts and raised strata on, everything else off.

## 5.4.8 facts used
- `CastingBarFrame_OnLoad(bar, unit, showTradeSkills, showShield)` (FrameXML-18414 CastingBarFrame.lua):
  target/focus spellbars pass `showTradeSkills = false`, so tradeskill casts are just that flag set true.
- `PetCastingBarFrame` exists but `PetCastingBarFrame_OnLoad`/`UNIT_PET` set `showCastbar` to
  `UnitIsPossessed("pet")`. "Show pet casts" keeps `showCastbar` true after each `UNIT_PET`.
- Party member frames have no castbar. `BetterMoPFramesPartyCastbar1..4` are made at ADDON_LOADED from
  Blizzard's `SmallCastingBarFrameTemplate`, parented to `PartyMemberFrame<i>`; the template's player-unit
  events are unregistered and `CastingBarFrame_OnLoad(bar, "party<i>", false, true)` re-binds them.
- `UnitCastingInfo` returns notInterruptible 9th, `UnitChannelInfo` 8th; no spell ID, no cast target.
- `IsSpellInRange` takes the spell name on this client (ID support is later); `IsSpellKnown(id)` filters.

## Interrupt spells (spellwork-548, effect INTERRUPT_CAST or its trigger)
1766 Kick, 2139 Counterspell, 6552 Pummel, 47528 Mind Freeze, 57994 Wind Shear, 96231 Rebuke,
106839 Skull Bash (dummy that triggers 93985), 116705 Spear Hand Strike, 147362 Counter Shot,
34490 Silencing Shot, 78675 Solar Beam, 132409 Spell Lock (Grimoire of Sacrifice).
Warlock pet interrupts (19647 Spell Lock, 115781 Optical Blast) are pet-book spells; their cooldown
cannot be read by player spell ID, so warlocks without Grimoire of Sacrifice get no interrupt colour.
A cooldown of 1.5 s or less is the global cooldown and counts as ready.

## Rulings
- Cast target = the caster's current target (`<unit>target`): 5.4.8 has no spell-target API.
- Casts-on-me highlight reuses the castbar flash glow art from Media/, tinted red (BBF's retail atlas is
  not ours to use and has no 5.4.8 equivalent).
- Detach rewrites the saved point to UIParent at the bar's current spot; turning it off restores the
  default anchor. The Offset X/Y sliders keep their ±100 range; drag in the editor for larger moves.
- Party castbars sit to the right of each party frame (BBF centres them on the frame); movable together.
- Pet casts reuse the stock pet castbar at its existing position instead of a second bar under the pet frame.
