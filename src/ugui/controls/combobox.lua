-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ComboBox : Control
---@field public items RichText[] The items contained in the control.
---@field public selected_index integer? The index of the currently selected item into the items array. If nil, no item is selected.
---@field public editable boolean? Whether the user can type in the combobox to filter the items.
---@field public preview_change boolean? Whether the returned selected index can change while the combobox is open.
---A combobox which allows the user to choose from a list of items.

local function combobox_get_uids()
    local n = 1

    local textbox<const> = n
    n = n + ugui.registry.textbox.uids()

    local button<const> = n
    n = n + ugui.registry.button.uids()

    local listbox<const> = n
    n = n + ugui.registry.listbox.uids()

    local label_1<const> = n
    n = n + ugui.registry.label.uids()

    local label_2<const> = n
    n = n + ugui.registry.label.uids()

    return {total = n, textbox = textbox, button = button, listbox = listbox, label_1 = label_1, label_2 = label_2}
end
local combobox_uids<const> = combobox_get_uids()

---@type ControlRegistryEntry
ugui.registry.combobox = {
    uids = function() return combobox_uids.total end,
    hittestable = nil,
    ---@param control ComboBox
    validate = function(control)
        ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
        ugui.internal.assert(type(control.selected_index) == 'number' or type(control.selected_index) == 'nil',
            'expected selected_index to be number or nil')
    end,
    ---@param control ComboBox
    setup = function(control, data)
        data.open = false
        data.was_open = false
        data.selected_index = control.selected_index
        data.update_filter = false
        data.search_text = nil
    end,
    ---@param control ComboBox
    ---@return ControlReturnValue
    logic = function(control, data)
        if control.is_enabled == false then
            data.open = false
        end

        -- Only toggle on click if NOT editable (editable mode handles this via the button)
        if not control.editable and ugui.internal.clicked_control == control.uid then
            data.open = not data.open
        end

        local selected_index = data.filtered_to_original and data.filtered_to_original[data.selected_index] or data.selected_index

        local signal_change = control.selected_index ~= selected_index
            and (data.open
                and (data.was_open and ugui.signal_change_states.ongoing or ugui.signal_change_states.started)
                or (data.was_open and ugui.signal_change_states.ended or ugui.signal_change_states.none))
            or ugui.signal_change_states.none

        if signal_change == ugui.signal_change_states.ended then
            data.searching = false
            data.search_text = nil
        end
        data.was_open = data.open
        return {
            primary = selected_index,
            meta = {signal_change = signal_change},
        }
    end,
    ---@param control ComboBox
    draw = function(control)
        ugui.standard_styler.draw_combobox(control)
    end,
}


