--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ToggleButton : Button
---@field public is_checked boolean? Whether the button is checked. If nil, the ToggleButton is considered unchecked.
---A button which can be toggled on and off.

local function toggle_button_get_uids()
    local n = 1

    local label<const> = n
    n = n + ugui.label_uids()

    return {total = n, label = label}
end
local toggle_button_uids<const> = toggle_button_get_uids()

---Gets the number of UID slots reserved by a ToggleButton.
---@return integer
ugui.toggle_button_uids = function()
    return toggle_button_uids.total
end

---@param control ToggleButton
---@param data any
---@return ControlReturnValue
local function toggle_button_get_return_value(control, data)
    data.is_checked = control.is_checked

    local pressed = ugui.internal.clicked_control == control.uid

    if pressed then
        data.is_checked = not data.is_checked
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, pressed)

    return {
        primary = data.is_checked,
        meta = {
            signal_change = data.signal_change,
        },
    }
end


---Provides custom drawing for ToggleButton.
---@param control ToggleButton
ugui.toggle_button_draw = function(control)
    local visual_state = ugui.get_visual_state(control)
    if visual_state ~= ugui.visual_states.disabled and control.is_checked then
        visual_state = ugui.visual_states.active
    end
    ugui.standard_styler.draw_raised_frame(control, visual_state)
end

---Places a ToggleButton.
---@param control ToggleButton The control table.
---@param fn fun()? A callback whose placed controls become children of the toggle button.
---@return boolean, Meta # The new check state.
ugui.toggle_button = function(control, fn)
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    ugui.internal.assert(type(control.is_checked) == 'boolean', 'expected is_checked to be boolean')
    control.draw = control.draw or ugui.toggle_button_draw
    control.get_return_value = control.get_return_value or toggle_button_get_return_value
    local result = ugui.internal.control(control, 'toggle_button', function()
        local visual_state = ugui.get_visual_state(control)
        if control.is_checked and control.is_enabled ~= false then -- FIXME: Buggy implementation!
            visual_state = ugui.visual_states.active
        end

        ugui.label({
            uid = control.uid + toggle_button_uids.label,
            text = control.text,
            text_color = control.text_color or ugui.standard_styler.params.button.text[visual_state],
            w = control.w,
            h = control.h,
            wrap = false,
            clip = true,
        })
        if fn then
            fn()
        end
    end)
    ---@cast result ControlReturnValue

    return result.primary, result.meta
end
