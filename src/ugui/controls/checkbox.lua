--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class CheckBox : UguiControl
---@field public checked boolean? Whether the checkbox is checked. If nil, it is unchecked.
---@field public text RichText? The accompanying text.
---@field public checkbox_gap? number The gap between the indicator and text.
---@field public checkbox_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public checkbox_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public checkbox_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---A checkbox which can be toggled on and off.

ugui.checkbox_mixin = {
    checkbox_gap = 4,
    checkbox_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FFFFFF'),
    },
    checkbox_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#171717'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#0078D7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    checkbox_text_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#A0A0A0'),
    },
}

local function checkbox_get_uids()
    local n = 1

    local label_checkmark<const> = n
    n = n + ugui.label_uids()

    local label_text<const> = n
    n = n + ugui.label_uids()

    return {total = n, label_checkmark = label_checkmark, label_text = label_text}
end
local checkbox_uids<const> = checkbox_get_uids()

---Gets the number of UID slots reserved by a CheckBox.
---@return integer
ugui.checkbox_uids = function()
    return checkbox_uids.total
end

---@param control CheckBox
---@param data UguiControlData
---@return ControlReturnValue
local function checkbox_get_return_value(control, data)
    data.checked = control.checked or false

    local clicked = ugui.internal.clicked_control == control.uid
    if clicked then
        data.checked = not data.checked
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, clicked)

    return {
        primary = data.checked,
        meta = {
            signal_change = data.signal_change,
        },
    }
end

---Provides custom drawing for CheckBox.
---@param control CheckBox
ugui.checkbox_draw = function(control)
    local data = ugui.internal.control_data[control.uid]
    local visual_state = ugui.get_visual_state(control)
    local rectangle = data.render_rect
    local indicator_size = math.min(
        math.max(0, rectangle.height),
        ugui.internal.get_inherited_prop_value(control, 'icon_size') + 4
    )
    local indicator_rectangle = {
        x = rectangle.x,
        y = rectangle.y + (rectangle.height - indicator_size) / 2,
        width = indicator_size,
        height = indicator_size,
    }

    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(indicator_rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.checkbox_border_colors[visual_state]))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(indicator_rectangle, -1)))
    p:fill(ugui.internal.color_source_to_painter_color(control.checkbox_back_colors[visual_state]))
end

---Places a CheckBox.
---@param control CheckBox The control table.
---@param fn fun()? A callback whose placed controls become children of the checkbox.
---@return boolean, Meta # The new checked state.
ugui.checkbox = function(control, fn)
    ugui.internal.assert(type(control.checked) == 'boolean' or control.checked == nil,
        'expected checked to be boolean or nil')
    ugui.internal.assert(type(control.text) == 'string' or control.text == nil,
        'expected text to be string or nil')

    control = ugui.internal.deep_merge(ugui.checkbox_mixin, control)
    control.draw = control.draw or ugui.checkbox_draw
    control.get_return_value = control.get_return_value or checkbox_get_return_value

    local result = ugui.internal.control(control, 'checkbox', function()
        local data = ugui.internal.control_data[control.uid]
        local visual_state = ugui.get_visual_state(control)
        local text_color = control.checkbox_text_colors[visual_state]
        local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
        local indicator_size = math.min(
            math.max(0, data.render_rect.height),
            icon_size + 4
        )
        local text_x = indicator_size + control.checkbox_gap

        ugui.label({
            uid = control.uid + checkbox_uids.label_checkmark,
            x = 0,
            w = indicator_size,
            h = control.h,
            text = data.checked and '[icon:checkmark]' or '',
            text_color = text_color,
            hittestable = false,
            text_fit = true,
        })
        ugui.label({
            uid = control.uid + checkbox_uids.label_text,
            x = text_x,
            w = math.max(0, control.w - text_x),
            h = control.h,
            text = control.text or '',
            text_color = text_color,
            text_align_x = ugui.alignment.start,
            hittestable = false,
        })

        if fn then
            fn()
        end
    end)

    return result.primary, result.meta
end