---Places a ComboBox.
---
---When preview_change is set, `meta.signal_change == ugui.signal_change_states.ended` may be used to determine when the combobox was closed to confirm the new selection.
---@param control ComboBox The control table.
---@param fn fun()? The function to immediately invoke upon placing the control. In the function's context, any placed controls will be parented to this control.
---@return integer, Meta # The new selected index.
ugui.combobox = function(control, fn)
    local textbox_uid<const> = control.uid + combobox_uids.textbox
    local button_uid<const> = control.uid + combobox_uids.button
    local listbox_uid<const> = control.uid + combobox_uids.listbox
    local label_1_uid<const> = control.uid + combobox_uids.label_1
    local label_2_uid<const> = control.uid + combobox_uids.label_2
    local highest_owned_uid<const> = combobox_uids.total
    local button_size<const> = 30

    local result = ugui.control(control, 'combobox', function()
        local visual_state = ugui.get_visual_state(control)

        local data = ugui.internal.control_data[control.uid]
        local text = control.selected_index and control.items[control.selected_index] or ''

        ugui.label({
            uid = label_1_uid,
            text = text,
            margin = string.format('%.0fpx 0', ugui.standard_styler.params.textbox.padding.x * 2),
            align = '0 0.5',
            color = ugui.standard_styler.params.button.text[visual_state],
        })

        ugui.label({
            uid = label_2_uid,
            text = data.open and '[icon:arrow_up]' or '[icon:arrow_down]',
            margin = string.format('-%.0fpx 0', ugui.standard_styler.params.textbox.padding.x * 2),
            align = '1 0.5',
            color = ugui.standard_styler.params.button.text[visual_state],
        })
        if fn then
            fn()
        end
    end)
    local data = ugui.internal.control_data[control.uid]


    if control.editable then
        local selected_index = data.filtered_to_original and data.filtered_to_original[data.selected_index] or data.selected_index
        local current_text = (data.search_text or control.items[selected_index]) or ''
        local search_text = ugui.textbox({
            uid = textbox_uid,
            rectangle = {
                x = data.render_rect.x,
                y = data.render_rect.y,
                width = data.render_rect.width - button_size,
                height = data.render_rect.height,
            },
            is_enabled = control.is_enabled,
            text = current_text,
        })

        if ugui.button({
                uid = button_uid,
                rectangle = {
                    x = data.render_rect.x + data.render_rect.width - button_size,
                    y = data.render_rect.y,
                    width = button_size,
                    height = data.render_rect.height,
                },
                is_enabled = control.is_enabled,
                text = data.open and '[icon:arrow_up]' or '[icon:arrow_down]',
            }) then
            data.open = not data.open
            data.update_filter = data.open
            data.search_text = current_text
        end

        if search_text ~= current_text then
            data.update_filter = true
            data.open = true
            data.search_text = search_text
        end
    end

    if data.open then
        local items_to_show = control.items

        if control.editable then
            if data.update_filter then
                data.update_filter = false
                ---@type RichText[]
                data.filtered_items = {}

                ---@type integer[]
                data.filtered_to_original = {}

                for i, item in ipairs(control.items) do
                    if item:lower():find(data.search_text:lower(), 1, true) then
                        table.insert(data.filtered_items, item)
                        local filtered_index = #data.filtered_items
                        data.filtered_to_original[filtered_index] = i
                        if control.selected_index == i then
                            data.selected_index = filtered_index
                        end
                    end
                end
            end

            items_to_show = data.filtered_items
        else
            data.filtered_to_original = nil
        end

        local restore = ugui.internal.keyboard_captured_control
        ugui.internal.keyboard_captured_control = listbox_uid
        local listbox = {
            uid = listbox_uid,
            margin = string.format('%.0fpx %.0fpx', data.render_rect.x, data.render_rect.y + data.render_rect.height),
            size = string.format('%.0fpx auto', data.render_rect.width), -- FIXME: This needs overflow prevention
            items = items_to_show,
            selected_index = data.selected_index,
            plaintext = control.plaintext,
            z_index = math.maxinteger,
        }
        data.selected_index = ugui.listbox(listbox)
        result.primary = data.filtered_to_original and data.filtered_to_original[data.selected_index] or data.selected_index
        ugui.internal.keyboard_captured_control = restore

        local enter_pressed = false
        -- allow confirming the selection with return when any of the owned controls captures keyboard input
        if ugui.internal.keyboard_captured_control ~= nil
            and ugui.internal.keyboard_captured_control >= control.uid
            and ugui.internal.keyboard_captured_control <= highest_owned_uid
        then
            for _, e in ipairs(ugui.internal.environment.key_events) do
                if e.keycode == Mupen.VKeycodes.VK_RETURN and e.pressed then
                    enter_pressed = true
                    break
                end
            end
        end

        local in_listbox = ugui.internal.is_point_inside_control(ugui.internal.environment.mouse_position, listbox)
        local released_inside = ugui.internal.is_mouse_just_up() and in_listbox
        local clicked_outside =
            ugui.internal.is_mouse_just_down()
            and ugui.internal.hovered_control ~= nil
            and (ugui.internal.hovered_control < control.uid or ugui.internal.hovered_control > highest_owned_uid)

        if enter_pressed or released_inside or clicked_outside then
            data.open = false
            data.search_text = nil
            data.filtered_to_original = nil
            result.meta.signal_change = ugui.signal_change_states.ended

            -- discard the intermediate result when the user did not confirm it
            if clicked_outside or (data.filtered_items and next(data.filtered_items) == nil) then
                data.selected_index = control.selected_index
                result.primary = control.selected_index
            else
                data.selected_index = result.primary
            end
        end
    else
        data.selected_index = control.selected_index
    end

    local yield_primary = (control.preview_change or result.meta.signal_change == ugui.signal_change_states.ended)
    return yield_primary and result.primary or control.selected_index, result.meta
end
