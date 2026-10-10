--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Label : UguiControl
---@field public text RichText The text.
---@field public align_x UguiAlignment? The text's horizontal alignment inside the control rectangle. If `nil`, `alignment.center` is assumed.
---@field public align_y UguiAlignment? The text's vertical alignment inside the control rectangle. If `nil`, `alignment.center` is assumed.
---@field public wrap boolean? Whether the text wraps at the control rectangle's edges. If `nil`, false is assumed.
---@field public clip boolean? Whether the text is clipped to the control rectangle. If `nil`, false is assumed.
---@field public fit boolean? Whether the text is scaled to fit the control rectangle. If `nil`, false is assumed.
---A label that contains text. Color is provided via `UguiControl.text_color`.

---Gets the number of UID slots reserved by a Label.
---@return integer
ugui.label_uids = function()
    return 1
end


local label_measure = function(control, constraint)
    local font_name = control.font_name or ugui.standard_styler.params.font_name
    local font_size = control.font_size or ugui.standard_styler.params.font_size

    if control.plaintext or control.text:find('[', 1, true) == nil then
        local text_constraints = control.wrap and {w = constraint.x} or nil
        local size = painter.measure_text(control.text, {family = font_name, size = font_size}, text_constraints)
        return {x = size.w, y = size.h}
    end

    return ugui.standard_styler.compute_rich_text(
        control.text,
        control.plaintext,
        font_name,
        font_size
    ).size
end

---Provides custom drawing for Label.
---@param control Label
ugui.label_draw = function(control)
    ugui.standard_styler.draw_rich_text({
        rectangle = control._render_rect,
        align_x = control.align_x,
        align_y = control.align_y,
        text = control.text,
        color = control.text_color,
        plaintext = control.plaintext,
        font_name = control.font_name,
        font_size = control.font_size,
        text_antialiased = control.text_antialiased,
        wrap = control.wrap,
        fit = control.fit,
        clip = control.clip,
    })
end

---Places a Label.
---@param control Label The control table.
---@param fn fun()? A callback whose placed controls become children of the label.
---@return nil, Meta # Nothing.
ugui.label = function(control, fn)
    control.text_color = ugui.internal.get_inherited_prop_value(
        control,
        'text_color',
        ugui.standard_styler.text_color
    )
    control.font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    control.font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    local text_color_type = type(control.text_color)
    ugui.internal.assert(text_color_type == 'table' or text_color_type == 'string'
        or (text_color_type == 'number' and math.type(control.text_color) == 'integer'),
        'expected text_color to be a color source')
    ugui.internal.assert(type(control.font_size) == 'number' or control.font_size == nil, 'expected font_size to be number or nil')
    ugui.internal.assert(type(control.font_name) == 'string' or control.font_name == nil, 'expected font_name to be string or nil')
    ugui.internal.assert(type(control.align_x) == 'number' or control.align_x == nil, 'expected align_x to be number or nil')
    ugui.internal.assert(type(control.align_y) == 'number' or control.align_y == nil, 'expected align_y to be number or nil')
    ugui.internal.assert(type(control.wrap) == 'boolean' or control.wrap == nil, 'expected wrap to be boolean or nil')
    ugui.internal.assert(type(control.clip) == 'boolean' or control.clip == nil, 'expected clip to be boolean or nil')
    ugui.internal.assert(type(control.fit) == 'boolean' or control.fit == nil, 'expected fit to be boolean or nil')
    if control.hittestable == nil then
        control.hittestable = false
    end
    control.draw = control.draw or ugui.label_draw
    control.measure = control.measure or label_measure

    local result = ugui.internal.control(control, 'label', fn)
    return result.primary, result.meta
end
