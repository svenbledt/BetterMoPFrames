# Retail Settings kit (2026-12-22)

Owner: "get rid of the rusty DragonUI Forever UI, replace it with the retail equivalent". The options window, the
editor windows, the chat copy box and every control now draw retail's Settings panel (Blizzard_Settings, 10.0+).

## Where the art comes from

- `Media/Settings/*.tga`: the retail client's own sheets, pulled from a local install by file ID
  (`tools/extract_retail.ps1`, CASCExplorer's CascLib) and converted by `tools/blp2tga.py`. Retail ships several
  as raw BGRA (BLP encoding 3), which 5.4.8 does not read, hence TGA (RLE).
- Piece rectangles come from the client's `UiTextureAtlasMember` table: every atlas the retail Settings XML names
  (`SettingsPanel.xml`, `CategoryList.lua`, `MinimalSlider.xml`, `MinimalScrollBar.xml`, `MinimalTab.xml`,
  the `WowStyle1Dropdown` menu template). `Kit.ATLAS` lists them in pixels.
- Metal border and red close button: `ns.Chrome` (`Windows/Chrome.lua`, retail art already in `Media/Windows`).
  Red panel buttons: the `Dialogs/redbutton3slice` cells. Text boxes and the search box: 5.4.8's own
  `InputBoxTemplate` / `SearchBoxTemplate`, which already carry retail's Common-Input-Border.

## Pieces

| Control | Retail atlas |
|---|---|
| Window inner area | `Options_InnerFrame` (category column divider is in the art, ~200 px in) |
| Category banners / rows | `Options_CategoryHeader_1/2`, `Options_List_Active` / `_Hover` |
| Tabs | `Options_Tab_*` (23 px, 26 px selected) |
| Section divider | `Options_HorizontalDivider` |
| Check box | `checkbox-minimal`, `checkmark-minimal(-disabled)` |
| Slider | `Minimal_SliderBar_*` with `_Button_Left/Right` steps |
| Dropdown | `common-dropdown-textholder` (3-sliced), `common-dropdown-a-button(-hover/-open)` |
| Scroll bars | `minimal-scrollbar-track-*`, `minimal-scrollbar-small-thumb-*`, `minimal-scrollbar-arrow-*` |

## Not retail

- The dropdown list is a plain dark box with a tooltip edge: retail's menu frame art was not cut.
- Kept from DragonUI: the editor's Edit Mode boxes (`Options/EditBoxArt.lua`, art via DragonflightUI).
