# Changelog

## 0.3.1 (2026-12-31, pre-release)

- Disabled fresh presets on non-English clients because they match English aura names, and show an editor note directing those users to Spellbook or Active auras.
- Added short unavailable reasons (No aura data, Restricted data, Duration hidden) to the rule list and `/fn status`.
- Stopped the notice HUD `OnUpdate` script while no notices are active and skipped the core refresh loop while monitoring is paused.
- Added a conditional library-backed UI test step to CI and regression tests for locale presets, unavailable reasons, and idle update gating.
- Added the MIT License, `.gitattributes`, README banner and badges, clearly labeled concept mockups under `docs/images/`, and `tools/generate_docs_assets.py` to regenerate documentation assets. Genuine in-game screenshots remain pending.
- Published as GitHub pre-release `v0.3.1` with runtime-only asset `ForeverNotices-0.3.1.zip`; live in-game checks remain pending.

## 0.3.0 (unreleased local preview)

- Added a searchable Spellbook picker that lists known non-passive player spells from C_SpellBook. Selecting a spell fills the rule name, adopts the character class when the rule is set to All classes, and enables the rule draft.
- Replaced persistent alert rows with clean center-screen notices that show a spell icon, MISSING / EXPIRING SOON / ACTIVE label, spell name, message and remaining seconds for expiring buffs, then fade out automatically. Up to five stack at once and notices are click-through while alerts are locked.
- Default notice position is now the center of the screen; version 2 settings migrate the old default position. Reset HUD returns to the new centered default.
- Spell icons for missing buffs are resolved through C_Spell with the bell fallback; unavailable or restricted data still never triggers alerts.
- Extended offline model and UI tests for spellbook enumeration, icon resolution, centered fading notices, expiring countdown and position migration.

## 0.2.0 (unreleased local preview)

- Added original 64px gold bell icon, used for the minimap, AddOns list and HUD fallback.
- Minimap click toggles settings; right-click previews; left-drag saves placement.
- Settings now use LibForeverUI Signature window and controls, shared palette, responsive content size and proper dropdowns where supported. Retained native fallback.
- Added actual-library headless UI tests and included the icon in ZIP and verified installer.

## 0.1.0 (unreleased local preview)

- Configurable present, missing and expiring aura conditions, class and context filters, player/pet targets and buff/debuff selection.
- Default Dragonslayer reminder and disabled class maintenance presets.
- Custom rule editor, live aura picker, minimap entry, native settings entry, movable/scalable HUD and acknowledgment.
- Optional sound, chat, repeat and combat suppression; conservative handling of restricted aura data.
- Offline model and UI smoke tests, manifest-only packaging and hash-verifying installer.
