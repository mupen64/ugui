--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class CarrouselButton : Control
---@field public items string[] The items contained in the carrousel button.
---@field public selected_index integer The index of the currently selected item into the items array.
---A button which can be toggled on and off.
---TODO: Make wraparound optional

local function carrousel_button_get_uids()
    local n = 1

    local left_arrow<const> = n
    n = n + ugui.registry.label.uids()

    local right_arrow<const> = n
    n = n + ugui.registry.label.uids()

    local label<const> = n
    n = n + ugui.registry.label.uids()

    return {total = n, left_arrow = left_arrow, right_arrow = right_arrow, label = label}
end
local carrousel_button_uids<const> = carrousel_button_get_uids()

---@type ControlRegistryEntry
ugui.registry.carrousel_button = {
    uids = function() return carrousel_button_uids.total end,
    ---@param control CarrouselButton
    validate = function(control)
        ugui.internal.assert(type(control.items) == 'table', 'expected items to be string[]')
        ugui.internal.assert(type(control.selected_index) == 'number', 'expected selected_index to be number')
    end,
    ---@param control CarrouselButton
    ---@return ControlReturnValue
    logic = function(control, data)
        data.selected_index = control.selected_index

        if ugui.internal.clicked_control == control.uid then
            local relative_x = ugui.internal.environment.mouse_position.x - control.rectangle.x
            if relative_x > control.rectangle.width / 2 then
                data.selected_index = data.selected_index + 1
                if data.selected_index > #control.items then
                    data.selected_index = 1
                end
            else
                data.selected_index = data.selected_index - 1
                if data.selected_index < 1 then
                    data.selected_index = #control.items
                end
            end
        end

        local selected_index = (control.items and ugui.internal.clamp(data.selected_index, 1, #control.items) or nil)

        data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
            selected_index ~= control.selected_index)

        return {
            primary = selected_index,
            meta = {
                signal_change = data.signal_change,
            },
        }
    end,
    ---@param control CarrouselButton
    draw = function(control)
        local visual_state = ugui.get_visual_state(control)
        ugui.standard_styler.draw_raised_frame(control, visual_state)
    end,
}

---Places a CarrouselButton.
---@param control CarrouselButton The control table.
---@return integer, Meta # The new selected index.
ugui.carrousel_button = function(control)
    local result = ugui.control(control, 'carrousel_button')

    local visual_state = ugui.get_visual_state(control)
    local text_color = ugui.color_source_to_rgba8(ugui.standard_styler.params.button.text[visual_state])
    local text = control.items and control.items[control.selected_index] or ''

    ugui.label({
        uid = control.uid + carrousel_button_uids.left_arrow,
        rectangle = control.rectangle,
        align_x = ugui.alignment.start,
        color = text_color,
        text = '[icon:arrow_left]',
    })
    ugui.label({
        uid = control.uid + carrousel_button_uids.right_arrow,
        rectangle = control.rectangle,
        align_x = ugui.alignment['end'],
        color = text_color,
        text = '[icon:arrow_right]',
    })
    ugui.label({
        uid = control.uid + carrousel_button_uids.label,
        rectangle = control.rectangle,
        color = text_color,
        text = text,
    })

    return result.primary, result.meta
end
