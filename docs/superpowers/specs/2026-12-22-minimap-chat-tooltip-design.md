# Minimap, chat and tooltip (phase A) — design

Owner request 2026-12-22: "minimap and chat + tooltip in one and also the nameplates". Nameplates are split into
their own phase B (DragonUI's are ~17.8k lines and need a 5.4.8 rewrite of plate discovery and the combat log);
the owner accepted the split ("okay do it") and handed over the feature choices. Every scope line below is the
builder's call unless marked as the owner's.

## Intent

Bring the minimap, chat and tooltip to the same retail look as the unit frames and action bars, restyling
Blizzard's own frames (project rule: restyle, never replace), with positions owned by the addon editor and every
setting per profile, storing only changed values.

## Goals

- **Minimap** (DragonflightUI MoP art, `Modules/Minimap/Minimap.mixin.lua`): retail round border, zone text
  bar above it, retail zoom buttons, tracking, calendar, clock, mail, 5.4.8's `QueueStatusMinimapButton`,
  instance difficulty. Movable/scalable in the editor (`minimap` screen movable). Options: scale, show clock,
  show zoom buttons, show calendar, mouse-wheel zoom.
- **Chat** (DragonUI `chatmods.lua`): class-coloured names, URL detection with a copy box, copy a whole chat
  window (tab double-click), mouse-wheel scroll (Shift = top/bottom), edit box above or below, tabs and
  background fade when idle, `/tt` (tell target). One options page; each feature is a toggle.
- **Tooltip** (DragonUI `tooltip.lua`, DragonflightUI `Modules/Tooltip` for look): retail backdrop, styled
  health bar, class-coloured name and border, target-of-target line, optional cursor anchor, aura caster and
  spell ID lines. Movable default anchor in the editor.

## Non-goals (this phase)

Nameplates (phase B). Minimap addon-button collector, farm mode, animated SexyMap borders, square minimap,
chat background skins, sticky channels, hiding AFK/DND replies, LibDBIcon or Glass integration. Any can be a
later request.

## Anti-goals

No taint: minimap, chat frames and GameTooltip are not protected, but chat edit boxes and tooltips are touched by
secure code paths, so only hooksecurefunc/HookScript, never replaced Blizzard functions. No per-message cost that
lags busy channels: chat filters are cheap string work only.

## Constraints

- 5.4.8 API only; every Blizzard name added to `UnitFrames/Names.lua` and probed.
- Art copied from DragonflightUI via the media manifest; new files need a client restart.
- Each area is gated by its own module switch on the General page, like action bars, and steps aside when a
  replacement addon is loaded (SexyMap/Chatter/Prat/TipTac — builder's list).

## Approaches considered

1. **Restyle in our skin engine + small code modules (chosen)** — same as action bars; positions and settings
   reuse the editor and profiles.
2. Port DragonUI modules whole — rejected: tied to AceDB, its editor and 3.3.5 frame names.
3. Build new minimap/chat frames — rejected by the project rule (restyle Blizzard's frames).

## Order and checks

Minimap, then chat, then tooltip; an owner in-game check after each part before the next starts.

## Left to the builder

Exact art cells and offsets (from DragonflightUI), default positions, which stock regions to hide, test design.
