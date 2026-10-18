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
---@field public spinner_button_size number? The size of the increment buttons.
---@field public spinner_textbox_base UguiControlProps? Base properties for the value textbox.
---@field public spinner_button_base UguiControlProps? Base properties for the increment buttons.
---A spinner, consisting of a textbox and buttons for incrementing or decrementing a number.

ugui.internal.register_validator('Spinner', function(control)
    ugui.internal.validate_many({
        {'number?', control.value},
        {'number?', control.increment},
        {'number?', control.minimum_value},
        {'number?', control.maximum_value},
        {'boolean?', control.is_horizontal},
        {'number', control.spinner_button_size},
        {'UguiControlProps', control.spinner_textbox_base},
        {'UguiControlProps', control.spinner_button_base},
    })
end)

local function spinner_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local textbox<const> = n
    n = n + ugui.textbox_uids()

    local button_1<const> = n
    n = n + ugui.button_uids()

    local button_2<const> = n
    n = n + ugui.button_uids()

    return {total = n, textbox = textbox, button_1 = button_1, button_2 = button_2}
end
local spinner_uids<const> = spinner_get_uids()

local function spinner_initialize_data(control, data)
    data.value = control.value or 0
end

---Gets the number of UID slots reserved by a Spinner.
---@return integer
function ugui.spinner_uids()
    return spinner_uids.total
end

local function spinner_clamp_value(control, candidate)
    if control.minimum_value then
        candidate = math.max(candidate, control.minimum_value)
    end
    if control.maximum_value then
        candidate = math.min(candidate, control.maximum_value)
    end
    return candidate
end

---@param control Spinner
---@param data UguiControlData
function ugui.spinner_logic(control, data)
    if data.event_value_pending then
        data.event_value_pending = nil
    else
        data.value = control.value or 0
    end
    data.value = spinner_clamp_value(control, data.value)
    data.primary = data.value
end

local function spinner_step(control, data, delta)
    if not data.ugui_enabled then
        return false
    end

    local textbox_data = ugui.internal.control_data[control.uid + spinner_uids.textbox]
    local text = textbox_data and textbox_data.primary
    local value = data.value
    if text ~= data.event_text then
        value = tonumber(text) or value
    end
    data.event_text = text
    local candidate = spinner_clamp_value(control, value + (control.increment or 1) * delta)
    local changed = candidate ~= data.value
    data.value = candidate
    data.primary = candidate
    data.event_value_pending = true
    return changed
end

local function spinner_keydown(control, e)
    local delta
    if e.keycode == Mupen.keycode.SDLK_UP then
        delta = 1
    elseif e.keycode == Mupen.keycode.SDLK_DOWN then
        delta = -1
    else
        return
    end

    spinner_step(control, ugui.internal.control_data[control.uid], delta)
    e.handled = true
end

---@param e UguiWheelEvent
function ugui.spinner_wheel(e)
    local control = e.current
    if e.target.uid ~= control.uid + spinner_uids.textbox or e.delta.y == 0 or e.cancelled then
        return
    end
    if spinner_step(control, e.current_data, e.delta.y) then
        e.handled = true
    end
end

ugui.spinner_base = {
    spinner_button_size = 15,
    spinner_textbox_base = ugui.textbox_base,
    spinner_button_base = ugui.button_base,
    logic = ugui.spinner_logic,
    onwheel = ugui.spinner_wheel,
}

---Places a Spinner.
---@param control Spinner The control table.
---@param fn fun()? A callback whose placed controls become children of the spinner.
---@return number, Meta # The new value.
function ugui.spinner(control, fn)
    control = ugui.internal.deep_merge(ugui.spinner_base, control)
    ugui.internal.validate('Spinner', control)

    local textbox_uid<const> = control.uid + spinner_uids.textbox
    local button_1_uid<const> = control.uid + spinner_uids.button_1
    local button_2_uid<const> = control.uid + spinner_uids.button_2

    local function clamp_value(candidate)
        return spinner_clamp_value(control, candidate)
    end

    local function button_click(delta)
        local base = control.spinner_button_base
        ---@cast base UguiControl
        local default_base = ugui.button_base
        ---@cast default_base UguiControl
        local handler = base.onclick or default_base.onclick
        return function(e)
            if not e.current_data.ugui_enabled then
                return
            end
            if handler then
                handler(e)
            end
            if not e.cancelled and e.current_data.primary then
                spinner_step(control, ugui.internal.control_data[control.uid], delta)
            end
        end
    end

    local button_size<const> = control.spinner_button_size
    local data
    local value
    local result = ugui.internal.control(control, 'spinner', function()
        data = ugui.internal.control_data[control.uid]
        value = data.value

        local new_text = ugui.textbox(ugui.internal.deep_merge(control.spinner_textbox_base, {
            uid = textbox_uid,
            w = ugui.pct(1),
            h = ugui.pct(1),
            is_enabled = data.ugui_enabled,
            opacity = control.opacity,
            text = tostring(value),
            onkeydown = function(e)
                local handler = control.spinner_textbox_base.onkeydown or ugui.textbox_base.onkeydown
                if handler then handler(e) end
                if not e.handled then spinner_keydown(control, e) end
            end,
        }))

        local new_number = tonumber(new_text)
        if new_number and new_text ~= data.event_text and data.ugui_enabled then
            value = clamp_value(new_number)
        end
        data.event_text = nil

        if control.is_horizontal then
            ugui.button(ugui.internal.deep_merge(control.spinner_button_base, {
                uid = button_1_uid,
                is_enabled = data.ugui_enabled and value ~= control.minimum_value,
                x = ugui.pct(1),
                w = button_size,
                h = control.h,
                text = '-',
                onclick = button_click(-1),
            }))

            ugui.button(ugui.internal.deep_merge(control.spinner_button_base, {
                uid = button_2_uid,
                is_enabled = data.ugui_enabled and value ~= control.maximum_value,
                x = ugui.pct(1) + ugui.px(button_size),
                w = ugui.px(button_size),
                h = ugui.pct(1),
                text = '+',
                onclick = button_click(1),
            }))
        else
            ugui.button(ugui.internal.deep_merge(control.spinner_button_base, {
                uid = button_1_uid,
                is_enabled = data.ugui_enabled and value ~= control.maximum_value,
                x = ugui.pct(1),
                w = ugui.px(button_size),
                h = ugui.pct(0.5),
                text = '+',
                onclick = button_click(1),
            }))

            ugui.button(ugui.internal.deep_merge(control.spinner_button_base, {
                uid = button_2_uid,
                is_enabled = data.ugui_enabled and value ~= control.minimum_value,
                x = ugui.pct(1),
                y = ugui.pct(0.5),
                w = ugui.px(button_size),
                h = ugui.pct(0.5),
                text = '-',
                onclick = button_click(-1),
            }))
        end

        if fn then
            fn()
        end
    end, spinner_initialize_data)

    value = clamp_value(value)
    data.value = value
    data.primary = value
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= value)
    result.primary = data.primary
    result.meta.signal_change = data.signal_change

    return data.primary, result.meta
end
