# 4.0.0

### ✨ Features

- **core** Added global GUI scaling support (via `Environment.scale` in `ugui.begin_frame`).
- **core** Added per-control `fill`, `stroke`, `stroke_style`, and `border_radius` properties, as well as `background` support with various image properties.
- **core** Added `ControlRegistryEntry.uids()` to retrieve the number of UID slots reserved by a control instance.
- **core** Added `mouse_events` to `Environment`.
- **panel** Added a panel control.
- **core** Added a debug view showing frametime, FPS, and hot logic/draw controls when `ugui.DEBUG = true`.
- **label** Added `wrap`, `clip`, and `fit` parameters, including wrapping and fitting support for rich text.
- **label** Made labels non-hittestable by default.
- **combobox** Added editing and filtering support through the `editable` field.
- **combobox** Added keyboard support for editable comboboxes and configurable signal and selected-index change behavior.
- **spinner** Materialized as a real control.
- **tabcontrol** Materialized as a real control.
- **listbox** Improved scrolling and selection behavior.
- **textbox** Improved Ctrl+Backspace behavior.
- **textbox** Added delete key support.
- **textbox** Improved navigation (Shift+Click, Shift+arrow keys).
- **textbox** Added undo/redo.
- **textbox** Added double and triple click selection extending.
- **textbox** Made caret blink reset when typing.
- **textbox** Added `text_x_align`.
- **textbox** Added horizontal scrolling.
- **numberbox** Added support for variable-width fonts.
- **scrollbar** Added Shift+Click to jump scroll directly to the mouse.
- **scrollbar** Added line-based scrolling support.
- **nineslice** Added typed nineslice styles.
- **styler** Made default icons nicer.
- **breitbandgraphics** Added `draw_image2`.

### ⚡ Performance

- **core** Optimized rich text parsing.
- **core** Optimized scene sorting.
- **core** Optimized event dispatching.
- **core** Optimized UID checks.
- **styler** Optimized rich text rendering.
- **styler** Removed unnecessary text measurement in `draw_list_item`.
- **styler** Changed `draw_carrousel_button` to avoid deep cloning.
- **joystick** Changed to avoid an expensive deep clone in the hot path.
- **ext** Removed nineslice image caching.

### 🐞 Bugfixes

- **ext** Fixed `draw_list_item` passing wrong data to `draw_rich_text`.
- **ext** Fixed `draw_icon` having the wrong path passed into them.
- **textbox** Fixed one frame of unintended rendering delay.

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

### Type changes (non-runtime-breaking)

ugui has replaced various BreitbandGraphics types with ugui-specific equivalents:

- `Rectangle` -> `UguiRect`
- `Vector2` -> `UguiVector2`
- `Color` -> `UguiRGBA8`
- `ColorSource` -> `UguiColorSource`
- `Alignment` -> `UguiAlignment`, and `BreitbandGraphics.alignment` -> `ugui.alignment`

Replace references to these in your code if you're using them in a direct ugui context.
If you're using the BreitbandGraphics types directly, you don't need to change anything.

This doesn't affect runtime behavior.

### BreitbandGraphics decoupling

ugui no longer requires BreitbandGraphics.

If you were pulling it in only for ugui, but not using it directly, you can remove it from your project:

```diff
-BreitbandGraphics = dofile(folder .. 'breitbandgraphics-amalgamated.lua')
```

#### Scrollbar line-based scrolling

`scrollbar.value` and `scrollbar.ratio` are deprecated. To adopt line-based scrolling, replace them with all three new properties:

- `unit`: The current zero-based scroll offset.
- `units`: The total content size.
- `unit_size`: The visible page size, in the same units as `units`.

Use consistent units, such as pixels, lines, or characters. `units` and `unit_size` must be positive integers. `unit` is an integer clamped to `0..max(units - unit_size, 0)`. `ugui.scrollbar` returns the new integer offset instead of a normalized value when using these properties.

For 1000 pixels of content in a 200-pixel viewport:

```diff
-local value = 0
+local unit = 0

-value = ugui.scrollbar({
+unit = ugui.scrollbar({
     uid = 1,
     rectangle = {x = 0, y = 0, width = 17, height = 200},
-    value = value,
-    ratio = 0.2,
+    unit = unit,
+    units = 1000,
+    unit_size = 200,
 })
```

To migrate a saved normalized value, use `math.floor(value * math.max(units - unit_size, 0) + 0.5)`. Listbox users don't need to change their control properties.

Mouse behavior changes apply to both APIs: clicking the track scrolls by one page instead of starting a drag, holding repeats, and Shift+Click centers the thumb under the mouse and starts dragging.

#### Other adoption notes

- `combobox` now reserves 5 UID slots instead of 3. Adjust sequential UIDs accordingly if they're hardcoded. Prefer `ugui.registry.combobox.uids()` when allocating IDs.
- `spinner` is now a real control and reserves 4 UID slots. Adjust sequential UIDs accordingly if they're hardcoded. Prefer `ugui.registry.spinner.uids()` when allocating IDs.
- `tabcontrol` is now a real control and reserves one parent UID plus one UID per tab. Adjust sequential UIDs accordingly if they're hardcoded. Prefer `ugui.registry.tabcontrol.uids(control)` when allocating IDs.
- A per-frame `shift` modifier must be provided in the environment passed to `ugui.begin_frame`:

```lua
local mup_input = input.get()
ugui.begin_frame({ ..., shift = mup_input.shift })
```

- `Environment.wheel` is deprecated in favor of `Environment.mouse_events`:

```diff
+local stored_mouse_events = {}

emu.atpaint(function()
    ugui.begin_frame({
-        wheel = stored_wheel,
+        mouse_events = stored_mouse_events,
    })
    ugui.end_frame()
+    stored_mouse_events = {}
end)

+emu.atmouse(function(e)
+    stored_mouse_events[#stored_mouse_events + 1] = e
+end)
```
