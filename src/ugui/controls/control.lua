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

ugui.tooltip_style = {
    delay = 0.2,
    padding = 4,
}

---@class UguiControl
---@field public uid UID The unique identifier of the control.
---@field public draw (fun(control: UguiControl))? Draws the control. Use `local data = ugui.internal.control_data[control.uid]; data.render_rect` for absolute bounds.
---@field public hittest (fun(control: UguiControl, point: UguiVector2): boolean)? Provides hittesting for the control. By default, the check is whether the point is inside `data.render_rect`.
---@field public measure (fun(control: UguiControl, constraint: UguiVector2): UguiVector2)? Computes the desired size of a control given the specified constraints. By default, returns a zero size.
---@field public get_return_value (fun(control: UguiControl, data: any): ControlReturnValue)? Computes the control's current return value and updates its data; use `data.render_rect` for absolute bounds.
---@field public hittestable boolean? Whether this control instance participates in hit-testing. Defaults to `true`, except controls with a different placement default, such as labels and panels. Set this to `true` or `false` to override the default.
---@field public style any? Freeform style data. When provided, the table is merged into `ugui.<type>_style`, if it exists. That is then used by the control.
---@field public x number? The control's x offset from its parent's origin. Defaults to `0`.
---@field public y number? The control's y offset from its parent's origin. Defaults to `0`.
---@field public w (number|"auto")? The control's width. Defaults to `"auto"`.
---@field public h (number|"auto")? The control's height. Defaults to `"auto"`.
---@field public pl number? Left padding. Defaults to `0`.
---@field public pr number? Right padding. Defaults to `0`.
---@field public pt number? Top padding. Defaults to `0`.
---@field public pb number? Bottom padding. Defaults to `0`.
---@field public px number? Left/right padding. Equivalent to setting `pl` and `pr` to the same value. Defaults to `0`.
---@field public py number? Top/bottom padding. Equivalent to setting `pt` and `pb` to the same value. Defaults to `0`.
---@field public p number? Left/right/top/bottom padding. Equivalent to setting `pl`, `pr`, `pt`, and `pb` to the same value. Defaults to `0`.
---@field public clip_children boolean? Whether to clip child controls to this control's rectangle. Defaults to false.
---@field public is_enabled boolean? Whether the control is enabled. If nil or true, the control is enabled. A disabled ancestor disables this control too.
---@field public tooltip RichText? The control's tooltip. If nil, no tooltip will be shown.
---@field public context_menu MenuItem[]? Items shown in a context menu when this control is right-clicked.
---@field public plaintext boolean? Whether the control's text content is drawn as plain text without rich rendering.
---@field public z_index integer? The control's Z-index. If nil, `0` is assumed.
---@field public opacity number? The control's opacity in range [0, 1]. Affects children multiplicatively. Defaults to 1.
---@field public text_antialiased boolean? Whether the control's text is anti-aliased. Inherited by children. Defaults to `true`.
---@field public text_color UguiColorSource? The control's text color. Note that not all controls use this. Inherited by children. If no value is inherited and none is provided, `#000000` is assumed.
---@field public font_size number? The control's text font size. Inherited by children. If `nil`, the standard styler default is used.
---@field public font_name string? The control's text font family. Inherited by children. If `nil`, the standard styler default is used.
---@field public icon_size number? The size of rich-text icons. Inherited by children. If `nil`, the standard styler default is used.
---@field public text_wrap boolean? Whether text wraps at control bounds. Inherited by children. If no value can be resolved, `false` is assumed.
---@field public text_clip boolean? Whether text is clipped to control bounds. Inherited by children. If no value can be resolved, `false` is assumed.
---@field public text_fit boolean? Whether text is scaled to fit control bounds. Inherited by children. If no value can be resolved, `false` is assumed.
---@field public text_align_x UguiAlignment? Horizontal text alignment. Inherited by children. If no value can be resolved, `alignment.center` is assumed.
---@field public text_align_y UguiAlignment? Vertical text alignment. Inherited by children. If no value can be resolved, `alignment.center` is assumed.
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
---@field public _enabled boolean? **Internal. Don't read or write.**

---The base class for all controls.
