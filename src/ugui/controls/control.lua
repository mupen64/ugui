--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@alias UguiBackgroundRepeat "repeat" | "repeat-x" | "repeat-y" | "no-repeat"

---@alias UguiBackgroundSize "auto" | "cover" | "contain" | Vector2

---@class Control
---@field public uid UID The unique identifier of the control.
---@field public styler_mixin any? An optional styler mixin table which can override specific styler parameters for this control.
---@field public rectangle Rectangle The rectangle in which the control is drawn.
---@field public is_enabled boolean? Whether the control is enabled. If nil or true, the control is enabled.
---@field public tooltip string? The control's tooltip. If nil, no tooltip will be shown.
---@field public plaintext boolean? Whether the control's text content is drawn as plain text without rich rendering.
---@field public z_index integer? The control's Z-index. If nil, `0` is assumed.
---@field public fill ColorSource? The control's fill color. The fill is drawn before the control graphics. If nil, no fill will be drawn.
---@field public stroke ColorSource? The control's stroke color. The stroke is drawn after the control graphics. If nil, no stroke will be drawn.
---@field public stroke_style PainterStrokeStyle? The control's stroke style. Requires `stroke`. If nil, the default stroke style will be used.
---@field public border_radius Vector2? The control's border radii. Applies to `fill`/`stroke`, but not to styler-drawn control graphics. If nil, the control has square corners.
---@field public background_image (string | PainterImage)? Background image. Drawn before the control graphics. If nil, no background image will be drawn.
---@field public background_repeat UguiBackgroundRepeat? Background image repetition mode. Defaults to `"repeat"`. Requires `background_image`.
---@field public background_position Vector2? Background image offset in pixels from the control's top-left corner. Requires `background_image`.
---@field public background_size UguiBackgroundSize? Background image dimensions in pixels, `"auto"`, `"cover"`, or `"contain"`. Requires `background_image`.
---@field public background_nineslice_source PainterRect? Source rectangle for nine-slice rendering. Requires `background_image` and `background_nineslice_center`.
---@field public background_nineslice_center PainterRect? Center rectangle for nine-slice rendering. Requires `background_image` and `background_nineslice_source`.

---The base class for all controls.
