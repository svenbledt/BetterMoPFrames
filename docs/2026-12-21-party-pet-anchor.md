# Party pet frames keep Blizzard's anchor (2026-12-21)

**Symptom.** In combat, party pet frames jumped onto their owner's health bar and stayed
there until combat ended.

**Evidence.** A temporary SetPoint trace (`Dev/PetTrace.lua`, since removed) logged every
in-combat re-anchor. All came from `PartyMemberFrame_UpdatePet`
(FrameXML `PartyMemberFrame.lua` lines 158/161), reached through
`PartyMemberFrame_UpdateMember` and `PartyMemberFrame_OnEvent`. It sets
`TOPLEFT, PartyMemberFrameN, TOPLEFT, 23, -43` for a shown pet (`-27` when there is no
pet), on every roster and pet event. The pet frames are protected, so our pin could only
queue its re-place until `PLAYER_REGEN_ENABLED`.

**Fix.** The skin's frame point is Blizzard's own (23, -43), so Blizzard's re-anchor no
longer moves it. Everything we draw (background art, portrait, health bar) is offset by
`ART_X, ART_Y = 75, -41` in the pet's 0.45 scale; that is the old point (98, -84) minus
Blizzard's. Textures and the non-protected health bar may move in combat; the frame
need not. The click area follows the art through `hitRect` insets
`{ 75, -75, 41, -41 }` (left, right, top, bottom), set out of combat with the placement.

**Debuffs.** `PartyMemberFrameNPetFrameDebuff1` (FrameXML `PartyFrameTemplates.xml`,
TOPLEFT 24, -16; Debuff2-4 chain off it) gets the same offset. Any other region the skin
does not list stays relative to the frame, at Blizzard's spot.
