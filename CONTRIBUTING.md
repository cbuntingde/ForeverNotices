# Contributing

Use the checked-in runtime folder as source. Keep the model and adapter independent of the UI. Add a regression test when changing rule semantics, restricted data handling or save behavior. Contributions are accepted under the project's [MIT License](LICENSE).

Run:
- lua5.1 tests/model.lua
- lua5.1 tests/ui.lua
- lua5.1 tests/ui.lua ../LibForeverUI/LibForeverUI (when the sibling library checkout is present)
- python tools/package.py

For live testing, use the verified installer, enable Lua error reporting, and check the cases in STATUS.md. Do not publish or tag without owner authorization, and do not present concept mockups or offline checks as in-game validation.

Documentation assets:
- python tools/generate_icon.py regenerates `ForeverNotices/ForeverNoticesIcon.tga`.
- python tools/generate_docs_assets.py regenerates the README banner and labeled concept mockups under `docs/images/`.
