# Action bars phase 2 (buttons): rulings and deferred minors (2026-12-21)

Decisions taken during the build of branch action-buttons, each with what it costs if wrong.

## Rulings

- Plan: Ruling: no key-press flash in phase 2 — 5.4.8's ActionButtonDown already sets PUSHED on key down, which shows the retail pushed art; DragonUI's flash only exists for its key-down proxies, so it moves to phase 3 — cost: the spec's 0.12 s flash is missing until phase 3.
- Plan: Ruling: icon kept square with a 0.05-0.95 crop, no three-strip chamfer — cost: corners slightly less retail.
- Plan: Ruling: stock ARIALN font, not DragonUI's expressway — cost: different typeface.
- Task 1: Ruling: NOTICE's existing ActionBars/ row already covers the two new pretty_actionbar sheets; no new row — cost: none.
- Task 2: Ruling: retail frame is our own ARTWORK-7 texture over the icon; the stock NormalTexture is kept at alpha 0 (Blizzard swaps its file on every update, alpha survives) — cost: if 5.4.8 resets its alpha, the stock square shows under the frame.
- Task 2: Ruling: art is applied once at login (queued if in combat); none of it depends on a setting — cost: a button Blizzard re-textures later (pet NormalTexture2) keeps stock art until /reload.
- Task 3: Ruling: short key names are English patterns plus raw binding tokens; localized key names stay long — cost: non-English clients see long names.
- Task 3: Ruling: turning "Short key names" off restores long names at Blizzard's next hotkey update (binding change, /reload), not at once; calling ActionButton_UpdateHotkeys ourselves risks taint — cost: a stale short label until then.
- Task 3: Ruling: the ActionButton_UpdateHotkeys hook attaches at PLAYER_LOGIN, guarded by type check (the name is still unprobed) — cost: none.
- Task 3: Ruling: hotkey/count sizes got RANGES (8-20) so imported junk falls back — cost: none.
- Task 4: Ruling: tint covers buttons with a numeric .action (main and multi bars); pet and stance buttons keep Blizzard's colouring — cost: no red pet/stance icons out of range.
- Task 4: Ruling: unusable grey (0.4) and no-mana blue repeat 5.4.8's own ActionButton_UpdateUsable colours so the ticker never fights them — cost: none.
- Task 5: Ruling: SetCooldown hooked per button cooldown instance, not on the shared Cooldown method table — scopes numbers to bar buttons with no parent filter — cost: none.
- Task 5: Ruling: one shared 0.1 s ticker drives every active number, no OnUpdate on Blizzard's cooldown frames — cost: tenths under 5 s update at 10 Hz instead of 20 Hz.
- Task 5: Ruling: if 5.4.8's CooldownFrame_SetTimer does not call SetCooldown, no numbers show; the owner check catches it — cost: one more fix round.
- Task 6: Ruling: GCD bar on by default (DragonUI defaults it off) — it shows only during the GCD, and the owner check needs to see it — cost: one more bar on screen until turned off.
- Task 6: Ruling: GCD bar is an "attached" box on CastingBarFrame (BOTTOM to TOP +10), 195x4, stock UI-StatusBar fill in DragonUI's (1,0.7,0) — cost: plainer fill than DragonUI's castbar texture.
- Task 6: Ruling: our own frame name BetterMoPFramesGCD is listed in Names.lua so the skin registry accepts it — cost: none.
- Task 7: Ruling: the Masque note sits at the bottom of the Buttons page, shown only while a skinner is loaded — cost: none.
- Final: Ruling: OmniCC/tullaCC would draw a second set of cooldown numbers — spec silent; owner can turn ours off on the Buttons page — cost: double numbers for friends using them

## Deferred minors (final review)

- turning cooldown numbers off mid-cooldown leaves running numbers until they end
- turning tint off leaves red/blue icons until Blizzard's next usable update
- Shift/Ctrl/Alt+Minus shortens to a bare letter ("s"), same as an unmodified key
- spell 61304 proven only by spellwork-548 data plus the owner's in-game GCD bar, no api548 note (it is a spell id, not an API name)

## Not checked in game

- Pet and stance buttons after the stock-square fix; taint log after combat.
