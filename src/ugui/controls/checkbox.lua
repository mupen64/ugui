--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class CheckBox : UguiControl
---@field public checked boolean? Whether the checkbox is checked. If nil, it is unchecked.
---@field public text RichText? The accompanying text.
---A checkbox which can be toggled on and off.

ugui.checkbox_style = {
    padding = {x = 2, y = 0},
    back = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FFFFFF'),
    },
    border = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#171717'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#0078D7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    text = {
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
---@param data any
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
    local visual_state = ugui.get_visual_state(control)
    local rectangle = control._render_rect
    local padding = control.style.padding.x
    local indicator_size = math.min(
        math.max(0, rectangle.height - padding * 2),
        ugui.standard_styler.params.icon_size + 4
    )
    local indicator_rectangle = {
        x = rectangle.x + padding,
        y = rectangle.y + (rectangle.height - indicator_size) / 2,
        width = indicator_size,
        height = indicator_size,
    }

    ugui.standard_styler.draw_edit_frame(control, indicator_rectangle, visual_state)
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

    control.style = ugui.internal.deep_merge(ugui.checkbox_style, control.style)
    control.draw = control.draw or ugui.checkbox_draw
    control.get_return_value = control.get_return_value or checkbox_get_return_value

    local result = ugui.internal.control(control, 'checkbox', function()
        local data = ugui.internal.control_data[control.uid]
        local visual_state = ugui.get_visual_state(control)
        local text_color = control.text_color or control.style.text[visual_state]
        local padding = control.style.padding.x
        local indicator_size = math.min(
            math.max(0, control.h - padding * 2),
            ugui.standard_styler.params.icon_size + 4
        )

        local gap = 4
        local text_x = padding + indicator_size + gap

        ugui.label({
            uid = control.uid + checkbox_uids.label_checkmark,
            x = padding,
            w = indicator_size,
            h = control.h,
            text = data.checked and '[icon:checkmark]' or '',
            text_color = text_color,
            text_wrap = control.text_wrap,
            text_clip = control.text_clip ~= false,
            text_fit = control.text_fit,
            hittestable = false,
        })
        ugui.label({
            uid = control.uid + checkbox_uids.label_text,
            x = text_x,
            w = math.max(0, control.w - text_x),
            h = control.h,
            text = control.text or '',
            text_color = text_color,
            plaintext = control.plaintext,
            text_align_x = control.text_align_x or ugui.alignment.start,
            text_wrap = control.text_wrap,
            text_clip = control.text_clip ~= false,
            text_fit = control.text_fit,
            hittestable = false,
        })

        if fn then
            fn()
        end
    end)

    return result.primary, result.meta
end
