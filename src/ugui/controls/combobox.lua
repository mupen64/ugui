-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ComboBox : UguiControl
---@field public items RichText[] The items contained in the control.
---@field public selected_index integer? The index of the currently selected item into the items array. If nil, no item is selected.
---@field public editable boolean? Whether the user can type in the combobox to filter the items.
---@field public preview_change boolean? Whether the returned selected index can change while the combobox is open.
---@field public combobox_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public combobox_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public combobox_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---@field public combobox_padding? UguiVector2 The horizontal padding.
---@field public combobox_button_mixin? table Style mixin for the drop-down button.
---@field public combobox_textbox_mixin? table Style mixin for the editable textbox.
---@field public combobox_listbox_mixin? table Style mixin for the item list.
---A combobox which allows the user to choose from a list of items.

ugui.combobox_mixin = {
    combobox_back_colors = ugui.button_mixin.button_back_colors,
    combobox_border_colors = ugui.button_mixin.button_border_colors,
    combobox_text_colors = ugui.button_mixin.button_text_colors,
    combobox_padding = {x = 2, y = 0},
    combobox_button_mixin = ugui.button_mixin,
    combobox_textbox_mixin = ugui.textbox_mixin,
    combobox_listbox_mixin = ugui.listbox_mixin,
}

local function combobox_get_uids()
    local n = 1

    local textbox<const> = n
    n = n + ugui.textbox_uids()

    local button<const> = n
    n = n + ugui.button_uids()

    local listbox<const> = n
    n = n + ugui.listbox_uids()

    local label_text<const> = n
    n = n + ugui.label_uids()

    local label_icon<const> = n
    n = n + ugui.label_uids()

    return {
        total = n,
        textbox = textbox,
        button = button,
        listbox = listbox,
        label_text = label_text,
        label_icon = label_icon,
    }
end
local combobox_uids<const> = combobox_get_uids()

---Gets the number of UID slots reserved by a ComboBox.
---@return integer
ugui.combobox_uids = function()
    return combobox_uids.total
end

local function initialize_combobox_data(control, data)
    data.open = false
    data.was_open = false
    data.selected_index = control.selected_index
    data.update_filter = false
    data.search_text = nil
end

---@param control ComboBox
---@param data any
---@return ControlReturnValue
local function combobox_get_return_value(control, data)
    if not control._enabled then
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
end


---Provides custom drawing for ComboBox.
---@param control ComboBox
ugui.combobox_draw = function(control)
end


