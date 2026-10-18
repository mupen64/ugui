<p align="center">
  <img width="128" align="center" src="assets/ugui.svg">
</p>

<div align="center">

# ugui

Flexible immediate-mode GUI library for Lua

</div>

## 🚀 Quickstart

Download `breitbandgraphics-amalgamated.lua` and `ugui-amalgamated.lua` from the latest [release](https://codeberg.org/mupen64/ugui/releases/latest) and place them anywhere in your project.

Then call `dofile` for them with their absolute paths:

```lua

-- Get the directory where your entry script file is located (Windows, includes trailing backslash)
folder = debug.getinfo(1).source:sub(2):match('(.*\\)')

---@module "breitbandgraphics-amalgamated"
BreitbandGraphics = dofile(folder .. 'breitbandgraphics-amalgamated.lua')

---@module "ugui-amalgamated"
ugui = dofile(folder .. 'ugui-amalgamated.lua')
```

That's it.  
Read the [demo scripts](demos/) for usage examples.

## ✨ Features

### Control Suite

- `button`
- `carrousel_button`
- `combobox`
  - Editable mode with search functionality
- `colorpicker`
  - Square saturation/value picker or circular hue/saturation picker with an adjustable band
- `joystick`
- `label`
  - Rich text
  - Wrapping
  - Clipping
  - Fitting
- `listbox`
  - Scrolling support
  - Unlimited items with no performance degradation
- `menu`
  - Checkable items
- `numberbox`
- `panel`
- `scrollbar`
- `spinner`
  - Optional negative/positive toggle
- `tabcontrol`
  - Adjustable magnitude circle
- `textbox`
  - Windows-style text editing
- `toggle_button`
- `trackbar`
- `window`

### Hackability

Any part of the library can be overwritten externally (`ugui.internal`) for hackability. Future compatibility not guaranteed.

## 🛠️ Building from source

The `breitbandgraphics-amalgamated.lua` and `ugui-amalgamated.lua` files are both built via the `build.py` python script.

Requirements:

- Python >= 3.9 ([official download site](https://www.python.org/downloads/))
- git bash (as included in [Git for Windows](https://git-scm.com/install/windows))

Build steps:

1. Open a git bash, then clone the repository and navigate into the repository via the following command:

```bash
git clone https://codeberg.org/mupen64/ugui.git && cd ./ugui
```

2. Create a python virtual environment and activate it:

```bash
python -m venv ./.venv
source ./.venv/Scripts/activate
```

> Note: The second line must be executed in each new terminal session in order to build.

3. Install dependencies:

```bash
pip install -r requirements.txt
```

4. Run the build script:

```
python build.py
```

That's it.  
`breitbandgraphics-amalgamated.lua` and `ugui-amalgamated.lua` should now have been created in the `./build/` directory.

## 🎥 Cross-platform Demo

ugui provides a simulated Mupen64 API environment via Love2D:

```
love host
```

## 🧪 Tests

Build the library, then run all headless test suites:

```sh
python build.py
lua test/harness.lua
```

### 🕛 Benchmarks

```sh
python build.py
lua test/harness.lua --bench
```
