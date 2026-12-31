<p align="center">
  <img src="docs/images/banner.png" alt="ForeverNotices — personal aura reminders for World of Warcraft Forever" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-yellow.svg"></a>
  <a href="https://github.com/cbuntingde/ForeverNotices/actions/workflows/validate.yml"><img alt="Validate addon" src="https://github.com/cbuntingde/ForeverNotices/actions/workflows/validate.yml/badge.svg"></a>
  <img alt="World of Warcraft Forever 1.60.1" src="https://img.shields.io/badge/WoW%20Forever-1.60.1-orange.svg">
  <img alt="Interface 16001" src="https://img.shields.io/badge/Interface-16001-blue.svg">
  <img alt="Lua 5.1" src="https://img.shields.io/badge/Lua-5.1-blue.svg">
</p>

Personal, configurable aura reminders for World of Warcraft Forever. Pick a known spell or an active aura, then get a clean notice near the center of the screen that fades away when a buff is missing, present, or about to expire.

**Version 0.3.1 - [GitHub pre-release](https://github.com/cbuntingde/ForeverNotices/releases/tag/v0.3.1).** Target: Forever 1.60.1 (interface 16001). Offline checks pass; live in-game checks are still pending (see [STATUS.md](STATUS.md)). Licensed under the [MIT License](LICENSE). LibForeverUI is optional; the addon uses the Signature window, panel surfaces, typography, inputs, checkboxes, dropdowns and buttons from LibForeverUI 0.19.0 when available, with a native fallback. A responsive content canvas fits inside the shared window.

## Contents

- [Installation](#installation)
- [Usage](#usage)
- [Visuals](#visuals)
- [Technical notes](#technical-notes)
- [Validation and development](#validation-and-development)
- [Project docs](#project-docs)
- [License](#license)

## Installation

Download `ForeverNotices-0.3.1.zip` from the [v0.3.1 pre-release](https://github.com/cbuntingde/ForeverNotices/releases/tag/v0.3.1) and extract it into the game's `_forever_/Interface/AddOns` directory so that `ForeverNotices/ForeverNotices.toc` is directly inside the AddOns folder. The same ZIP is built locally in `dist/`; use the runtime-only ZIP, not GitHub's auto-generated source archives, which contain development files. Alternatively, from the development project, run the provided installer in PowerShell after closing the game:

```powershell
.\tools\Install-ForeverNotices.ps1
.\tools\Install-ForeverNotices.ps1 -VerifyOnly
```

The installer backs up existing known runtime files to TEMP and refuses unexpected entries. Restart WoW, enable ForeverNotices in the AddOns list, and enter `/fn`.

## Usage

| Condition | Trigger |
| --- | --- |
| Present | Matching aura is active. |
| Missing | Matching aura is absent from a complete, readable aura scan. |
| Expiring | Matching active aura has a known remaining duration inside the chosen threshold. |

- **Spellbook**: click Spellbook in the rule editor to choose a spell your character has learned. Selecting a spell fills the rule name, sets the character class when the rule is set to All classes, and enables the rule draft. Choose Missing or Expiring, then click Save rule. For example, a hunter can pick Aspect of the Hawk as Missing, and a warlock can pick Demon Armor as Missing or Expiring.
- **Active auras**: click Active auras to pick an observable aura on the selected unit and aura type instead.
- **Rallying Cry of the Dragonslayer** is monitored by default anywhere, including after leaving a city. Cancel the buff yourself using the native buff interface.
- Hunter Aspect of the Hawk, Warlock Demon Armor/Demon Skin and other class presets are supplied but disabled initially, to avoid false reminders before those spells have been learned or when using alternative buffs. Select the preset, tick Enabled, then click Save rule, or create a rule through Spellbook. On non-English clients presets are disabled on fresh installs because they match English aura names; use Spellbook or Active auras to pick spells in your client language.
- Use exact localized aura names (case-insensitive for ASCII) to match all ranks using the same aura name; a numeric spell ID matches a specific ID.
- Create custom rules for buffs or debuffs on the player or pet. Scope by class, resting area, combat or anywhere. Resting is the client's resting flag, not an exact city classifier.
- Click Save rule to apply changes; Revert discards edits.
- Set a repeat interval of 0 for one notification per activation; otherwise 10-3600 seconds. Expiry threshold is 5-3600 seconds. Sound and optional chat are per-rule.
- Alerts appear as clean notices near the center of the screen: an icon, a MISSING / EXPIRING SOON / ACTIVE label, the spell name, the optional message and the remaining seconds for expiring buffs. Each notice holds for about four seconds, fades out, and then disappears. Up to five notices stack at once; the settings list shows all rule states and reports why a rule is unavailable (No aura data, Restricted data or Duration hidden). Unavailable data never triggers missing alerts.
- Notices are click-through while Lock alerts is enabled (the default). Unlock alerts to right-drag the notice stack, change HUD size, preview, reset, pause monitoring, quiet in combat, or hide the minimap button.

### Entry points

| Command | Action |
| --- | --- |
| /fn or /forevernotices | Toggle custom settings |
| /fn status | Print enabled rule status and API diagnostics |
| /fn test | Preview a center notice |
| /fn reset | Reset notice position and preview |
| /fn minimap | Toggle minimap icon |

The native AddOns settings page links to the custom window if the native API is available. The original gold bell icon is used in the AddOns list, minimap and notice fallback when no spell icon is available. Left-click the minimap icon to toggle settings, right-click to preview, or left-drag to move it around the minimap. The angle is saved across reloads. The class filter cycles through all classes (the shared dropdown currently supports only eight choices).

## Visuals

### Concept mockups (not in-game screenshots)

The images below are original, clearly labeled concept mockups generated from the addon's documented layout and palette by `tools/generate_docs_assets.py`. They are illustrations only, not in-game screenshots or runtime validation. Genuine screenshots on Forever 1.60.1 remain pending and are tracked in [STATUS.md](STATUS.md).

![Center-screen notice concept mockup](docs/images/notice-concept.png)

![Settings layout concept mockup](docs/images/settings-concept.png)

The runtime gold bell icon lives at `ForeverNotices/ForeverNoticesIcon.tga`; the README banner and mockups are development documentation assets in `docs/images/` and are not part of the addon package.

## Technical notes

The addon is passive and does not cast, cancel, click, automate or modify protected actions. It reads player and pet aura data through the supported C_UnitAuras index API when available, lists known spells through C_SpellBook, and resolves spell icons through C_Spell. Restricted/secret or partial results are handled conservatively. Debounced event updates share snapshots per unit/filter and a periodic recovery scan handles missed events. Aura expiry evaluation uses cached snapshots. Saved rules are account-wide with class filtering; runtime notice state resets on reload. Version 2 settings migrate the old default HUD position to the centered notice layout. On non-English clients fresh presets start disabled and the editor points to Spellbook or Active auras. The settings list and `/fn status` show a reason when aura data is unavailable or restricted.

## Validation and development

Run `lua5.1 tests/model.lua`, `lua5.1 tests/ui.lua`, `lua5.1 tests/ui.lua ../LibForeverUI/LibForeverUI` for the actual library-backed headless workflow, and `python tools/package.py`. CI runs the library-backed UI test when a sibling `../LibForeverUI/LibForeverUI` checkout is present and otherwise logs that it was skipped. The original icon can be regenerated with `python tools/generate_icon.py`, and the documentation images with `python tools/generate_docs_assets.py`. See [STATUS.md](STATUS.md) for local validation and outstanding live checks.

## Project docs

- [CHANGELOG.md](CHANGELOG.md) - user-facing changes by version.
- [CONTRIBUTING.md](CONTRIBUTING.md) - setup, tests, and contribution expectations.
- [SECURITY.md](SECURITY.md) - supported versions and reporting guidance.
- [STATUS.md](STATUS.md) - current source/runtime state and pending live checks.
- [AGENTS.md](AGENTS.md) - durable project engineering rules.

## License

[MIT License](LICENSE) © 2026 Chris Bunting. The banner, icon and concept mockups are original project assets; no Blizzard textures or art are redistributed.