---Places a ComboBox.
---
---When preview_change is set, `meta.signal_change == ugui.signal_change_states.ended` may be used to determine when the combobox was closed to confirm the new selection.
---@param control ComboBox The control table.
---@param fn fun()? A callback whose placed controls become children of the combobox.
---@return integer selected_index, Meta meta The new selected index and metadata.
ugui.combobox = function(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    ugui.internal.assert(type(control.selected_index) == 'number' or type(control.selected_index) == 'nil',
        'expected selected_index to be number or nil')
    control = ugui.internal.deep_merge(ugui.combobox_mixin, control)
    control.draw = control.draw or ugui.combobox_draw

    local textbox_uid<const> = control.uid + combobox_uids.textbox
    local button_uid<const> = control.uid + combobox_uids.button
    local listbox_uid<const> = control.uid + combobox_uids.listbox
    local label_text_uid<const> = control.uid + combobox_uids.label_text
    local label_icon_uid<const> = control.uid + combobox_uids.label_icon

    local highest_owned_uid<const> = control.uid + combobox_uids.total - 1

    local button_size<const> = 30
    control.get_return_value = control.get_return_value or combobox_get_return_value
    local result = ugui.internal.control(control, 'combobox', function()
        local visual_state = ugui.get_visual_state(control)
        local data = ugui.internal.control_data[control.uid]
        if visual_state ~= ugui.visual_states.disabled and data.open then
            visual_state = ugui.visual_states.active
        end
        control.fill = control.fill or control.combobox_back_colors[visual_state]
        control.stroke = control.stroke or control.combobox_border_colors[visual_state]
        local text_color = control.combobox_text_colors[visual_state]
        local selected_index = data.selected_index
        if selected_index ~= nil and data.filtered_to_original then
            selected_index = data.filtered_to_original[selected_index] or selected_index
        end
        local selected_text = selected_index == nil and '' or control.items[selected_index] or ''
        local padding = control.combobox_padding.x
        local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
        local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
        local text_align_x = ugui.internal.get_inherited_prop_value(control, 'text_align_x')

        ugui.label({
            uid = label_text_uid,
            x = padding * 2,
            w = math.max(0, control.w - icon_size - padding * 4),
            h = control.h,
            text = selected_text,
            text_color = text_color,
            plaintext = plaintext,
            text_align_x = text_align_x or ugui.alignment.start,
        })
        ugui.label({
            uid = label_icon_uid,
            x = control.w - icon_size - padding * 2,
            w = icon_size,
            h = control.h,
            text = data.open and '[icon:arrow_up]' or '[icon:arrow_down]',
            text_color = text_color,
            text_align_x = ugui.alignment.center,
        })
        if fn then
            fn()
        end
    end, initialize_combobox_data)
    local data = ugui.internal.control_data[control.uid]
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')

    -- TODO: Move the editable textbox/button mode controls to be a child of combobox
    if control.editable then
        local selected_index = data.filtered_to_original and data.filtered_to_original[data.selected_index] or data.selected_index
        local current_text = (data.search_text or control.items[selected_index]) or ''
        local search_text = ugui.textbox(ugui.internal.deep_merge(control.combobox_textbox_mixin, {
            uid = textbox_uid,
            x = control.x,
            y = control.y,
            w = control.w - button_size,
            h = control.h,
            is_enabled = control._enabled,
            opacity = control.opacity,
            text = current_text,
        }))

        if ugui.button(ugui.internal.deep_merge(control.combobox_button_mixin, {
                uid = button_uid,
                x = control.x + control.w - button_size,
                y = control.y,
                w = button_size,
                h = control.h,
                is_enabled = control._enabled,
                opacity = control.opacity,
                text = data.open and '[icon:arrow_up]' or '[icon:arrow_down]',
            })) then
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

                for i = 1, #control.items do
                    local item = control.items[i]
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

        local listbox_measure_control = ugui.internal.deep_merge(control.combobox_listbox_mixin, {
            items = items_to_show,
        })
        local content_bounds = ugui.standard_styler.get_desired_listbox_content_bounds(listbox_measure_control)

        local data = ugui.internal.control_data[control.uid]
        local render_rect = data.render_rect
        local width = control.w
        if render_rect.x + width > ugui.internal.environment.window_size.x then
            width = ugui.internal.environment.window_size.x - render_rect.x
        end

        local height = content_bounds.height
        if render_rect.y + height > ugui.internal.environment.window_size.y then
            height = ugui.internal.environment.window_size.y - render_rect.y -
                listbox_measure_control.listbox_item_height * 2
        end

        local list_rect = {
            x = render_rect.x,
            y = render_rect.y + control.h,
            width = width,
            height = height,
        }

        -- HACK: Parent the listbox to the scene root to avoid drawing priority issues
        local listbox = ugui.internal.deep_merge(control.combobox_listbox_mixin, {
            uid = listbox_uid,
            x = list_rect.x,
            y = list_rect.y,
            w = list_rect.width,
            h = list_rect.height,
            items = items_to_show,
            selected_index = data.selected_index,
            plaintext = plaintext,
            opacity = control.opacity,
            z_index = math.maxinteger,
        })
        local restore_keyboard_capture = ugui.internal.keyboard_captured_control
        ugui.internal.keyboard_captured_control = listbox_uid
        local selected_index = ugui.internal.with_parent(ugui.internal.scene_root, function()
            return ugui.listbox(listbox)
        end)
        ugui.internal.keyboard_captured_control = restore_keyboard_capture
        data.selected_index = selected_index
        result.primary = data.filtered_to_original and data.filtered_to_original[data.selected_index] or data.selected_index

        local enter_pressed = false
        -- allow confirming the selection with return when any of the owned controls captures keyboard input
        if ugui.internal.keyboard_captured_control ~= nil
            and ugui.internal.keyboard_captured_control >= control.uid
            and ugui.internal.keyboard_captured_control <= highest_owned_uid
        then
            for i = 1, #ugui.internal.environment.key_events do
                local e = ugui.internal.environment.key_events[i]
                if e.keycode2 == Mupen.keycode.SDLK_RETURN and e.pressed then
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
