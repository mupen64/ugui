--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ListBox : UguiControl
---@field public items RichText[] The items contained in the control.
---@field public selected_index integer? The index of the currently selected item into the items array. If `nil`, no item is selected.
---@field public horizontal_scroll boolean? Whether items' horizontal sizes contribute to control layout. Slow for large lists.
---@field public listbox_back_color UguiColorSource? The background color.
---@field public listbox_border_color UguiColorSource? The border color.
---@field public listbox_item_height number? The height of each item.
---@field public listbox_item_back_color UguiColorSource? The unselected item background color.
---@field public listbox_item_text_color UguiColorSource? The unselected item text color.
---@field public listbox_item_selected_back_color UguiColorSource? The selected item background color.
---@field public listbox_item_selected_text_color UguiColorSource? The selected item text color.
---A listbox which allows the user to choose from a list of items.

ugui.internal.register_validator('ListBox', function(o)
    ugui.internal.validate_many({
        {'table', o.items},
        {'number?', o.selected_index},
        {'boolean?', o.horizontal_scroll},
        {'number', o.listbox_item_height},
        {'UguiColorSource', o.listbox_back_color},
        {'UguiColorSource', o.listbox_border_color},
        {'UguiColorSource', o.listbox_item_back_color},
        {'UguiColorSource', o.listbox_item_text_color},
        {'UguiColorSource', o.listbox_item_selected_back_color},
        {'UguiColorSource', o.listbox_item_selected_text_color},
    })
end)

local function listbox_uids()
    return ugui.internal.base_uids_per_control() + 1
end


---@param control ListBox
local listbox_measure = function(control)
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local w = 0
    if control.horizontal_scroll then
        for i = 1, #control.items, 1 do
            local result = ugui.internal.compute_rich_text(control.items[i], plaintext, font_name, font_size, icon_size)
            w = math.max(w, result.size.x)
        end
    end
    local h = #control.items * control.listbox_item_height
    return {x = w, y = h}
end


---Gets the number of UID slots reserved by a ListBox.
---@return integer
function ugui.listbox_uids()
    return listbox_uids()
end

---@param control ListBox
---@param data UguiControlData
local function listbox_scroll_range(control, data)
    return data.ugui_scroll_range_y or math.max(0, data.desired_size.y - data.render_rect.height)
end

