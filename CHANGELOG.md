# 3.2.0

### ✨ Features

- **core** Add global GUI scaling support (via `Environment.scale` in `ugui.begin_frame`)
- **core** Add per-control `fill`, `stroke`, `stroke_style`, and `border_radius` properties, as well as `background` support with various image properties.
- **core** Add `ControlRegistryEntry.uids()` to retrieve the number of UID slots reserved by a control instance.
- **panel** Add a panel control.
- **core** Add a debug view showing frametime, FPS, and hot logic/draw controls when `ugui.DEBUG = true`.
- **label** Add `wrap`, `clip`, and `fit` parameters, including wrapping and fitting support for rich text.
- **label** Make labels non-hittestable by default.
- **combobox** Add editing and filtering support through the `editable` field.
- **combobox** Add keyboard support for editable comboboxes and configurable signal and selected-index change behavior.
- **spinner** Materialize as real control.
- **tabcontrol** Materialize as real control.
- **listbox** Improve scrolling and selection behavior.
- **textbox** Enhance Ctrl+Backspace and selection behavior, including word-wise navigation and Shift-click selection extension.
- **nineslice** Add typed nineslice styles.
- **breitbandgraphics** Add `draw_image2`.
- **demos** Add the `richtext_stress` demo.
- **demos** Add animated rich-text fitting examples to the `richtext` demo.

### ⚡ Performance

- **core** Optimize rich text parsing.
- **core** Optimize scene sorting
- **core** Optimize event dispatching
- **core** Optimize UID checks
- **styler** Optimize rich text rendering.
- **styler** Remove unnecessary text measurement in `draw_list_item`.
- **styler** Avoid deep cloning in `draw_carrousel_button`.
- **joystick** Avoid an expensive deep clone in the hot path.
- **ext** Remove nineslice image caching.

### 🐞 Bugfixes

- **ext** Pass the correct data to `draw_rich_text` in `draw_list_item`.
- **ext** Use the correct path for `draw_icon` overrides.

### ⚠️ Breaking changes and migration

#### Environment simplification (breaking)

ugui no longer requires an injected environment. This removes a layer of indirection and simplifies user code.

The following APIs have been removed:

- `ugui.STATIC_ENV`
- `UguiClipboardGetDelegate`
- `UguiClipboardSetDelegate`
- `UguiClipboard`
- `UguiVKeycodes`

Remove the `ugui.STATIC_ENV` setup from user code. Keycodes are now accessed through the global Mupen API, for example:

```lua
-ugui.keycodes.VK_F1
+Mupen.VKeycodes.VK_F1
```

Users running ugui outside a Mupen environment must implement the global API themselves.

#### `carrousel_button.text` clobbering (breaking)

If user code was passing `text` into `carrousel_button` controls, remove it because the control now clobbers that value.

#### Other adoption notes

- `combobox` now reserves 5 UID slots instead of 3. Adjust sequential UIDs accordingly if they're hardcoded. Prefer `ugui.registry.combobox.uids()` when allocating IDs.
- `spinner` is now a real control and reserves 4 UID slots. Adjust sequential UIDs accordingly if they're hardcoded. Prefer `ugui.registry.spinner.uids()` when allocating IDs.
- `tabcontrol` is now a real control and reserves one parent UID plus one UID per tab. Adjust sequential UIDs accordingly if they're hardcoded. Prefer `ugui.registry.tabcontrol.uids(control)` when allocating IDs.
- A per-frame `shift` modifier must be provided in the environment passed to `ugui.begin_frame`:

```lua
local mup_input = input.get()
ugui.begin_frame({ ..., shift = mup_input.shift })
```
