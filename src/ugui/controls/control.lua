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



---@class UguiControl
---@field public uid UguiUID|UguiResolvedUID The control's local numeric identifier, unique among siblings and stable across frames. Ancestors scope its persistent state. Negative local IDs are reserved for built-in children (-1 and -2 for horizontal and vertical overflow scrollbars), leaving non-negative sibling IDs available to callers. Resolved string IDs are reserved for library-owned controls.
---@field public draw (fun(control: UguiControl))? Draws the control. Use `control._render_rect` instead of `control.rectangle`.
---@field public measure (fun(control: UguiControl, constraint: UguiVector2): UguiVector2?)? Computes the desired content size given the constraints. Returning nil means using child sizes. Must not mutate `control`.
---@field public hittest (fun(control: UguiControl, point: UguiVector2): boolean)? Provides hittesting for the control. By default, the check is whether the point is inside `control._render_rect`.
---@field public get_return_value (fun(control: UguiControl, data: any): UguiControlReturnValue)? Computes the control's current return value and updates its data; use `control._render_rect` for absolute bounds.
---@field public hittestable boolean? Whether this control instance participates in hit-testing. Defaults to `true`, except controls with a different placement default, such as labels and panels. Set this to `true` or `false` to override the default.
---@field public styler_mixin any? An optional styler mixin table which can override specific styler parameters for this control. Inherited by children.
---@field public rectangle UguiRect The control's rectangle relative to its parent's origin. Top-level controls are relative to the scene origin.
---@field public x_overflow UguiOverflow? Horizontal overflow behavior for child controls. Defaults to `ugui.overflow.visible`.
---@field public y_overflow UguiOverflow? Vertical overflow behavior for child controls. Defaults to `ugui.overflow.visible`.
---@field public is_enabled boolean? Whether the control is enabled. If nil or true, the control is enabled. A disabled ancestor disables this control too.
---@field public tooltip string? The control's tooltip. If nil, no tooltip will be shown.
---@field public context_menu UguiMenuItem[]? Items shown in a context menu when this control is right-clicked.
---@field public plaintext boolean? Whether the control's text content is drawn as plain text without rich rendering.
---@field public z_index integer? The control's Z-index. If nil, `0` is assumed.
---@field public opacity number? The control's opacity, normally in [0, 1]. Defaults to 1.
---@field public tx number? The control's horizontal translate transform in pixels. Affects hittesting and rendering, but not layout. Defaults to `0`.
---@field public ty number? The control's vertical translate transform in pixels. Affects hittesting and rendering, but not layout. Defaults to `0`.
---@field public cx number? The control's horizontal transform origin in pixels relative to the control's origin. Used by `sx`/`sy`. Defaults to `rectangle.width / 2`.
---@field public cy number? The control's vertical transform origin in pixels relative to the control's origin. Used by `sx`/`sy`. Defaults to `rectangle.height / 2`.
---@field public sx number? The control's horizontal scale factor. Affects hittesting and rendering, but not layout. Defaults to `1`.
---@field public sy number? The control's vertical scale factor. Affects hittesting and rendering, but not layout. Defaults to `1`.
---@field public in_transition UguiTransition? Runs when this UguiUID starts being placed, with progress from 0 to 1. Does not affect layout.
---@field public out_transition UguiTransition? Runs when this UguiUID stops being placed, with progress from 1 to 0. The previous visual is retained without accepting input or running placement callbacks until the exit completes.
---@field public transition UguiTransition? Fallback for both `in_transition` and `out_transition`. Explicit per-direction transitions take precedence. Reappearing during an exit reverses from the current progress.
---@field public fill UguiColorSource? The control's fill color. The fill is drawn before the control graphics. If nil, no fill will be drawn.
---@field public stroke UguiColorSource? The control's stroke color. The stroke is drawn after the control graphics. If nil, no stroke will be drawn.
---@field public stroke_style PainterStrokeStyle? The control's stroke style. Requires `stroke`. If nil, the default stroke style will be used.
---@field public border_radius UguiVector2? The control's border radii. Applies to `fill`/`stroke`, but not to styler-drawn control graphics. If nil, the control has square corners.
---@field public background_image (string | PainterImage)? Background image. Drawn before the control graphics. If nil, no background image will be drawn.
---@field public background_repeat UguiBackgroundRepeat? Background image repetition mode. Defaults to `"repeat"`. Requires `background_image`.
---@field public background_position UguiVector2? Background image offset in pixels from the control's top-left corner. Requires `background_image`.
---@field public background_size UguiBackgroundSize? Background image dimensions in pixels, `"auto"`, `"cover"`, or `"contain"`. Requires `background_image`.
---@field public background_nineslice_source PainterRect? Source rectangle for nine-slice rendering. Requires `background_image` and `background_nineslice_center`.
---@field public background_nineslice_center PainterRect? Center rectangle for nine-slice rendering. Requires `background_image` and `background_nineslice_source`.
---@field public _uid UguiResolvedUID? **Internal, only use when authoring controls.** The resolved hierarchical identifier. Use this for state lookups and input identity comparisons, not `uid`.
---@field public _render_rect UguiRect? **Internal, only use when authoring controls.** The control's effective rectangle.
---@field public _t_opacity number? **Internal, only use when authoring transitions.** Opacity override, clamped for rendering without mutating `opacity`.
---@field public _t_tx number? **Internal, only use when authoring transitions.** Horizontal translation override.
---@field public _t_ty number? **Internal, only use when authoring transitions.** Vertical translation override.
---@field private _overflow_scrollbar boolean? Whether this is a fixed overflow scrollbar child.

---The base class for all controls.