local function listbox_set_event_index(control, data, index)
    data.selected_index = ugui.internal.clamp(index, 1, #control.items)
    data.primary = data.selected_index
    data.event_selected_index_pending = true
end

local function listbox_select_at_y(control, data, y)
    local offset = (data.ugui_scroll_y or 0) * listbox_scroll_range(control, data)
    listbox_set_event_index(control, data, math.ceil((y + offset) / control.listbox_item_height))
end

local function listbox_scroll_selected_into_view(control, data)
    local scroll_range = listbox_scroll_range(control, data)
    if data.selected_index == nil or scroll_range <= 0 then
        return
    end

    local item_height = control.listbox_item_height
    local height = data.render_rect.height
    local offset = (data.ugui_scroll_y or 0) * scroll_range
    local first_visible = math.floor(offset / item_height) + 1
    local last_visible = math.floor((offset + height) / item_height)
    if data.selected_index < first_visible then
        data.ugui_scroll_y = (data.selected_index - 1) * item_height / scroll_range
    elseif data.selected_index > last_visible then
        data.ugui_scroll_y = (data.selected_index * item_height - height) / scroll_range
    end
    data.ugui_scroll_y = ugui.internal.clamp(data.ugui_scroll_y or 0, 0, 1)
end

---@param control ListBox
---@param data UguiControlData
function ugui.listbox_logic(control, data)
    if data.event_selected_index_pending then
        data.event_selected_index_pending = nil
    else
        data.selected_index = control.selected_index
    end

    if not data.ugui_enabled then
        data.listbox_drag_y = nil
    end

    if not data.desired_size or not data.render_rect then
        data.primary = data.selected_index
        data.signal_change = ugui.signal_change_states.none
        return
    end

    local scroll_range = listbox_scroll_range(control, data)
    data.ugui_scroll_y = data.ugui_scroll_y or 0
    if data.listbox_drag_y ~= nil then
        local y = data.listbox_drag_y
        listbox_select_at_y(control, data, y)
        data.event_selected_index_pending = nil
        local overshoot = y < 0 and y or math.max(0, y - data.render_rect.height)
        if scroll_range > 0 then
            data.ugui_scroll_y = data.ugui_scroll_y + control.listbox_item_height / scroll_range
                * ugui.internal.delta_time * ugui.internal.clamp(overshoot, -50, 50) * 2
        end
    end

    data.ugui_scroll_y = ugui.internal.clamp(data.ugui_scroll_y, 0, 1)
    if data.desired_size.y <= data.render_rect.height then
        data.ugui_scroll_y = 0
    end
    if data.selected_index ~= nil then
        data.selected_index = ugui.internal.clamp(data.selected_index, 1, #control.items)
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        control.selected_index ~= data.selected_index)
    data.primary = data.selected_index
end

---@param e UguiMouseDownEvent
function ugui.listbox_mousedown(e)
    if e.button ~= 0 or not e.current_data.desired_size or not e.current_data.render_rect then
        return
    end

    local data = e.current_data
    data.listbox_drag_y = e.position.y
    listbox_select_at_y(e.current, data, e.position.y)
    e.handled = true
end

---@param e UguiMouseMoveEvent
function ugui.listbox_mousemove(e)
    local data = e.current_data
    if data.listbox_drag_y == nil then
        return
    end

    data.listbox_drag_y = e.position.y
    listbox_select_at_y(e.current, data, e.position.y)
    e.handled = true
end

---@param e UguiMouseUpEvent
function ugui.listbox_mouseup(e)
    local data = e.current_data
    if e.button ~= 0 or data.listbox_drag_y == nil then
        return
    end

    listbox_select_at_y(e.current, data, e.position.y)
    data.listbox_drag_y = nil
    e.handled = true
end

---@param e UguiUnfocusEvent
function ugui.listbox_focuslost(e)
    e.current_data.listbox_drag_y = nil
end

---@param e UguiKeyDownEvent
function ugui.listbox_keydown(e)
    local control = e.current
    ---@cast control ListBox
    local data = e.current_data
    if not data.desired_size or not data.render_rect then
        return
    end

    local index = data.selected_index
    local key = e.keycode
    local keys = Mupen.keycode
    if key == keys.SDLK_HOME then
        index = 1
    elseif key == keys.SDLK_END then
        index = #control.items
    elseif index == nil then
        return
    elseif key == keys.SDLK_UP then
        index = index - 1
    elseif key == keys.SDLK_DOWN then
        index = index + 1
    elseif key == keys.SDLK_PAGEUP then
        index = index - math.floor(data.render_rect.height / control.listbox_item_height)
    elseif key == keys.SDLK_PAGEDOWN then
        index = index + math.floor(data.render_rect.height / control.listbox_item_height)
    elseif key == keys.SDLK_C and e.ctrl then
        clipboard.set('text', control.items[index])
        e.handled = true
        return
    else
        return
    end

    listbox_set_event_index(control, data, index)
    listbox_scroll_selected_into_view(control, data)
    e.handled = true
end

---Provides custom drawing for ListBox.
---@param control ListBox
---@param data UguiControlData
function ugui.listbox_draw(control, data)
    local rectangle = data.render_rect

    local item_back_color = ugui.internal.color_source_to_painter_color(control.listbox_item_back_color)
    local selected_back_color = ugui.internal.color_source_to_painter_color(control.listbox_item_selected_back_color)
    local item_text_color = control.listbox_item_text_color
    local selected_text_color = control.listbox_item_selected_text_color
    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.listbox_border_color))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
    p:fill(ugui.internal.color_source_to_painter_color(control.listbox_back_color))

    local scroll_x = data.ugui_scroll_x or 0
    local scroll_y = data.ugui_scroll_y or 0
    local scroll_range_x = data.ugui_scroll_range_x or math.max(0, data.desired_size.x - rectangle.width)
    local scroll_range_y = data.ugui_scroll_range_y or math.max(0, data.desired_size.y - rectangle.height)

    local index_begin = (scroll_y * scroll_range_y) / control.listbox_item_height
    local index_end = (rectangle.height + (scroll_y * scroll_range_y)) / control.listbox_item_height
    index_begin = ugui.internal.clamp(math.floor(index_begin), 1, #control.items)
    index_end = ugui.internal.clamp(math.ceil(index_end), 1, #control.items)

    local x_offset = math.max(scroll_range_x * scroll_x, 0)

    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')

    p:save()
    p:clip(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))

    for i = index_begin, index_end, 1 do
        local y_offset = (control.listbox_item_height * (i - 1)) - (scroll_y * scroll_range_y)

        local selected = data.selected_index == i

        if not control.items[i] then
            goto continue
        end

        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect({
            x = rectangle.x - x_offset,
            y = rectangle.y + y_offset,
            width = math.max(data.desired_size.x, rectangle.width),
            height = control.listbox_item_height,
        }))
        p:fill(selected and selected_back_color or item_back_color)

        local rect = {
            x = rectangle.x - x_offset + 2,
            y = rectangle.y + y_offset,
            width = math.max(data.desired_size.x, rectangle.width) - 4,
            height = control.listbox_item_height,
        }
        ugui.internal.draw_rich_text({
            rectangle = rect,
            align_x = ugui.alignment.start,
            text = control.items[i],
            color = selected and selected_text_color or item_text_color,
            plaintext = plaintext,
            text_antialiased = text_antialiased,
            font_name = font_name,
            font_size = font_size,
            icon_size = icon_size,
            wrap = false,
        })
        ::continue::
    end

    p:restore()
end

ugui.listbox_base = {
    listbox_back_color = '#FFFFFF',
    listbox_border_color = '#7A7A7A',
    listbox_item_height = 15,
    listbox_item_back_color = '#FFFFFF',
    listbox_item_text_color = '#000000',
    listbox_item_selected_back_color = '#0078D7',
    listbox_item_selected_text_color = '#FFFFFF',
    states = {
        [ugui.visual_states.disabled] = {
            listbox_item_text_color = '#A0A0A0',
            listbox_item_selected_back_color = '#FFFFFF',
            listbox_item_selected_text_color = '#A0A0A0',
        },
    },
    x_overflow = 'scroll',
    y_overflow = 'scroll',
    draw = ugui.listbox_draw,
    measure = listbox_measure,
    logic = ugui.listbox_logic,
    onmousedown = ugui.listbox_mousedown,
    onmousemove = ugui.listbox_mousemove,
    onmouseup = ugui.listbox_mouseup,
    onfocuslost = ugui.listbox_focuslost,
    onkeydown = ugui.listbox_keydown,
}

---Places a ListBox.
---@param control ListBox The control table.
---@param fn fun()? A callback whose placed controls become children of the listbox.
---@return integer, Meta # The new selected index.
function ugui.listbox(control, fn)
    control = ugui.internal.deep_merge(ugui.listbox_base, control)
    ugui.internal.validate('ListBox', control)

    local result = ugui.internal.control(control, 'listbox', function()
        if fn then
            fn()
        end
    end)

    return result.primary, result.meta
end
