--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiCarrouselButton : UguiControl
---@field public items string[] The items contained in the carrousel button.
---@field public selected_index integer The index of the currently selected item into the items array.
---A button which can be toggled on and off.
---TODO: Make wraparound optional

local carrousel_button_label_left_uid<const> = -3
local carrousel_button_label_text_uid<const> = -4
local carrousel_button_label_right_uid<const> = -5

---@param control UguiCarrouselButton
---@param data any
---@return UguiControlReturnValue
local function carrousel_button_get_return_value(control, data)
    data.selected_index = control.selected_index
    local rectangle = control._render_rect

    if ugui.internal.clicked_control == control._uid then
        local mouse_position = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
            or ugui.internal.environment.mouse_position
        local relative_x = mouse_position.x - rectangle.x
        if relative_x > rectangle.width / 2 then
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
end


local carrousel_button_draw = function(control)
    local visual_state = ugui.get_visual_state(control)
    ugui.standard_styler.draw_raised_frame(control, visual_state)
end

---Places a UguiCarrouselButton.
---@param control UguiCarrouselButton The control table.
---@param fn fun()? A callback whose placed controls become children of the control.
---@return integer, UguiMeta # The new selected index.
ugui.carrousel_button = function(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be string[]')
    ugui.internal.assert(type(control.selected_index) == 'number', 'expected selected_index to be number')
    control.draw = control.draw or carrousel_button_draw
    control.get_return_value = control.get_return_value or carrousel_button_get_return_value
    local result = ugui.internal.control(control, 'carrousel_button', function()
        local visual_state = ugui.get_visual_state(control)
        local color = ugui.standard_styler.params.button.text[visual_state]
        local icon_size = ugui.standard_styler.params.icon_size
        local padding = ugui.standard_styler.params.textbox.padding.x
        local height = control.rectangle.height
        local data = ugui.internal.control_data[control._uid]

        ugui.label({
            uid = carrousel_button_label_left_uid,
            rectangle = {x = padding, y = 0, width = icon_size, height = height},
            text = '[icon:arrow_left]',
            color = color,
            wrap = false,
            clip = true,
        })

        ugui.label({
            uid = carrousel_button_label_text_uid,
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
            uid = carrousel_button_label_right_uid,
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
    ---@cast result UguiControlReturnValue

    return result.primary, result.meta
end
