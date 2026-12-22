# Window chrome (`ns.Chrome`), 2026-12-22

`Windows/Chrome.lua` gives any Blizzard window the retail metal frame. It is DragonUI's
`utils/nineslice.lua` layouts and `utils/atlas.lua` cells (MIT, NeticSoul) plus its red close button
(`ModernizeCloseButton` in `modules/characterpanel/chrome.lua`). The art is in `Media/Windows/`.
It loads before every window port, so use it instead of drawing your own border.

## API

| Call | Does |
|---|---|
| `ns.Chrome.Apply(frame, layout, opts)` | Lays the nine-slice over `frame` and hides the stock border. Fits the portrait into the ring and skins the close button. Does nothing if already applied. |
| `ns.Chrome.Restore(frame)` | Puts everything `Apply` changed back: pieces hidden, stock alpha, portrait and close-button size, points and art. Does nothing if not applied. |
| `ns.Chrome.IsApplied(frame)` | true while applied. |
| `ns.Chrome.Pieces(frame)` | The eight textures `TopLeftCorner`, `TopRightCorner`, `BottomLeftCorner`, `BottomRightCorner`, `TopEdge`, `BottomEdge`, `LeftEdge`, `RightEdge`. |
| `ns.Chrome.ApplyLayout(owner, layout, pieces?)` | Only the nine-slice, made of `owner`'s own textures (for example on a sub-frame or `frame.Inset`). Returns the pieces table. Restoring it is up to you. |
| `ns.Chrome.SkinCloseButton(button, owner, x, y)` / `RestoreCloseButton(button)` | The red close button alone, 24x24 at `TOPRIGHT` of `owner` + (x, y), default (1, 0). |
| `ns.Chrome.SetAtlas(texture, atlasName, useSize)` | Draws one cell of `ns.Chrome.ATLAS` (5.4.8 has no `SetAtlas`). |

Layouts (`ns.Chrome.LAYOUTS`):
- `PortraitFrameTemplate`: portrait cutout top-left.
- `PortraitFrameTemplateMinimizable`: the wide top-right corner for a maximize button.
- `NoPortraitFrameTemplate`: the plain top-left corner.
- `MetalFrameTemplate`: thin 32 px corners, no portrait.
- `Dialog`: diamond-metal popup border.
- `InsetFrameTemplate`: thin gold inner trim.

DragonUI's `UniqueCornersLayout` (texture kits) is not ported: nothing in it has a 5.4.8 cell.

`opts` (all optional):
- `stock = false`: keep the stock border. By default `Chrome.STOCK` is hidden: the 5.4.8 `PortraitFrameTemplate` /
  `ButtonFrameTemplate` regions `$parentPortraitFrame`, `TopLeftCorner`, `TopRightCorner`, `TopBorder`, `BotLeftCorner`,
  `BotRightCorner`, `BottomBorder`, `LeftBorder`, `RightBorder`, `BtnCornerLeft`, `BtnCornerRight` and `ButtonBottomBorder`.
  `Bg`, `TitleBg` and `TopTileStreaks` stay, because they are already the rock and streak art the retail frame uses.
- `hide = { ... }`: more regions to hide. Each is a region or a name; `"$parent..."` expands to the frame's name.
- `portrait = { ... }`: the regions to fit into the ring (56x56 at `TOPLEFT` -2, 4, DragonUI's numbers).
  The default is `$parentPortrait`, `$parentIcon` and `frame.portrait`. Pass `false` for none.
- `close`: the close button (region or name). The default is `frame.CloseButton` or `$parentCloseButton`.
  Pass `false` to leave it alone. `closeX` and `closeY` set its offset.

## Rules it follows
- Stock regions are hidden with `SetAlpha(0)`, never `Hide()` or a replaced `Show`. Blizzard calls `Show()` on them
  (`ButtonFrameTemplate_ShowButtonBar`, `ButtonFrameTemplate_HidePortrait`) but never sets their alpha.
  Replacing a method on a Blizzard object would taint it.
- Nothing is written onto Blizzard frames. State lives in weak tables keyed by the frame.
- A protected window is changed through `ns.Secure:Run`, under one key per window, so in combat only the last
  `Apply` or `Restore` runs. None of the windows `WindowsUI` styles is protected.

## Who uses it
- `Windows/Windows.lua` (`WindowsUI`): `PortraitFrameTemplate` on FriendsFrame, PVEFrame, PVPUIFrame, MailFrame,
  MerchantFrame, PlayerTalentFrame, MacroFrame, EncounterJournal, PetJournalParent and TimeManagerFrame.
  These are DragonflightUI's MoP list (`Modules/UI/UI.lua`) under their 5.4.8 names. Each window has its own check.
- A port that owns a window not on that list calls `Apply` on its own install and `Restore` when it is switched off.
