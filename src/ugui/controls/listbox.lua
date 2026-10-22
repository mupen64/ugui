--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiListBox : UguiControl
---@field public items UguiRichText[] The items contained in the control.
---@field public selected_index integer? The index of the currently selected item into the items array. If `nil`, no item is selected.
---@field public horizontal_scroll boolean? Whether horizontal scrolling will be enabled when items go beyond the width of the control. Will impact performance greatly, use with care.
---A listbox which allows the user to choose from a list of items.

local function initialize_listbox_data(control, data)
    data.ugui_scroll_x = data.ugui_scroll_x or 0
    data.ugui_scroll_y = data.ugui_scroll_y or 0
end

---@param control UguiListBox
---@param data any
---@return UguiControlReturnValue
local function listbox_get_return_value(control, data)
    data.selected_index = control.selected_index

    local rectangle = ugui.internal.get_listbox_viewport(control)
    local y_overflow = data.ugui_overflow_layout.show_y

    local one_item_scroll_y<const> = 1 / math.max(1, #control.items)
    local items_per_page<const> = math.floor(rectangle.height / ugui.standard_styler.params.listbox_item.height)


    local function index_from_y(y)
        return math.ceil((y + (data.ugui_scroll_y *
                ((ugui.standard_styler.params.listbox_item.height * #control.items) - rectangle.height))) /
            ugui.standard_styler.params.listbox_item.height)
    end

    local function scroll_selected_index_into_view()
        if data.selected_index == nil then
            return
        end

        local item_height = ugui.standard_styler.params.listbox_item.height
        local scroll_range = (item_height * #control.items) - rectangle.height

        if scroll_range <= 0 then
            return
        end

        local scroll_offset_px = data.ugui_scroll_y * scroll_range
        local first_visible = math.floor(scroll_offset_px / item_height) + 1
        local last_visible = math.floor((scroll_offset_px + rectangle.height) / item_height)

        if data.selected_index < first_visible then
            data.ugui_scroll_y = (data.selected_index - 1) * item_height / scroll_range
        elseif data.selected_index > last_visible then
            data.ugui_scroll_y = (data.selected_index * item_height - rectangle.height) / scroll_range
        end
    end

    if ugui.internal.mouse_captured_control == control._uid then
        local mouse_position = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
            or ugui.internal.environment.mouse_position
        local relative_y = mouse_position.y - rectangle.y
        local new_index = index_from_y(relative_y)
        data.selected_index = new_index

        local overshoot = nil
        if relative_y > rectangle.height then
            overshoot = relative_y - rectangle.height
        end
        if relative_y < 0 then
            overshoot = relative_y
        end
        if overshoot ~= nil then
            overshoot = ugui.internal.clamp(overshoot, -50, 50)
            data.ugui_scroll_y = data.ugui_scroll_y + one_item_scroll_y * ugui.internal.delta_time * overshoot * 2
        end
    end


    if ugui.internal.keyboard_captured_control == control._uid then
        for i = 1, #ugui.internal.environment.key_events do
            local e = ugui.internal.environment.key_events[i]
            if not e.keycode2 or not e.pressed then
                goto continue
            end

            if e.keycode2 == Mupen.keycode.SDLK_UP and data.selected_index ~= nil then
                data.selected_index = ugui.internal.clamp(data.selected_index - 1, 1, #control.items)
                scroll_selected_index_into_view()
            end
            if e.keycode2 == Mupen.keycode.SDLK_DOWN and data.selected_index ~= nil then
                data.selected_index = ugui.internal.clamp(data.selected_index + 1, 1, #control.items)
                scroll_selected_index_into_view()
            end
            if e.keycode2 == Mupen.keycode.SDLK_C and e.ctrl and data.selected_index ~= nil then
                local item = control.items[data.selected_index]
                clipboard.set('text', item)
            end
            if e.keycode2 == Mupen.keycode.SDLK_PAGEUP and data.selected_index ~= nil then
                data.selected_index = data.selected_index - items_per_page
                scroll_selected_index_into_view()
            end
            if e.keycode2 == Mupen.keycode.SDLK_PAGEDOWN and data.selected_index ~= nil then
                data.selected_index = data.selected_index + items_per_page
                scroll_selected_index_into_view()
            end
            if e.keycode2 == Mupen.keycode.SDLK_HOME then
                data.selected_index = 1
                scroll_selected_index_into_view()
            end
            if e.keycode2 == Mupen.keycode.SDLK_END then
                data.selected_index = #control.items
                scroll_selected_index_into_view()
            end

            ::continue::
        end
    end

    data.ugui_scroll_y = ugui.internal.clamp(data.ugui_scroll_y, 0, 1)
    if not y_overflow then
        data.ugui_scroll_y = 0
    end
    if data.selected_index ~= nil then
        data.selected_index = ugui.internal.clamp(data.selected_index, 1, #control.items)
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        control.selected_index ~= data.selected_index)

    return {
        primary = data.selected_index,
        meta = {signal_change = data.signal_change},
    }
end


local listbox_draw = function(control)
    ugui.standard_styler.draw_listbox(control)
end

---@param control UguiListBox
---@return UguiVector2
local function listbox_measure(control)
    local bounds = ugui.standard_styler.get_desired_listbox_content_bounds(control)
    return {x = control.horizontal_scroll and bounds.width or 1, y = bounds.height}
end

---Places a UguiListBox.
---@param control UguiListBox The control table.
---@param fn fun()? A callback whose placed controls become children of the listbox.
---@return integer, UguiMeta # The new selected index.
ugui.listbox = function(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    ugui.internal.assert(type(control.selected_index) == 'number' or type(control.selected_index) == 'nil',
        'expected selected_index to be number or nil')
    ugui.internal.assert(type(control.horizontal_scroll) == 'nil' or type(control.horizontal_scroll) == 'boolean',
        'expected horizontal_scroll to be boolean or nil')
    control.draw = control.draw or listbox_draw
    control.measure = control.measure or listbox_measure

    control.get_return_value = control.get_return_value or listbox_get_return_value
    local result = ugui.internal.control(control, 'listbox', fn, initialize_listbox_data)

    return result.primary, result.meta
end
