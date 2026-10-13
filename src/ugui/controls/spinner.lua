--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Spinner : UguiControl
---@field public value number The spinner's numerical value.
---@field public increment number? The increment applied when the + or - buttons are clicked (negated when - is clicked). If nil, 1 is assumed.
---@field public minimum_value number? The minimum value.
---@field public maximum_value number? The maximum value.
---@field public is_horizontal boolean? Whether the increment buttons are stacked horizontally.
---@field public spinner_button_size? number The size of the increment buttons.
---@field public spinner_textbox_mixin? table Style mixin for the value textbox.
---@field public spinner_button_mixin? table Style mixin for the increment buttons.
---A spinner, consisting of a textbox and buttons for incrementing or decrementing a number.

ugui.spinner_mixin = {
    spinner_button_size = 15,
    spinner_textbox_mixin = ugui.textbox_mixin,
    spinner_button_mixin = ugui.button_mixin,
}

local function spinner_get_uids()
    local n = 1

    local textbox<const> = n
    n = n + ugui.textbox_uids()

    local button_1<const> = n
    n = n + ugui.button_uids()

    local button_2<const> = n
    n = n + ugui.button_uids()

    return {total = n, textbox = textbox, button_1 = button_1, button_2 = button_2}
end
local spinner_uids<const> = spinner_get_uids()

---Gets the number of UID slots reserved by a Spinner.
---@return integer
ugui.spinner_uids = function()
    return spinner_uids.total
end

local function initialize_spinner_data(control, data)
    data.value = control.value or 0
end

---@param control Spinner
---@param data UguiControlData
---@return ControlReturnValue
local function spinner_get_return_value(control, data)
    data.value = control.value or 0
    return {
        primary = data.value,
        meta = {signal_change = data.signal_change},
    }
end


---Places a Spinner.
---@param control Spinner The control table.
---@param fn fun()? A callback whose placed controls become children of the spinner.
---@return number, Meta # The new value.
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
    control = ugui.internal.deep_merge(ugui.spinner_mixin, control)
    control.get_return_value = control.get_return_value or spinner_get_return_value

    local textbox_uid<const> = control.uid + spinner_uids.textbox
    local button_1_uid<const> = control.uid + spinner_uids.button_1
    local button_2_uid<const> = control.uid + spinner_uids.button_2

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

    local button_size<const> = control.spinner_button_size
    local data
    local value
    local result = ugui.internal.control(control, 'spinner', function()
        data = ugui.internal.control_data[control.uid]
        value = data.value

        local textbox_width = control.w - button_size * 2
        local render_rect = data.render_rect
        local textbox_render_rect = {
            x = render_rect.x,
            y = render_rect.y,
            width = textbox_width,
            height = control.h,
        }

        local new_text = ugui.textbox(ugui.internal.deep_merge(control.spinner_textbox_mixin, {
            uid = textbox_uid,
            w = textbox_width,
            h = control.h,
            is_enabled = control._enabled,
            opacity = control.opacity,
            text = tostring(value),
        }))

        local new_number = tonumber(new_text)
        if new_number then
            value = clamp_value(new_number)
        end

        if control._enabled
            and (ugui.internal.point_in_rect(ugui.internal.environment.mouse_position, textbox_render_rect)
                or ugui.internal.mouse_captured_control == textbox_uid)
        then
            if ugui.internal.environment._scroll_delta.y ~= 0 then
                value = clamp_value(value + increment * ugui.internal.environment._scroll_delta.y)
            end
        end

        if control.is_horizontal then
            if ugui.button(ugui.internal.deep_merge(control.spinner_button_mixin, {
                    uid = button_1_uid,
                    is_enabled = control._enabled and not (value == control.minimum_value),
                    opacity = control.opacity,
                    x = control.w - button_size * 2,
                    w = button_size,
                    h = control.h,
                    text = '-',
                }))
            then
                value = clamp_value(value - increment)
            end

            if ugui.button(ugui.internal.deep_merge(control.spinner_button_mixin, {
                    uid = button_2_uid,
                    is_enabled = control._enabled and not (value == control.maximum_value),
                    opacity = control.opacity,
                    x = control.w - button_size,
                    w = button_size,
                    h = control.h,
                    text = '+',
                }))
            then
                value = clamp_value(value + increment)
            end
        else
            if ugui.button(ugui.internal.deep_merge(control.spinner_button_mixin, {
                    uid = button_1_uid,
                    is_enabled = control._enabled and not (value == control.maximum_value),
                    opacity = control.opacity,
                    x = control.w - button_size * 2,
                    w = button_size * 2,
                    h = control.h / 2,
                    text = '+',
                }))
            then
                value = clamp_value(value + increment)
            end

            if ugui.button(ugui.internal.deep_merge(control.spinner_button_mixin, {
                    uid = button_2_uid,
                    is_enabled = control._enabled and not (value == control.minimum_value),
                    opacity = control.opacity,
                    x = control.w - button_size * 2,
                    y = control.h / 2,
                    w = button_size * 2,
                    h = control.h / 2,
                    text = '-',
                }))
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
