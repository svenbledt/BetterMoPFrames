# Minimap: retail queue eye and gold rings on addon buttons (2026-12-23)

Owner's report: the queue eye was still Blizzard's green eye, and addon minimap buttons lacked DragonUI's gold ring.

## What shipped

- `Minimap/QueueEye.lua` (`ns.MinimapEye`): retail eye on 5.4.8's `QueueStatusMinimapButton`
  (QueueStatusFrame.xml, 18414: 33px button on `MinimapBackdrop`, `...Border`, child `...Icon` = EyeTemplate
  with `...IconTexture`). Our own 30px frame on the button steps DragonflightUI's flipbooks (Mixin/LFG.mixin.lua
  grids, frame counts, durations). States: intro on show, searching loop while Blizzard animates, static first
  cell when Blizzard stops, mouseover while hovered and searching, found intro then found loop from
  `LFG_PROPOSAL_SHOW` until `LFG_PROPOSAL_FAILED`/`SUCCEEDED`. Blizzard's border, eye texture and highlight go to
  alpha 0; the button moves to Minimap CENTER -46, -58.
- `Minimap/Rings.lua` (`ns.MinimapRings`): DragonUI's addon icon skin (`BuildAddonIconLayout`,
  `ShowAddonIconLayout`, `UnskinAddonButton`), applied to every button `Collector:Launchers()` returns (the same
  discovery and exclusions as the collector: Blizzard names, map/quest pins, nameless buttons), inside or outside
  the box.
- Minimap page options "Retail queue eye" (`options.queueEye`) and "Gold ring on addon buttons"
  (`options.buttonRing`), both on by default (DragonUI's `addon_button_skin` defaults to true). Off restores live.
- Art: five `groupfinder-eye-flipbook-*` and `minimap-trackingborder` from DragonflightUI into `Media/Minimap/`.

Not built: DFUI's "poke"/angry-eye animation (three more sheets), DragonUI's addon button fade and distance
options, a movable eye in the editor.

## Rulings

- **Our own eye frame, Blizzard's untouched.** 5.4.8 has no Flipbook animation; driving Blizzard's
  `EyeTemplate_OnUpdate` with a new file would fight `LFG_EYE_TEXTURES`' 64px grid. We hook
  `EyeTemplate_StartAnimating`/`StopAnimating` (hooksecurefunc, filtered to the queue button's eye) and
  `HookScript` the button's OnShow/OnEnter/OnLeave; click menu and tooltip stay Blizzard's. Cost if wrong: none
  for taint; the eye could only show a wrong state.
- **Static when Blizzard stops.** Blizzard stops the eye in a dungeon, during a proposal, in a battleground; we
  show the searching sheet's first cell then. Found wins over Blizzard's stop. Cost if wrong: a cosmetic state.
- **Spot -46, -58 (about 232 degrees on the rim), not DFUI's -62, -42.** DFUI's spot overlaps the collector toggle's
  default 203 degrees. Cost if wrong: one constant (`SPOT`).
- **Ring art: DFUI's `minimap-trackingborder`, cut to the ring** (`4/64..36/64` by `3/64..35/64`), drawn at
  DragonUI's 23px (26 for state-texture buttons). DragonUI's own `border_buttons.tga` comes from pretty_minimap
  with an unclear licence and is silver, not gold. `uiminimap2x`'s button cell (the collector toggle's ring) was
  not compared: its BLP encoding could not be decoded offline; DFUI itself rings addon buttons with this border.
  The cut drops the ring's drop shadow. Cost if wrong: re-cut or resize.
- **No fields on other addons' textures.** Saved anchors/coords live in a weak-keyed table; the ring is a texture
  we create on the button (DragonUI's `button.circle`). LibDBIcon re-crops its icon on every press/drag
  (`updateCoord`), so a `SetTexCoord` post-hook puts our 0.1-0.9 crop back while skinned.
- **Module off = never touched.** Both features only build when `ns.MinimapUI:Active()` at login (the module
  switch needs `/reload`, as before).

## Unproven on 5.4.8

- That the DFUI flipbook BLPs (BLP2, DXT5, 512/1024 wide) draw on this client and that 44px cells line up
  (DFUI's MoP Classic build uses the same files). Media files are new: client restart needed.
- Names come from FrameXML 18414 (now in `reference/FrameXML-18414/FrameXML/QueueStatusFrame.*`), listed in
  `UnitFrames/Names.lua`; the login probe confirms them.
- The server's LFG/BG queue events firing the found state; the eye's frame level over Blizzard's (OnShow sets the
  stock eye one level under the button, ours sits two above).
- Rings on buttons that are not LibDBIcon (custom launchers with their own art): DragonUI's decoration words
  decide what hides.
