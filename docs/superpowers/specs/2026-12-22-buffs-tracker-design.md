# Player buffs and objective tracker: design (2026-12-22)

Written while the owner slept, on their instruction "finish everything you can"; every call below
follows the owner's tie-breaker "parity with the references (DragonUI, DFUI, BBF)".

## Intent
The top-right buff icons and the quest tracker are the last stock pieces on screen. Give them DragonUI's
layout and retail look, movable in the editor, with DragonUI's settings.

## Buffs (module `BuffsUI`, `Buffs/Buffs.lua`)
Source: DragonUI `modules/buff_frame.lua` (layout, settings) and `auraborders.lua` (retail icon border).
Blizzard code read: FrameXML build 18414 (`BuffFrame.lua`, `BuffFrame.xml`).

- Restyle, not replace: Blizzard keeps making and filling `BuffButton%d`, `DebuffButton%d`, `TempEnchant%d`,
  `ConsolidatedBuffs`. After `BuffFrame_UpdateAllBuffAnchors`, `DebuffButton_UpdateAnchors` and
  `TemporaryEnchantFrame_Update` we re-anchor every icon to our anchor frame. None of these are secure, so
  re-anchoring runs in combat too.
- Slots, right to left, rows downward: raid-buff tray (`ConsolidatedBuffs`, when shown), weapon enchants
  (unless separated), then buffs. Debuffs start `debuffOffset` below the last buff row's top.
- Settings (DragonUI defaults): buffs/debuffs per row 12; max rows 0 (= no cap); horizontal gap 0 (added to a
  6 px base); vertical gap 15; debuff offset 60; buff and debuff scale 1; order blizzard / player first /
  others first / shortest first; show debuffs; collapse button (on) and collapsed state (saved);
  separate weapon enchants (off) with their own movable anchor; retail border (on).
- Movables: `buffs` at TOPRIGHT -270, -15; `enchants` at TOPRIGHT -270, -170 (only used when separated).
- Retail border: the same action-bar border cell the target/focus auras use (`UnitFrames/Auras.lua`),
  debuffs and enchants tinted with the stock border's colour, stock border hidden.
- Blockers: ElvUI. Module off: nothing touched.

Not built: DragonUI's ticket-frame offset (GM tickets), the editor's fake-icon preview grid.

## Tracker (module `TrackerUI`, `Tracker/Tracker.lua`)
Source: DragonUI `modules/objectivetracker.lua` (look, settings), DFUI `Modules/Minimap/Minimap.lua`
(how it places 5.4.8's `WatchFrame`). Blizzard code read: `WatchFrame.lua/.xml`, `UIParent.lua`.

- Restyle Blizzard's `WatchFrame` (ruling): DragonUI replaces the tracker, but its replacement has no
  scenarios, challenge-mode timers or quest pop-ups, which 5.4.8's WatchFrame draws. Look matches DragonUI.
- Placement: movable `tracker` on `WatchFrame` (`guardDefault`, since `UIParent_ManageFramePositions`
  re-anchors it with two points), default TOPRIGHT 0, -310 (DFUI), scale setting (DFUI).
- Height: auto (room down to the bag bar or 30 px from the bottom, DragonUI) or a fixed height (400).
- Look: DragonUI's header art (`QuestTracker-Header`, width x width/8, alpha 0.9) behind the title, its
  collapse/expand buttons, objectives as "x/y Name" (DragonUI's `reverseObjective`), font size 12.
  Title and objective colours already match DragonUI (0.75/0.61/0 and 0.8 grey are Blizzard's own).
- Blockers: ElvUI.

## Anti-goals
No taint on quest item buttons (secure): `WatchFrame` moves through the engine's combat queue. No per-frame
work: everything runs from Blizzard's own update hooks.
