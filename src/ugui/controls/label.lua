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


local function get_label_text_properties(control)
    return {
        text_color = ugui.internal.get_inherited_prop_value(control, 'text_color'),
        font_size = ugui.internal.get_inherited_prop_value(control, 'font_size'),
        font_name = ugui.internal.get_inherited_prop_value(control, 'font_name'),
        icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size'),
        text_align_x = ugui.internal.get_inherited_prop_value(control, 'text_align_x'),
        text_align_y = ugui.internal.get_inherited_prop_value(control, 'text_align_y'),
        text_wrap = ugui.internal.get_inherited_prop_value(control, 'text_wrap'),
        text_clip = ugui.internal.get_inherited_prop_value(control, 'text_clip'),
        text_fit = ugui.internal.get_inherited_prop_value(control, 'text_fit'),
    }
end

local label_measure = function(control, constraint)
    local properties = get_label_text_properties(control)
    local font_name = properties.font_name or ugui.standard_styler.params.font_name
    local font_size = properties.font_size or ugui.standard_styler.params.font_size

    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    if plaintext or control.text:find('[', 1, true) == nil then
        local text_constraints = properties.text_wrap and {w = constraint.x} or nil
        local size = painter.measure_text(control.text, {family = font_name, size = font_size}, text_constraints)
        return {x = size.w, y = size.h}
    end

    return ugui.standard_styler.compute_rich_text(
        control.text,
        plaintext,
        font_name,
        font_size,
        properties.icon_size
    ).size
end

---Provides custom drawing for Label.
---@param control Label
ugui.label_draw = function(control)
    local properties = get_label_text_properties(control)
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local data = ugui.internal.control_data[control.uid]
    ugui.standard_styler.draw_rich_text({
        rectangle = data.render_rect,
        align_x = properties.text_align_x,
        align_y = properties.text_align_y,
        text = control.text,
        color = properties.text_color,
        plaintext = plaintext,
        font_name = properties.font_name,
        font_size = properties.font_size,
        icon_size = properties.icon_size,
        text_antialiased = text_antialiased,
        wrap = properties.text_wrap,
        fit = properties.text_fit,
        clip = properties.text_clip,
    })
end

---Places a Label.
---@param control Label The control table.
---@param fn fun()? A callback whose placed controls become children of the label.
---@return nil, Meta # Nothing.
ugui.label = function(control, fn)
    local properties = get_label_text_properties(control)
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    ugui.internal.assert(type(properties.text_color) == 'table' or type(properties.text_color) == 'string'
        or (type(properties.text_color) == 'number' and math.type(properties.text_color) == 'integer'),
        'expected text_color to be a color source')
    ugui.internal.assert(type(properties.font_size) == 'number' or properties.font_size == nil,
        'expected font_size to be number or nil')
    ugui.internal.assert(type(properties.font_name) == 'string' or properties.font_name == nil,
        'expected font_name to be string or nil')
    ugui.internal.assert(type(properties.icon_size) == 'number', 'expected icon_size to be number')
    ugui.internal.assert(type(properties.text_align_x) == 'number' or properties.text_align_x == nil,
        'expected text_align_x to be number or nil')
    ugui.internal.assert(type(properties.text_align_y) == 'number' or properties.text_align_y == nil,
        'expected text_align_y to be number or nil')
    ugui.internal.assert(type(properties.text_wrap) == 'boolean' or properties.text_wrap == nil,
        'expected text_wrap to be boolean or nil')
    ugui.internal.assert(type(properties.text_clip) == 'boolean' or properties.text_clip == nil,
        'expected text_clip to be boolean or nil')
    ugui.internal.assert(type(properties.text_fit) == 'boolean' or properties.text_fit == nil,
        'expected text_fit to be boolean or nil')
    ugui.internal.assert(type(plaintext) == 'boolean', 'expected plaintext to be boolean')
    if control.hittestable == nil then
        control.hittestable = false
    end
    control.draw = control.draw or ugui.label_draw
    control.measure = control.measure or label_measure

    local result = ugui.internal.control(control, 'label', fn)
    return result.primary, result.meta
end
