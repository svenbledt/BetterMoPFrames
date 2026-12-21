# Editor previews (2026-12-21)

While `/bmf edit` is open, party members 1–4 (with pets), Boss1–4 and Arena1–3 that have
no unit are shown with dummy values ("Party 1", "Boss 1", level 90, full bars).

**Way (a): Blizzard's own frames.** Out of combat, `Options/Previews.lua` shows the stock
frame and paints the dummy values, so the preview carries the restyled skin and the box
measures the real frame. DragonUI does the same for party on 3.3.5a. Blizzard hides an
empty slot on its next update; a `HookScript("OnHide")` puts the preview back while the
editor is open. Close hides each preview and calls Blizzard's updater
(`PartyMemberFrame_UpdateMember`, `PartyMemberFrame_UpdatePet`) so the frame returns to
Blizzard's state. Frames that have a unit are never touched. Arena frames also need
their parent `ArenaEnemyFrames` shown, and only exist once `Blizzard_ArenaUI` is loaded.

**Not proven offline:** whether 5.4.8 drives boss or arena visibility with
`RegisterUnitWatch`. A unit watch would hide the preview every 0.2 s and the OnHide hook
would show it again (flicker). If the owner check shows that, switch those two kinds to
way (b): non-secure look-alikes built from the skin pieces.

Owner check: solo, open the editor; party, boss and arena previews appear and stay. Exit,
join a group, check the real frames; no taint message after a combat.
