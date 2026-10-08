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

    local label_left<const> = n
    n = n + ugui.label_uids()

    local label_text<const> = n
    n = n + ugui.label_uids()

    local label_right<const> = n
    n = n + ugui.label_uids()

    return {total = n, label_left = label_left, label_text = label_text, label_right = label_right}
end
local carrousel_button_uids<const> = carrousel_button_get_uids()

---Gets the number of UID slots reserved by a CarrouselButton.
---@return integer
ugui.carrousel_button_uids = function()
    return carrousel_button_uids.total
end

---@type ControlRegistryEntry
ugui.registry.carrousel_button = {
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
        data.selected_index = selected_index

        data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
            selected_index ~= control.selected_index)

        return {
            primary = selected_index,
            meta = {
                signal_change = data.signal_change,
            },
        }
    end,
}

local carrousel_button_draw = function(control)
    local visual_state = ugui.get_visual_state(control)
    ugui.standard_styler.draw_raised_frame(control, visual_state)
end

---Places a CarrouselButton.
---@param control CarrouselButton The control table.
---@param fn fun()? A callback whose placed controls become children of the control.
---@return integer, Meta # The new selected index.
ugui.carrousel_button = function(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be string[]')
    ugui.internal.assert(type(control.selected_index) == 'number', 'expected selected_index to be number')
    control.draw = control.draw or carrousel_button_draw

    local label_left_uid<const> = control.uid + carrousel_button_uids.label_left
    local label_text_uid<const> = control.uid + carrousel_button_uids.label_text
    local label_right_uid<const> = control.uid + carrousel_button_uids.label_right

    local result = ugui.internal.control(control, 'carrousel_button', function()
        local visual_state = ugui.get_visual_state(control)
        local color = ugui.standard_styler.params.button.text[visual_state]
        local icon_size = ugui.standard_styler.params.icon_size
        local padding = ugui.standard_styler.params.textbox.padding.x
        local height = control.rectangle.height
        local data = ugui.internal.control_data[control.uid]

        ugui.label({
            uid = label_left_uid,
            rectangle = {x = padding, y = 0, width = icon_size, height = height},
            text = '[icon:arrow_left]',
            color = color,
            wrap = false,
            clip = true,
        })

        ugui.label({
            uid = label_text_uid,
            rectangle = {
                x = padding + icon_size,
                y = 0,
                width = math.max(0, control.rectangle.width - (padding + icon_size) * 2),
                height = height,
            },
            text = data.selected_index and control.items[data.selected_index] or '',
            color = color,
            plaintext = control.plaintext,
            wrap = false,
            clip = true,
        })

        ugui.label({
            uid = label_right_uid,
            rectangle = {
                x = control.rectangle.width - padding - icon_size,
                y = 0,
                width = icon_size,
                height = height,
            },
            text = '[icon:arrow_right]',
            color = color,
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
