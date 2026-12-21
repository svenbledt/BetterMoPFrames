# Action bars phase 1: rulings and deferred minors (2026-12-21)

Decisions taken during the build of branch action-bars, each with what it costs if wrong.

## Rulings

- Task 1: Ruling: owner restart/probe check runs in parallel with Tasks 2-3 (engine-only, no new names); probe read before Task 4 — cost: none.
- Task 3: Ruling: `watch` is a top-level skin field (not stack.watch), since the bars below (mainbar) have no stack but must be watched — cost: none.
- Task 3: Ruling: no separate MultiActionBar_Update hook; OnShow/OnHide on each watch frame already fires whenever Blizzard shows or hides a bar — cost: if 5.4.8 toggles bars by alpha instead of Show/Hide, the stack would not close (owner check covers it).
- Task 4: Ruling: probe not yet re-run by owner; Tasks 4-6 proceed offline, names verified against the probe before the Task 7 owner check — cost: rework if a name is missing.
- Task 4: Ruling: pet bar stacks above the stance bar (on = stancebar first), not beside it — one stack rule, no side-by-side layout — cost: one more row of height when both show.
- Task 4: Ruling: main bar lead is BOTTOMLEFT of ActionButton1 at BOTTOM -255,22 (half of a 509 px row); right bar TOPRIGHT at RIGHT -5,+255 — cost: off-centre by a few px if 5.4.8 buttons are not 36 px; editor fixes it.
- Task 4: Ruling: stacked bars use their stack target's lead; their own default groupPoint (the main bar's) is only the fallback when nothing below is shown — cost: none.
- Task 4: Ruling: test loader's skins=false now also skips ActionBars/, so engine tests keep their own ActionButton skins — cost: none.
- Task 5: Ruling: no main-bar background/border in phase 1 — DragonUI's border is a tiled nine-slice and SetHorizTile is unproven on 5.4.8; the border arrives with the phase 2 button skin. art_hides test checks the caps only — cost: phase 1 shows gryphons without a frame behind the buttons.
- Task 5: Ruling: end caps setting lives on the mainbar skin (options.endCaps, visibility group) so it shows on the Main bar page; mainbarart re-styles on any mainbar Set/Reset — cost: none.
- Task 5: Ruling: page arrows keep stock art (spec leaves it to the builder); added ReputationWatchStatusBar to Names (unprobed) for the rep texture — cost: rep bar keeps stock fill if the name is wrong.
- Task 5: Ruling: engine `stack` now also works for single-frame skins (repbar on xpbar), override key .point instead of .groupPoint — cost: none.
- Task 6: Ruling: span is tested through UF:Frames (the editor's Attach already uses its first and last frame), not a separate editor test; bags span is { CharacterBag3Slot, Backpack } (left to right) so the box's TOPLEFT/BOTTOMRIGHT are right — cost: none.
- Task 6: Ruling: added engine field `placeWhen` (skin-level guard) for "not in a vehicle or pet battle" instead of special-casing the micro menu — cost: none.
- Task 6: Ruling: UnitHasVehicleUI, C_PetBattles, GetNumShapeshiftForms, IsAddOnLoaded proven by C API strings in the client binary — cost: none.
- Task 7: Ruling: bars get their own "Action bars" section in the options list (not under Unit frames); bars_listed_in_their_own_section passed before (bars were under Unit frames) and stays as a pin — cost: none.
- Task 7: Ruling: engine skips a skin when ns[skin.module]:Active() is false — in Apply and in every place() — so options rows for a switched-off module write values but move nothing — cost: none.
- Task 7: Ruling: the manager note about bars turned off was not added; bars turned off simply get no box — cost: a player may wonder why a bar has no box.
- Task 7: Ruling: stub gained IsAddOnLoaded (false) and GetNumShapeshiftForms (0), both proven by binary strings — cost: none.
- Task 7: Ruling: stock XP/rep art hidden by walking regions, not by name — 5.4.8 names differ from DragonUI's 3.3.5 list and no FrameXML copy is on disk — cost: an unknown texture Blizzard adds later would also be hidden.
- Task 7: Ruling: xpbar re-places on ReputationWatchBar_Update (probed present) instead of the missing MainMenuBar_UpdateExperienceBars — cost: if Blizzard moves the XP bar elsewhere, it stays moved until the next re-place.
- Final: Ruling: previews Show() pet/stance bars from addon code — owner saw no errors after combat; taint log unchecked — cost: a taint warning in some edge path
- Final: Ruling: ElvUI blocks even with its bars off — spec lists it unconditionally — cost: ElvUI users without ElvUI bars must use another bar addon

## Deferred minors (final review)

- profile switch with a per-profile action bar switch leaves bars half-applied until /reload
- end caps keep 0.9-scale size when the main bar scale changes
- a rejected imported groupPoint still counts as dragged out, so the bar overlaps the main bar
- stock MainMenuBar may still take mouse clicks over its old strip (check with /fstack)
- XP track region walk hides every unnamed texture (accepted by ruling)

## Not checked in game

- Vehicles and pet battles (none available to the owner): micro menu stepping aside, bars inside a vehicle.
- Taint log after combat (/console taintLog 1).
