--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiSpinner : UguiControl
---@field public value number The spinner's numerical value.
---@field public increment number? The increment applied when the + or - buttons are clicked (negated when - is clicked). If nil, 1 is assumed.
---@field public minimum_value number? The minimum value.
---@field public maximum_value number? The maximum value.
---@field public is_horizontal boolean? Whether the increment buttons are stacked horizontally.
---A spinner, consisting of a textbox and buttons for incrementing or decrementing a number.

local spinner_textbox_uid<const> = -3
local spinner_button_1_uid<const> = -4
local spinner_button_2_uid<const> = -5

local function initialize_spinner_data(control, data)
    data.value = control.value or 0
end

---@param control UguiSpinner
---@param data any
---@return UguiControlReturnValue
local function spinner_get_return_value(control, data)
    data.value = control.value or 0
    return {
        primary = data.value,
        meta = {signal_change = data.signal_change},
    }
end


---Places a UguiSpinner.
---@param control UguiSpinner The control table.
---@param fn fun()? A callback whose placed controls become children of the spinner.
---@return number, UguiMeta # The new value.
ugui.spinner = function(control, fn)
    ugui.internal.assert(type(control.value) == 'number' or type(control.value) == 'nil',
        'expected value to be number or nil')
    ugui.internal.assert(type(control.increment) == 'number' or type(control.increment) == 'nil',
        'expected increment to be number or nil')
    ugui.internal.assert(type(control.minimum_value) == 'number' or type(control.minimum_value) == 'nil',
        'expected minimum_value to be number or nil')
    ugui.internal.assert(type(control.maximum_value) == 'number' or type(control.maximum_value) == 'nil',
        'expected maximum_value to be number or nil')
    ugui.internal.assert(type(control.is_horizontal) == 'boolean' or type(control.is_horizontal) == 'nil',
        'expected is_horizontal to be boolean or nil')
    control.get_return_value = control.get_return_value or spinner_get_return_value

    local increment = control.increment or 1

    local function clamp_value(candidate)
        if control.minimum_value and control.maximum_value then
            return ugui.internal.clamp(candidate, control.minimum_value, control.maximum_value)
        end

        if control.minimum_value then
            return math.max(candidate, control.minimum_value)
        end

        if control.maximum_value then
            return math.min(candidate, control.maximum_value)
        end

        return candidate
    end

    local button_size<const> = ugui.standard_styler.params.spinner.button_size
    local data
    local value
    local result = ugui.internal.control(control, 'spinner', function()
        data = ugui.internal.control_data[control._uid]
        value = data.value

        local textbox_rect = {
            x = 0,
            y = 0,
            width = control.rectangle.width - button_size * 2,
            height = control.rectangle.height,
        }
        local textbox_render_rect = ugui.internal.compute_render_rect({
            uid = spinner_textbox_uid,
            rectangle = textbox_rect,
        })

        local new_text = ugui.textbox({
            uid = spinner_textbox_uid,
            rectangle = textbox_rect,
            is_enabled = ugui.internal.is_control_enabled(control),
            opacity = control.opacity,
            text = tostring(value),
        })

        local new_number = tonumber(new_text)
        if new_number then
            value = clamp_value(new_number)
        end

        local mouse_position = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
            or ugui.internal.environment.mouse_position
        if ugui.internal.is_control_enabled(control)
            and (ugui.internal.point_in_rect(mouse_position, textbox_render_rect)
                or ugui.internal.mouse_captured_control == ugui.internal.child_uid(control, spinner_textbox_uid))
        then
            if ugui.internal.environment._scroll_delta.y ~= 0 then
                value = clamp_value(value + increment * ugui.internal.environment._scroll_delta.y)
            end
        end

        if control.is_horizontal then
            if ugui.button({
                    uid = spinner_button_1_uid,
                    is_enabled = ugui.internal.is_control_enabled(control) and not (value == control.minimum_value),
                    opacity = control.opacity,
                    rectangle = {
                        x = control.rectangle.width - button_size * 2,
                        y = 0,
                        width = button_size,
                        height = control.rectangle.height,
                    },
                    text = '-',
                })
            then
                value = clamp_value(value - increment)
            end

            if ugui.button({
                    uid = spinner_button_2_uid,
                    is_enabled = ugui.internal.is_control_enabled(control) and not (value == control.maximum_value),
                    opacity = control.opacity,
                    rectangle = {
                        x = control.rectangle.width - button_size,
                        y = 0,
                        width = button_size,
                        height = control.rectangle.height,
                    },
                    text = '+',
                })
            then
                value = clamp_value(value + increment)
            end
        else
            if ugui.button({
                    uid = spinner_button_1_uid,
                    is_enabled = ugui.internal.is_control_enabled(control) and not (value == control.maximum_value),
                    opacity = control.opacity,
                    rectangle = {
                        x = control.rectangle.width - button_size * 2,
                        y = 0,
                        width = button_size * 2,
                        height = control.rectangle.height / 2,
                    },
                    text = '+',
                })
            then
                value = clamp_value(value + increment)
            end

            if ugui.button({
                    uid = spinner_button_2_uid,
                    is_enabled = ugui.internal.is_control_enabled(control) and not (value == control.minimum_value),
                    opacity = control.opacity,
                    rectangle = {
                        x = control.rectangle.width - button_size * 2,
                        y = control.rectangle.height / 2,
                        width = button_size * 2,
                        height = control.rectangle.height / 2,
                    },
                    text = '-',
                })
            then
                value = clamp_value(value - increment)
            end
        end

        if fn then
            fn()
        end
    end, initialize_spinner_data)

    value = clamp_value(value)
    data.value = value
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= value)
    result.primary = value
    result.meta.signal_change = data.signal_change

    return result.primary, result.meta
end
