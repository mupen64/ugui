--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Button : Control
---@field public text RichText The text displayed on the button.
---A button which can be clicked.

local function button_get_uids()
    local n = 1

    local label<const> = n
    n = n + ugui.registry.label.uids()

    return {total = n, label = label}
end
local button_uids<const> = button_get_uids()

---@type ControlRegistryEntry
ugui.registry.button = {
    uids = function() return button_uids.total end,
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
        local visual_state = ugui.get_visual_state(control)
        ugui.standard_styler.draw_raised_frame(control, visual_state)
    end,
}

---Places a Button.
---@param control Button The control table.
---@return boolean, Meta # Whether the button has been pressed.
ugui.button = function(control)
    local result = ugui.control(control, 'button')

    local visual_state = ugui.get_visual_state(control)
    local text_color = ugui.color_source_to_rgba8(ugui.standard_styler.params.button.text[visual_state])
    ugui.label({
        uid = control.uid + button_uids.label,
        rectangle = control.rectangle,
        color = text_color,
        text = control.text,
    })

    return result.primary, result.meta
end
