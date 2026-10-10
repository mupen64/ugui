--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Button : UguiControl
---@field public text RichText The text displayed on the button.
---A button which can be clicked.

local function button_get_uids()
    local n = 1

    local label<const> = n
    n = n + ugui.label_uids()


    return {total = n, label = label}
end
local button_uids<const> = button_get_uids()

---Gets the number of UID slots reserved by a Button.
---@return integer
ugui.button_uids = function()
    return button_uids.total
end

---@param control Button
---@param data any
---@return ControlReturnValue
local function button_get_return_value(control, data)
    local pressed = ugui.internal.clicked_control == control.uid

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, pressed)

    return {
        primary = pressed,
        meta = {
            signal_change = data.signal_change,
        },
    }
end


---Provides custom drawing for Button.
---@param control Button
ugui.button_draw = function(control)
    local visual_state = ugui.get_visual_state(control)
    ugui.standard_styler.draw_raised_frame(control, visual_state)
end

---Places a Button.
---@param control Button The control table.
---@param fn fun()? A callback whose placed controls become children of the button.
---@return boolean, Meta # Whether the button has been pressed.
ugui.button = function(control, fn)
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    control.draw = control.draw or ugui.button_draw
    control.get_return_value = control.get_return_value or button_get_return_value
    local result = ugui.internal.control(control, 'button', function()
        local visual_state = ugui.get_visual_state(control)
        ugui.label({
            uid = control.uid + button_uids.label,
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

    return result.primary, result.meta
end
