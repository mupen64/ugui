--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Spinner : Control
---@field public value number The spinner's numerical value.
---@field public increment number? The increment applied when the + or - buttons are clicked (negated when - is clicked). If nil, 1 is assumed.
---@field public minimum_value number? The minimum value.
---@field public maximum_value number? The maximum value.
---@field public is_horizontal boolean? Whether the increment buttons are stacked horizontally.
---A spinner, consisting of a textbox and buttons for incrementing or decrementing a number.

local function spinner_get_uids()
    local n = 1

    local textbox<const> = n
    n = n + ugui.registry.textbox.uids()

    local button_1<const> = n
    n = n + ugui.registry.button.uids()

    local button_2<const> = n
    n = n + ugui.registry.button.uids()

    local button_3<const> = n
    n = n + ugui.registry.button.uids()

    local button_4<const> = n
    n = n + ugui.registry.button.uids()

    return {total = n, textbox = textbox, button_1 = button_1, button_2 = button_2, button_3 = button_3, button_4 = button_4}
end
local spinner_uids<const> = spinner_get_uids()

---Places a Spinner.
---@param control Spinner The control table.
---@param fn fun()? The function to immediately invoke upon placing the control. In the function's context, any placed controls will be parented to this control.
---@return number, Meta # The new value.
ugui.spinner = function(control, fn)
    local textbox_uid<const> = control.uid + spinner_uids.textbox
    local button_1_uid<const> = control.uid + spinner_uids.button_1
    local button_2_uid<const> = control.uid + spinner_uids.button_2
    local button_3_uid<const> = control.uid + spinner_uids.button_3
    local button_4_uid<const> = control.uid + spinner_uids.button_4

    local _ = ugui.control(control, '', fn)
    local data = ugui.internal.control_data[control.uid]

    local increment = control.increment or 1
    local value = control.value or 0

    local function clamp_value(value)
        if control.minimum_value and control.maximum_value then
            return ugui.internal.clamp(value, control.minimum_value, control.maximum_value)
        end

        if control.minimum_value then
            return math.max(value, control.minimum_value)
        end

        if control.maximum_value then
            return math.min(value, control.maximum_value)
        end

        return value
    end

    local textbox_rect = {
        x = data.render_rect.x,
        y = data.render_rect.y,
        width = data.render_rect.width - ugui.standard_styler.params.spinner.button_size * 2,
        height = data.render_rect.height,
    }

    local new_text = ugui.textbox({
        uid = textbox_uid,
        rectangle = textbox_rect,
        text = tostring(value),
    })

    if tonumber(new_text) then
        value = clamp_value(tonumber(new_text))
    end

    if control.is_enabled ~= false
        and (BreitbandGraphics.is_point_inside_rectangle(ugui.internal.environment.mouse_position, textbox_rect) or ugui.internal.mouse_captured_control == control.uid)
    then
        if ugui.internal.is_mouse_wheel_up() then
            value = clamp_value(value + increment)
        end
        if ugui.internal.is_mouse_wheel_down() then
            value = clamp_value(value - increment)
        end
    end

    if control.is_horizontal then
        if (ugui.button({
                uid = button_1_uid,
                is_enabled = not (value == control.minimum_value),
                rectangle = {
                    x = data.render_rect.x + data.render_rect.width -
                        ugui.standard_styler.params.spinner.button_size * 2,
                    y = data.render_rect.y,
                    width = ugui.standard_styler.params.spinner.button_size,
                    height = data.render_rect.height,
                },
                text = '-',
            }))
        then
            value = clamp_value(value - increment)
        end

        if (ugui.button({
                uid = button_2_uid,
                is_enabled = not (value == control.maximum_value),
                rectangle = {
                    x = data.render_rect.x + data.render_rect.width -
                        ugui.standard_styler.params.spinner.button_size,
                    y = data.render_rect.y,
                    width = ugui.standard_styler.params.spinner.button_size,
                    height = data.render_rect.height,
                },
                text = '+',
            }))
        then
            value = clamp_value(value + increment)
        end
    else
        if (ugui.button({
                uid = button_3_uid,
                is_enabled = not (value == control.maximum_value),
                rectangle = {
                    x = data.render_rect.x + data.render_rect.width -
                        ugui.standard_styler.params.spinner.button_size * 2,
                    y = data.render_rect.y,
                    width = ugui.standard_styler.params.spinner.button_size * 2,
                    height = data.render_rect.height / 2,
                },
                text = '+',
            }))
        then
            value = clamp_value(value + increment)
        end

        if (ugui.button({
                uid = button_4_uid,
                is_enabled = not (value == control.minimum_value),
                rectangle = {
                    x = data.render_rect.x + data.render_rect.width -
                        ugui.standard_styler.params.spinner.button_size * 2,
                    y = data.render_rect.y + data.render_rect.height / 2,
                    width = ugui.standard_styler.params.spinner.button_size * 2,
                    height = data.render_rect.height / 2,
                },
                text = '-',
            }))
        then
            value = clamp_value(value - increment)
        end
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= value)

    return clamp_value(value), {signal_change = data.signal_change}
end
