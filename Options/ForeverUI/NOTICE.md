# Vendored ForeverUI kit

Copied from DragonUI (github.com/NeticSoul/DragonUI, `DragonUI/utils/`), MIT License,
(c) 2026 NeticSoul; see `LICENSE.txt` in this folder. Owner's call 2026-12-21: port
DragonUI's options chrome and controls rather than re-create them.

Files: `menu.lua`, `forever_ui_base.lua`, `forever_atlas_chrome.lua`,
`forever_atlas_controls.lua`, `forever_ui_chrome.lua`, `forever_ui_controls.lua`, and
`editmode_nineslice.lua` (Edit Mode box art: the nine-slice from `core/api.lua` and the
selection tint from `core/editor_panel.lua`, exported as `ns.EditBoxArt`; texture base
pointed at `Media/Editmode/`).

Local changes, kept to the minimum:
- global frame and font names renamed from `DragonUI*` to `BetterMoPFrames*`
  (this addon only writes globals with its own prefix).

`Shim.lua` is ours: it supplies the host fields the kit reads (`_dir`, `Fonts`, `L`).
The art the atlas files point at lives in `Media/ForeverUI/` (see `Media/NOTICE.md`).
