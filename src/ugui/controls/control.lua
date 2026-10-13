--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@alias UguiRect { x: number, y: number, width: number, height: number }

---@alias UguiVector2 { x: number, y: number }

---@class UguiRGBA8
---@field public r integer The red channel in the range 0 - 255.
---@field public g integer The green channel in the range 0 - 255.
---@field public b integer The blue channel in the range 0 - 255.
---@field public a integer? The alpha channel in the range 0 - 255. If nil, 255 is assumed.

---@class UguiRGBAF
---@field public r number The red channel in the range 0.0 - 1.0.
---@field public g number The green channel in the range 0.0 - 1.0.
---@field public b number The blue channel in the range 0.0 - 1.0.
---@field public a number? The alpha channel in the range 0.0 - 1.0. If nil, 1.0 is assumed.

---@alias UguiArrayColor { [1]: integer, [2]: integer, [3]: integer, [4]: integer? }
---An integer color array in the format `{r, g, b, a?}`, with channels in the range 0 - 255.

---@alias UguiArrayFloatColor { [1]: number, [2]: number, [3]: number, [4]: number? }
---An integer color array in the format `{r, g, b, a?}`, with channels in the range 0.0 - 1.0.

---@alias UguiHexColor string
---A hexadecimal color string in the format `#RRGGBB` or `#RRGGBBAA`.

---@alias UguiRawColor integer
---A raw color value in the format `0xRRGGBBAA`.

---@alias UguiColorSource UguiRGBA8|UguiRGBAF|UguiArrayColor|UguiArrayFloatColor|UguiHexColor|UguiRawColor
---A color-providing object that can be converted to a color.

---@alias UguiBackgroundRepeat "repeat" | "repeat-x" | "repeat-y" | "no-repeat"

---@alias UguiBackgroundSize "auto" | "cover" | "contain" | UguiVector2
---@alias UguiOverflow "visible" | "clip" | "scroll"

ugui.tooltip_style = {
    delay = 0.2,
    padding = 4,
}

---@class UguiCoreProperties
---@field public is_enabled boolean? Whether controls are enabled. If nil or true, controls are enabled. A disabled ancestor or frame disables its controls too.
---@field public opacity number? The opacity in range [0, 1]. Limits child opacity. Defaults to 1.
---@field public plaintext boolean? Whether text content is drawn as plain text without rich rendering.
---@field public text_antialiased boolean? Whether text is anti-aliased.
---@field public text_color UguiColorSource? The text color. Note that not all controls use this.
---@field public font_size number? The text font size.
---@field public font_name string? The text font family.
---@field public icon_size number? The size of rich-text icons.
---Properties that are inherited to children.

---@class UguiControlData
---@field public render_rect UguiRect? The control's bounds in screen coordinates. Takes one frame to stabilize to non-nil after a control is placed.
---@field public desired_size UguiVector2? The control's desired size. Takes one frame to stabilize to non-nil after a control is placed.
---@field public ugui_scroll_x number? Horizontal scroll position, normalized to [0, 1].
---@field public ugui_scroll_y number? Vertical scroll position, normalized to [0, 1].
---@field public primary any The primary return value.
---@field signal_change SignalChangeState The signal change state.
---@field [string] any User data.
---Represents cross-frame persistent data for a control.

---@alias UguiEventType "mousedown" | "mouseup" | "mousemove" | "mouseenter" | "mouseleave" | "click" | "wheel" | "keydown" | "keyup" | "text" | "focus" | "focuslost"

---T is the originating target's control type; `current` remains UguiControl because it may be an ancestor during bubbling.
---@class UguiEvent<T>
---@field public type UguiEventType The event type.
---@field public target T The control the event originated from.
---@field public target_data UguiControlData The target control's persistent data.
---@field public current UguiControl The control whose handler is currently running. Equals `target` for direct delivery.
---@field public cancelable boolean Whether the default action can be prevented.
---@field public handled boolean Set to `true` to prevent further propagation.
---@field public cancelled boolean Set to `true` to prevent the default action.

---@class UguiInputEvent<T> : UguiEvent<T>
---@field public ctrl boolean Whether the Ctrl key was held when the event occurred.
---@field public alt boolean Whether the Alt key was held when the event occurred.
---@field public shift boolean Whether the Shift key was held when the event occurred.
---@field public meta boolean Whether the Meta key was held when the event occurred.

---@class UguiMouseEvent<T> : UguiInputEvent<T>
---@field public position UguiVector2 The mouse position relative to `Control.rectangle`'s origin.

---@class UguiMouseButtonEvent<T> : UguiMouseEvent<T>
---@field public button MouseButton The mouse button.
---@field public click_count integer The consecutive click count, i.e. `1` for a single click, `2` for a double-click, `3` for a triple-click, etc...

---@class UguiMouseDownEvent<T> : UguiMouseButtonEvent<T>
---@field public type "mousedown"
---A mouse button was pressed, before the control's default press action.

---@class UguiMouseUpEvent<T> : UguiMouseButtonEvent<T>
---@field public type "mouseup"
---A mouse button was released, before the control's default release action.

