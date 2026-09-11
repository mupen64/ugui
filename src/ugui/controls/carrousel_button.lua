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

    local label_1<const> = n
    n = n + ugui.registry.label.uids()

    local label_2<const> = n
    n = n + ugui.registry.label.uids()

    local label_3<const> = n
    n = n + ugui.registry.label.uids()

    return {total = n, label_1 = label_1, label_2 = label_2, label_3 = label_3}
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
            local relative_x = ugui.internal.environment.mouse_position.x - data.render_rect.x
            if relative_x > data.render_rect.width / 2 then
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
        ugui.standard_styler.draw_carrousel_button(control)
    end,
}

---Places a CarrouselButton.
---@param control CarrouselButton The control table.
---@param fn fun()? The function to immediately invoke upon placing the control. In the function's context, any placed controls will be parented to this control.
---@return integer, Meta # The new selected index.
ugui.carrousel_button = function(control, fn)
    local label_1_uid<const> = control.uid + carrousel_button_uids.label_1
    local label_2_uid<const> = control.uid + carrousel_button_uids.label_2
    local label_3_uid<const> = control.uid + carrousel_button_uids.label_3

    local result = ugui.control(control, 'carrousel_button', function()
        local visual_state = ugui.get_visual_state(control)
        local text = control.selected_index and control.items[control.selected_index] or ''

        ugui.label({
            uid = label_1_uid,
            text = '[icon:arrow_left]',
            margin = string.format('%dpx 0', ugui.standard_styler.params.textbox.padding.x * 2),
            align = '0 0.5',
            color = ugui.standard_styler.params.button.text[visual_state],
        })

        ugui.label({
            uid = label_2_uid,
            text = text,
            align = '0.5',
            color = ugui.standard_styler.params.button.text[visual_state],
        })

        ugui.label({
            uid = label_3_uid,
            text = '[icon:arrow_right]',
            margin = string.format('-%dpx 0', ugui.standard_styler.params.textbox.padding.x * 2),
            align = '1 0.5',
            color = ugui.standard_styler.params.button.text[visual_state],
        })
        if fn then
            fn()
        end
    end)
    return result.primary, result.meta
end
