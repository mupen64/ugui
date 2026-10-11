--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Label : UguiControl
---@field public text RichText The text.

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
        local text_constraints = control.text_wrap and {w = constraint.x} or nil
        local size = painter.measure_text(control.text, {family = font_name, size = font_size}, text_constraints)
        return {x = size.w, y = size.h}
    end

    return ugui.standard_styler.compute_rich_text(
        control.text,
        control.plaintext,
        font_name,
        font_size,
        control.icon_size
    ).size
end

---Provides custom drawing for Label.
---@param control Label
ugui.label_draw = function(control)
    ugui.standard_styler.draw_rich_text({
        rectangle = control._render_rect,
        align_x = control.text_align_x,
        align_y = control.text_align_y,
        text = control.text,
        color = control.text_color,
        plaintext = control.plaintext,
        font_name = control.font_name,
        font_size = control.font_size,
        icon_size = control.icon_size,
        text_antialiased = control.text_antialiased,
        wrap = control.text_wrap,
        fit = control.text_fit,
        clip = control.text_clip,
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
    control.icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size',
        ugui.standard_styler.params.icon_size)
    control.text_align_x = ugui.internal.get_inherited_prop_value(control, 'text_align_x')
    control.text_align_y = ugui.internal.get_inherited_prop_value(control, 'text_align_y')
    control.text_wrap = ugui.internal.get_inherited_prop_value(control, 'text_wrap')
    control.text_clip = ugui.internal.get_inherited_prop_value(control, 'text_clip')
    control.text_fit = ugui.internal.get_inherited_prop_value(control, 'text_fit')
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    local text_color_type = type(control.text_color)
    ugui.internal.assert(text_color_type == 'table' or text_color_type == 'string'
        or (text_color_type == 'number' and math.type(control.text_color) == 'integer'),
        'expected text_color to be a color source')
    ugui.internal.assert(type(control.font_size) == 'number' or control.font_size == nil, 'expected font_size to be number or nil')
    ugui.internal.assert(type(control.font_name) == 'string' or control.font_name == nil, 'expected font_name to be string or nil')
    ugui.internal.assert(type(control.icon_size) == 'number', 'expected icon_size to be number')
    ugui.internal.assert(type(control.text_align_x) == 'number' or control.text_align_x == nil,
        'expected text_align_x to be number or nil')
    ugui.internal.assert(type(control.text_align_y) == 'number' or control.text_align_y == nil,
        'expected text_align_y to be number or nil')
    ugui.internal.assert(type(control.text_wrap) == 'boolean' or control.text_wrap == nil,
        'expected text_wrap to be boolean or nil')
    ugui.internal.assert(type(control.text_clip) == 'boolean' or control.text_clip == nil,
        'expected text_clip to be boolean or nil')
    ugui.internal.assert(type(control.text_fit) == 'boolean' or control.text_fit == nil,
        'expected text_fit to be boolean or nil')
    if control.hittestable == nil then
        control.hittestable = false
    end
    control.draw = control.draw or ugui.label_draw
    control.measure = control.measure or label_measure

    local result = ugui.internal.control(control, 'label', fn)
    return result.primary, result.meta
end