---@class UguiMouseMoveEvent<T> : UguiMouseEvent<T>
---@field public type "mousemove"
---The mouse moved over the control, or while the control had mouse capture.

---@class UguiMouseEnterEvent<T> : UguiMouseEvent<T>
---@field public type "mouseenter"
---The mouse entered the control.

---@class UguiMouseLeaveEvent<T> : UguiMouseEvent<T>
---@field public type "mouseleave"
---The mouse left the control.

---@class UguiClickEvent<T> : UguiMouseButtonEvent<T>
---@field public type "click"
---The control was clicked.

---@class UguiWheelEvent<T> : UguiMouseEvent<T>
---@field public type "wheel"
---@field public delta UguiVector2 The scroll delta, with components being either `-1`, `0`, or `1`.
---The mouse wheel scrolled.

---@class UguiKeyEvent<T> : UguiInputEvent<T>
---@field public keycode Keycode? The pressed key.

---@class UguiKeyDownEvent<T> : UguiKeyEvent<T>
---@field public type "keydown"
---@field public is_repeat boolean Whether this is an auto-repeated key down.
---A key was pressed.

---@class UguiKeyUpEvent<T> : UguiKeyEvent<T>
---@field public type "keyup"
---A key was released.

---@class UguiTextEvent<T> : UguiInputEvent<T>
---@field public type "text"
---@field public text string The text.
---A block of text was typed.

---@class UguiFocusEvent<T> : UguiEvent<T>
---@field public type "focus"
---The control gained keyboard focus.

---@class UguiUnfocusEvent<T> : UguiEvent<T>
---@field public type "focuslost"
---The control lost keyboard focus.

---@alias UguiMouseDownHandler<T> fun(e: UguiMouseDownEvent<T>)
---@alias UguiMouseUpHandler<T> fun(e: UguiMouseUpEvent<T>)
---@alias UguiMouseMoveHandler<T> fun(e: UguiMouseMoveEvent<T>)
---@alias UguiMouseEnterHandler<T> fun(e: UguiMouseEnterEvent<T>)
---@alias UguiMouseLeaveHandler<T> fun(e: UguiMouseLeaveEvent<T>)
---@alias UguiClickHandler<T> fun(e: UguiClickEvent<T>)
---@alias UguiWheelHandler<T> fun(e: UguiWheelEvent<T>)
---@alias UguiKeyDownHandler<T> fun(e: UguiKeyDownEvent<T>)
---@alias UguiKeyUpHandler<T> fun(e: UguiKeyUpEvent<T>)
---@alias UguiTextHandler<T> fun(e: UguiTextEvent<T>)
---@alias UguiFocusHandler<T> fun(e: UguiFocusEvent<T>)
---@alias UguiUnfocusHandler<T> fun(e: UguiUnfocusEvent<T>)

