--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Label : UguiControl
---@field public text RichText The text.
---@field public wrap boolean? Whether text wraps at control bounds.
---@field public clip boolean? Whether text is clipped to control bounds.
---@field public fit boolean? Whether text is scaled to fit control bounds.
---@field public align_x UguiAlignment? Horizontal text alignment.
---@field public align_y UguiAlignment? Vertical text alignment.

---A label that contains text. Color is provided via `UguiControl.text_color`.

local function label_get_text_properties(control)
    return {
        text_color = ugui.internal.get_inherited_prop_value(control, 'text_color'),
        font_size = ugui.internal.get_inherited_prop_value(control, 'font_size'),
        font_name = ugui.internal.get_inherited_prop_value(control, 'font_name'),
        icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size'),
    }
end

local label_measure = function(control, constraint)
    local properties = label_get_text_properties(control)

    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    if plaintext or control.text:find('[', 1, true) == nil then
        local text_constraints = control.wrap and {w = constraint.x} or nil
        local size = painter.measure_text(control.text, {family = properties.font_name, size = properties.font_size}, text_constraints)
        return {x = size.w, y = size.h}
    end

    return ugui.internal.compute_rich_text(
        control.text,
        plaintext,
        properties.font_name,
        properties.font_size,
        properties.icon_size
    ).size
end

---Gets the number of UID slots reserved by a Label.
---@return integer
function ugui.label_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---Provides custom drawing for Label.
---@param control Label
---@param data UguiControlData
function ugui.label_draw(control, data)
    local properties = label_get_text_properties(control)
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    ugui.internal.draw_rich_text({
        rectangle = data.render_rect,
        align_x = control.align_x,
        align_y = control.align_y,
        text = control.text,
        color = properties.text_color,
        plaintext = plaintext,
        font_name = properties.font_name,
        font_size = properties.font_size,
        icon_size = properties.icon_size,
        text_antialiased = text_antialiased,
        wrap = control.wrap,
        fit = control.fit,
        clip = control.clip,
    })
end

ugui.label_base = {
    draw = ugui.label_draw,
    measure = label_measure,
}

---Places a Label.
---@param control Label The control table.
---@param fn fun()? A callback whose placed controls become children of the label.
---@return nil, Meta # Nothing.
function ugui.label(control, fn)
    local properties = label_get_text_properties(control)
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
    ugui.internal.assert(type(control.align_x) == 'number' or control.align_x == nil,
        'expected align_x to be number or nil')
    ugui.internal.assert(type(control.align_y) == 'number' or control.align_y == nil,
        'expected align_y to be number or nil')
    ugui.internal.assert(type(control.wrap) == 'boolean' or control.wrap == nil,
        'expected wrap to be boolean or nil')
    ugui.internal.assert(type(control.clip) == 'boolean' or control.clip == nil,
        'expected clip to be boolean or nil')
    ugui.internal.assert(type(control.fit) == 'boolean' or control.fit == nil,
        'expected fit to be boolean or nil')
    ugui.internal.assert(type(plaintext) == 'boolean', 'expected plaintext to be boolean')
    if control.hittestable == nil then
        control.hittestable = false
    end
    control = ugui.internal.deep_merge(ugui.label_base, control)

    local result = ugui.internal.control(control, 'label', fn)
    return result.primary, result.meta
end
