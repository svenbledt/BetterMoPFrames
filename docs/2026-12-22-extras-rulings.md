# DragonUI extras port: rulings (2026-12-22)

Port of DragonUI's small on-screen modules (`modules/*.lua`, MIT, (c) NeticSoul) on branch `port/extras`.
Each ported feature is its own module (`Extras/*.lua`, or a minimap sub-feature) with a switch on the General
page and one options page under an "Extras" header. Defaults follow DragonUI's `database.lua`.

| DragonUI module | Here | Default |
|---|---|---|
| minimap_ping | `Minimap/Ping.lua` (minimap option) | on |
| minimap_collector | `Minimap/Collector.lua` (minimap option) | on |
| autoaccept | `Extras/PartyInvites.lua` | module on, friends/guild off |
| camera | `Extras/Camera.lua` | module on, max distance off |
| hp_low_alert | `Extras/LowHealth.lua` | on |
| altmoney | `Extras/AltMoney.lua` | on |
| auracooldowns | `Extras/AuraTimers.lua` | off |
| personalresource | `Extras/PersonalResource.lua` | off |
| swingtimer | `Extras/SwingTimer.lua` | off |
| keybinding | `Extras/KeyBind.lua` (`/bmf kb`) | on |
| keypress, rage_indicator | already in `ActionBars/Buttons.lua` (`keys.down`, `tint`) | - |
| noop, minimap_decorations, levelupenhance | skipped | - |

Format: `Ruling: what - why - cost if wrong`.

- Ruling: noop.lua skipped - it hides and re-homes 3.3.5 bar art for DragonUI's own bars; our action bars
  restyle Blizzard's - none expected.
- Ruling: minimap_decorations.lua skipped - its presets are SexyMap material licensed to DragonUI only (not
  MIT, THIRD_PARTY_NOTICES.md) and the feature is off by default there - no animated minimap borders.
- Ruling: levelupenhance skipped - 5.4.8 ships Blizzard's LevelUpDisplay with the unlock list that DragonUI
  rebuilds for 3.3.5 from WotLK data - no retail-styled level-up banner.
- Ruling: keypress and rage_indicator not re-ported - ActionBars/Buttons.lua already has cast on key down
  (5.4.8's ActionButtonUseKeyDown, which also shows the pushed state) and the range/mana tint - none.
- Ruling: keybinding ported without LibKeyBound - own hover mode on SetBinding/SaveBindings for action,
  multi-bar, pet and stance buttons - macros, spells and items in other frames are not bindable this way.
- Ruling: swing timer without LibSwingTimer - melee from the combat log (SWING_DAMAGE/MISSED), the hand
  whose swing is due nearest gets it; ranged from Auto Shot (75) and Shoot (5019); no range dimming or
  parry haste - off-hand attribution can slip when both hands are due together.
- Ruling: melee vs ranged bars chosen by UnitRangedDamage speed > 0 (MoP has no ranged slot) - if 5.4.8
  reports a speed for melee classes, they get a ranged bar instead of melee bars.
- Ruling: swing bars use our castbar art, personal resource bars the retail nameplate art - DragonUI's
  SwingTimer/PersonalResource textures have no recorded source - a plainer look than DragonUI's.
- Ruling: personal resource keeps size, visibility, hide, class colour, text and opacity options, heals and
  absorbs from 5.4.8's UnitGetIncomingHeals/UnitGetTotalAbsorbs; no feedback or full-power animations,
  no power-cost prediction - less motion.
- Ruling: aura timers - DragonUI's module, timer and per-unit switches collapse into the module switch plus
  target/focus checks (on); icon size, stack anchor and font choice left out; post-hooks
  CooldownFrame_SetTimer only while on - less customisation.
- Ruling: low health flash is red or the class colour (no colour-picker row), no test button - minor.
- Ruling: alt gold keeps BetterMoPFramesDB.characterMoney (new top-level key, absent = empty, so no
  migration); "forget a character" not ported - stale alts stay listed.
- Ruling: camera slider keeps DragonUI's 1-3.4; 5.4.8's own CVar ceiling unverified - the client may clamp.
- Ruling: ping name placed at Minimap CENTER + (x * width, y * height), 3.3.5's MinimapPing offset; 5.4.8
  has no MinimapPing frame - the name sits off the ping if 5.4.8's coordinates differ.
- Ruling: collector takes named buttons only (nameless ones are mostly map pins) plus DragonUI's pin-name
  filter; no open animation, no square-map orbit; the toggle is the client's INV_Misc_Head_Dragon_01 on our
  minimap button ring - a nameless launcher stays on the rim.
- Ruling: party invites also accept the cross-realm popup (PARTY_INVITE_XREALM, 5.4.8 only) - a cross-realm
  friend's invite is accepted too.
- Ruling: Options/Window.lua lists modules sharing a section under one header and the General-page
  switches scroll (13 no longer fit) - merge work against the tabs change on main.
