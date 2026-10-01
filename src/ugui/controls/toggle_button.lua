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
    n = n + ugui.registry.label.uids()

    return {total = n, label = label}
end
local toggle_button_uids<const> = toggle_button_get_uids()

---@type ControlRegistryEntry
ugui.registry.toggle_button = {
    uids = function() return toggle_button_uids.total end,
    ---@param control ToggleButton
    validate = function(control)
        ugui.registry.button.validate(control)
        ugui.internal.assert(type(control.is_checked) == 'boolean', 'expected is_checked to be boolean')
    end,
    ---@param control ToggleButton
    ---@return ControlReturnValue
    logic = function(control, data)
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
    end,
    ---@param control ToggleButton
    draw = function(control)
        local visual_state = ugui.get_visual_state(control)
        if control.is_checked and control.is_enabled ~= false then
            visual_state = ugui.visual_states.active
        end
        ugui.standard_styler.draw_raised_frame(control, visual_state)
    end,
}

---Places a ToggleButton.
---@param control ToggleButton The control table.
---@return boolean, Meta # The new check state.
ugui.toggle_button = function(control)
    local result = ugui.control(control, 'toggle_button')

    local visual_state = ugui.get_visual_state(control)
    if control.is_checked and control.is_enabled ~= false then
        visual_state = ugui.visual_states.active
    end
    local text_color = ugui.color_source_to_rgba8(ugui.standard_styler.params.button.text[visual_state])
    ugui.label({
        uid = control.uid + toggle_button_uids.label,
        rectangle = control.rectangle,
        color = text_color,
        text = control.text,
    })

    return result.primary, result.meta
end
