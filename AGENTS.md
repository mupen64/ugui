# AGENTS.md

ugui: a flexible immediate-mode GUI library for Lua, plus its renderer BreitbandGraphics.
It ships as two amalgamated single-file modules, not as a compiled artifact.

## Build

- `python build.py` concatenates the sources into `build/ugui-amalgamated.lua` and `build/breitbandgraphics-amalgamated.lua`.
- Requires Python >= 3.9 and `pip install -r requirements.txt` (a venv is recommended). `watchdog` powers the file-watching mode of the build script.
- The module list and their order live in the `JOBS` table at the top of `build.py`: adding a source file means registering it there.

## Test

- Headless unit test, from the repository root: `lua5.4 test/transitions.lua`.
- Interactive cross-platform check: `love host` runs the library in a Love2D host (`host/`) that simulates the Mupen64 API. `demos/` shows usage examples.
- CI (`.github/workflows/build.yml`) builds the amalgamated files.

## Layout

- `src/ugui`: the library; `src/ugui/controls`: one file per control (button, listbox, textbox, ...).
- `src/BreitbandGraphics`: drawing layer used by ugui.
- `host/`: Love2D test host, `test/`: tests, `demos/`: examples, `build/`: generated output (do not edit by hand).

## Conventions

- Lua formatting follows `.luarc.json` (sumneko/LuaLS).
- Hackability is a design goal: users may override anything under `ugui.internal`. Keep internals overridable and avoid assuming call sites.
- PRs target `main`.
