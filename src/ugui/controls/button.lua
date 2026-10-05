--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Button : Control
---@field public text RichText The text displayed on the button.
---A button which can be clicked.

---@type ControlRegistryEntry
ugui.registry.button = {
    uids = function() return 1 end,
    ---@param control Button
    validate = function(control)
        ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    end,
    ---@param control Button
    ---@return ControlReturnValue
    logic = function(control, data)
        local pressed = ugui.internal.clicked_control == control.uid

        data.signal_change = ugui.internal.process_signal_changes(data.signal_change, pressed)

        return {
            primary = pressed,
            meta = {
                signal_change = data.signal_change,
            },
        }
    end,
    ---@param control Button
    draw = function(control)
        ugui.standard_styler.draw_button(control)
    end,
}

---Places a Button.
---@param control Button The control table.
---@param fn fun()? A callback whose placed controls become children of the button.
---@return boolean, Meta # Whether the button has been pressed.
ugui.button = function(control, fn)
    local result = ugui.internal.control(control, 'button', fn)
    return result.primary, result.meta
end