---@class UguiControl : UguiCoreProperties
---@field public uid UID The unique identifier of the control.
---@field public draw (fun(control: UguiControl, data: UguiControlData))? Draws the control.
---@field public hittest (fun(control: UguiControl, point: UguiVector2): boolean)? Provides hittesting for the control. By default, the check is whether the point is inside `data.render_rect`.
---@field public measure (fun(control: UguiControl, constraint: UguiVector2): UguiVector2)? Computes the desired size of a control given the specified constraints. By default, returns a zero size.
---@field public logic (fun(control: UguiControl, data: UguiControlData))? Executes control logic. This should update `data.primary` and `data.signal_change` as needed.
---@field public hittestable boolean? Whether this control instance participates in hit-testing. Defaults to `true`, except controls with a different placement default, such as labels and panels. Set this to `true` or `false` to override the default.
---@field public x (number|UguiUnit)? The control's x offset from its parent's origin. See `UguiUnit` for how to construct a complex unit. Defaults to `0`.
---@field public y (number|UguiUnit)? The control's y offset from its parent's origin. See `UguiUnit` for how to construct a complex unit. Defaults to `0`.
---@field public w (number|UguiUnit)? The control's width. Defaults to `ugui.auto()`.
---@field public h (number|UguiUnit)? The control's height. Defaults to `ugui.auto()`.
---@field public pl number? Left padding. Defaults to `0`.
---@field public pr number? Right padding. Defaults to `0`.
---@field public pt number? Top padding. Defaults to `0`.
---@field public pb number? Bottom padding. Defaults to `0`.
---@field public px number? Left/right padding. Equivalent to setting `pl` and `pr` to the same value. Defaults to `0`.
---@field public py number? Top/bottom padding. Equivalent to setting `pt` and `pb` to the same value. Defaults to `0`.
---@field public p number? Left/right/top/bottom padding. Equivalent to setting `pl`, `pr`, `pt`, and `pb` to the same value. Defaults to `0`.
---@field public x_overflow UguiOverflow? How child controls overflow this control horizontally. Defaults to "visible". "scroll" clips overflowing children and creates a horizontal scrollbar at `uid + 1` when needed.
---@field public y_overflow UguiOverflow? How child controls overflow this control vertically. Defaults to "visible". "scroll" clips overflowing children and creates a vertical scrollbar at `uid + 2` when needed.
---@field public stack ("h" | "v")? Lays out direct children in placement order horizontally ("h") or vertically ("v"), with stack-axis offsets adding space before each child and shifting following siblings. Cross-axis offsets are preserved. If nil, children retain their explicit positions.
---@field public stack_gap number? The gap between direct children. Defaults to 0. Only applies when `stack` is not nil.
---@field public tooltip RichText? The control's tooltip. If nil, no tooltip will be shown.
---@field public context_menu MenuItem[]? Items shown in a context menu when this control is right-clicked.
---@field public z_index integer? The control's Z-index. If nil, `0` is assumed.
---@field public rotate_z number? Rotation around the Z axis in radians, applied around the control's center. Affects the control and its descendants during rendering and hittesting. Defaults to `0`.
---@field public fill UguiColorSource? The control's fill color. The fill is drawn before the control graphics. If nil, no fill will be drawn.
---@field public stroke UguiColorSource? The control's stroke color. The stroke is drawn after the control graphics. If nil, no stroke will be drawn.
---@field public stroke_style PainterStrokeStyle? The control's stroke style. Requires `stroke`. If nil, the default stroke style will be used.
---@field public border_radius UguiVector2? The control's border radii. Applies to `fill`/`stroke`, but not to custom-drawn control graphics. If nil, the control has square corners.
---@field public background_image (string | PainterImage)? Background image. Drawn before the control graphics. If nil, no background image will be drawn.
---@field public background_repeat UguiBackgroundRepeat? Background image repetition mode. Defaults to `"repeat"`. Requires `background_image`.
---@field public background_position UguiVector2? Background image offset in pixels from the control's top-left corner. Requires `background_image`.
---@field public background_size UguiBackgroundSize? Background image dimensions in pixels, `"auto"`, `"cover"`, or `"contain"`. Requires `background_image`.
---@field public background_nineslice_source PainterRect? Source rectangle for nine-slice rendering. Requires `background_image` and `background_nineslice_center`.
---@field public background_nineslice_center PainterRect? Center rectangle for nine-slice rendering. Requires `background_image` and `background_nineslice_source`.
---@field public onmousedown UguiMouseDownHandler<UguiControl>? Handler for mouse button presses.
---@field public onmousedowncapture UguiMouseDownHandler<UguiControl>? Capture handler for mouse button presses.
---@field public onmouseup UguiMouseUpHandler<UguiControl>? Handler for mouse button releases.
---@field public onmouseupcapture UguiMouseUpHandler<UguiControl>? Capture handler for mouse button releases.
---@field public onmousemove UguiMouseMoveHandler<UguiControl>? Handler for mouse movement.
---@field public onmousemovecapture UguiMouseMoveHandler<UguiControl>? Capture handler for mouse movement.
---@field public onmouseenter UguiMouseEnterHandler<UguiControl>? Handler for the mouse entering the control.
---@field public onmouseentercapture UguiMouseEnterHandler<UguiControl>? Capture handler for the mouse entering the control.
---@field public onmouseleave UguiMouseLeaveHandler<UguiControl>? Handler for the mouse leaving the control.
---@field public onmouseleavecapture UguiMouseLeaveHandler<UguiControl>? Capture handler for the mouse leaving the control.
---@field public onclick UguiClickHandler<UguiControl>? Handler for clicks.
---@field public onclickcapture UguiClickHandler<UguiControl>? Capture handler for clicks.
---@field public onwheel UguiWheelHandler<UguiControl>? Handler for mouse wheel scrolling.
---@field public onwheelcapture UguiWheelHandler<UguiControl>? Capture handler for mouse wheel scrolling.
---@field public onkeydown UguiKeyDownHandler<UguiControl>? Handler for key presses.
---@field public onkeydowncapture UguiKeyDownHandler<UguiControl>? Capture handler for key presses.
---@field public onkeyup UguiKeyUpHandler<UguiControl>? Handler for key releases.
---@field public onkeyupcapture UguiKeyUpHandler<UguiControl>? Capture handler for key releases.
---@field public ontext UguiTextHandler<UguiControl>? Handler for text input.
---@field public ontextcapture UguiTextHandler<UguiControl>? Capture handler for text input.
---@field public onfocus UguiFocusHandler<UguiControl>? Handler for gaining keyboard focus.
---@field public onfocuscapture UguiFocusHandler<UguiControl>? Capture handler for gaining keyboard focus.
---@field public onfocuslost UguiUnfocusHandler<UguiControl>? Handler for losing keyboard focus.
---@field public onfocuslostcapture UguiUnfocusHandler<UguiControl>? Capture handler for losing keyboard focus.
---@field public _enabled boolean? **Internal. Don't read or write.**
---@field public _x_expression UguiUnit? **Internal. Don't read or write.**
---@field public _y_expression UguiUnit? **Internal. Don't read or write.**
---@field public _w_expression UguiUnit? **Internal. Don't read or write.**
---@field public _h_expression UguiUnit? **Internal. Don't read or write.**
---The base class for all controls.
