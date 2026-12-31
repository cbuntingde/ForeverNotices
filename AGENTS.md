# ForeverNotices development

- Authoritative source: this project in D:\wow-forever-addons\ForeverNotices; runtime payload lives in ForeverNotices/.
- Do not edit the game directory as source. Use tools/Install-ForeverNotices.ps1, close the client first, and verify hashes. Report source and runtime status separately.
- Target Forever 1.60.1 (interface 16001); guard all optional APIs, secret data and combat restrictions. Reminders are passive only; never automate cancellation or casting.
- Keep rule logic independent of WoW frames; add offline regression tests for changes. Maintain optional LibForeverUI compatibility, native fallback, and responsive settings/HUD.
- Run Lua syntax checks, lua tests/model.lua, lua tests/ui.lua, and python tools/package.py. Live test on the actual client before claiming runtime acceptance.
- Update STATUS.md, README.md and CHANGELOG.md for substantive changes. Do not publish, tag, or commit without permission.
