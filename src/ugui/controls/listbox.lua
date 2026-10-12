--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ListBox : UguiControl
---@field public items RichText[] The items contained in the control.
---@field public selected_index integer? The index of the currently selected item into the items array. If `nil`, no item is selected.
---@field public horizontal_scroll boolean? Whether horizontal scrolling will be enabled when items go beyond the width of the control. Will impact performance greatly, use with care.
---@field public listbox_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public listbox_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public listbox_item_height? number The height of each item.
---@field public listbox_scrollbar_mixin? table Style mixin for the scrollbars.
---@field public listbox_item_back_colors? table<integer, UguiColorSource> Per-visual-state item background colors.
---@field public listbox_item_text_colors? table<integer, UguiColorSource> Per-visual-state item text colors.
---A listbox which allows the user to choose from a list of items.
---If the items don't fit in the control's bounds vertically, vertical scrolling will be enabled.
---If the items don't fit in the control's bounds horizontally, horizontal scrolling will be enabled if horizontal_scroll is true.
---The `rectangle` field might be mutated to accommodate the scrollbars.

ugui.listbox_mixin = {
    listbox_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FFFFFF'),
    },
    listbox_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#7A7A7A'),
    },
    listbox_item_height = 15,
    listbox_scrollbar_mixin = ugui.scrollbar_mixin,
    listbox_item_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#0078D7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FFFFFF'),
    },
    listbox_item_text_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#A0A0A0'),
    },
}

local function listbox_get_uids()
    local n = 1

    local scrollbar_1<const> = n
    n = n + ugui.scrollbar_uids()

    local scrollbar_2<const> = n
    n = n + ugui.scrollbar_uids()

    return {total = n, scrollbar_1 = scrollbar_1, scrollbar_2 = scrollbar_2}
end
local listbox_uids<const> = listbox_get_uids()

---Gets the number of UID slots reserved by a ListBox.
---@return integer
ugui.listbox_uids = function()
    return listbox_uids.total
end

local function initialize_listbox_data(control, data)
    if data.scroll_x == nil then
        data.scroll_x = 0
    end
    if data.scroll_y == nil then
        data.scroll_y = 0
    end
end

---@param control ListBox
---@param data any
---@return ControlReturnValue
local function listbox_get_return_value(control, data)
    data.selected_index = control.selected_index

    local data = ugui.internal.control_data[control.uid]
    local render_rect = data.render_rect
    local rectangle = {
        x = render_rect.x,
        y = render_rect.y,
        width = render_rect.width,
        height = render_rect.height,
    }
    local content_bounds = ugui.standard_styler.get_desired_listbox_content_bounds(control)
    local x_overflow = content_bounds.width > rectangle.width
    local y_overflow = content_bounds.height > rectangle.height

    if x_overflow then
        rectangle.height = rectangle.height - control.listbox_scrollbar_mixin.scrollbar_thickness
    end
    if y_overflow then
        rectangle.width = rectangle.width - control.listbox_scrollbar_mixin.scrollbar_thickness
    end

    local one_item_scroll_y<const> = 1 / #control.items
    local items_per_page<const> = math.floor(rectangle.height / control.listbox_item_height)

    -- FIXME: This is pretty weird... we should have a mechanism at the ugui core level for this
    local can_mouse_scroll = false
    if ugui.internal.mouse_captured_control == nil then
        can_mouse_scroll = ugui.internal.hovered_control == control.uid
    end
    if ugui.internal.mouse_captured_control == control.uid then
        can_mouse_scroll = true
    end

    local function index_from_y(y)
        return math.ceil((y + (data.scroll_y *
                ((control.listbox_item_height * #control.items) - rectangle.height))) /
            control.listbox_item_height)
    end

    local function scroll_selected_index_into_view()
        if data.selected_index == nil then
            return
        end

        local item_height = control.listbox_item_height
        local scroll_range = (item_height * #control.items) - rectangle.height

        if scroll_range <= 0 then
            return
        end

        local scroll_offset_px = data.scroll_y * scroll_range
        local first_visible = math.floor(scroll_offset_px / item_height) + 1
        local last_visible = math.floor((scroll_offset_px + rectangle.height) / item_height)

        if data.selected_index < first_visible then
            data.scroll_y = (data.selected_index - 1) * item_height / scroll_range
        elseif data.selected_index > last_visible then
            data.scroll_y = (data.selected_index * item_height - rectangle.height) / scroll_range
        end
    end

    if ugui.internal.mouse_captured_control == control.uid then
        local relative_y = ugui.internal.environment.mouse_position.y - rectangle.y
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
            data.scroll_y = data.scroll_y + one_item_scroll_y * ugui.internal.delta_time * overshoot * 2
        end
    end

    if can_mouse_scroll then
        data.scroll_y = data.scroll_y - ugui.internal.environment._scroll_delta.y * one_item_scroll_y
    end

    if ugui.internal.keyboard_captured_control == control.uid then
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

    data.scroll_y = ugui.internal.clamp(data.scroll_y, 0, 1)
    if not y_overflow then
        data.scroll_y = 0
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


---Provides custom drawing for ListBox.
---@param control ListBox
ugui.listbox_draw = function(control)
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect

    local visual_state = ugui.get_visual_state(control)
    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.listbox_border_colors[visual_state]))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
    p:fill(ugui.internal.color_source_to_painter_color(control.listbox_back_colors[visual_state]))

    local content_bounds = ugui.standard_styler.get_desired_listbox_content_bounds(control)
    local scroll_x = data.scroll_x and data.scroll_x or 0
    local scroll_y = data.scroll_y and data.scroll_y or 0

    local index_begin = (scroll_y * (content_bounds.height - rectangle.height)) / control.listbox_item_height
    local index_end = (rectangle.height + (scroll_y * (content_bounds.height - rectangle.height))) / control.listbox_item_height
    index_begin = ugui.internal.clamp(math.floor(index_begin), 1, #control.items)
    index_end = ugui.internal.clamp(math.ceil(index_end), 1, #control.items)

    local x_offset = math.max((content_bounds.width - rectangle.width) * scroll_x, 0)

    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')

    p:save()
    p:clip(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))

    for i = index_begin, index_end, 1 do
        local y_offset = (control.listbox_item_height * (i - 1)) - (scroll_y * (content_bounds.height - rectangle.height))

        local item_visual_state = ugui.visual_states.normal
        if not control._enabled then
            item_visual_state = ugui.visual_states.disabled
        end

        if data.selected_index == i and control._enabled then
            item_visual_state = ugui.visual_states.active
        end

        if not control.items[i] then
            goto continue
        end

        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect({
            x = rectangle.x - x_offset,
            y = rectangle.y + y_offset,
            width = math.max(content_bounds.width, rectangle.width),
            height = control.listbox_item_height,
        }))
        p:fill(ugui.internal.color_source_to_painter_color(control.listbox_item_back_colors[item_visual_state]))

        local rect = {
            x = (rectangle.x - x_offset) + 2,
            y = rectangle.y + y_offset,
            width = math.max(content_bounds.width, rectangle.width) - 4,
            height = control.listbox_item_height,
        }
        ugui.internal.draw_rich_text({
            rectangle = rect,
            align_x = ugui.alignment.start,
            text = control.items[i],
            color = control.listbox_item_text_colors[item_visual_state],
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

---Places a ListBox.
---@param control ListBox The control table.
---@param fn fun()? A callback whose placed controls become children of the listbox.
---@return integer, Meta # The new selected index.
ugui.listbox = function(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    ugui.internal.assert(type(control.selected_index) == 'number' or type(control.selected_index) == 'nil',
        'expected selected_index to be number or nil')
    ugui.internal.assert(type(control.horizontal_scroll) == 'nil' or type(control.horizontal_scroll) == 'boolean',
        'expected horizontal_scroll to be boolean or nil')
    control = ugui.internal.deep_merge(ugui.listbox_mixin, control)
    control.draw = control.draw or ugui.listbox_draw
    control.measure = control.measure or listbox_measure
    local content_bounds = ugui.standard_styler.get_desired_listbox_content_bounds(control)
    local width = control.w or 0
    local height = control.h or 0
    local x_overflow = content_bounds.width > width
    local y_overflow = content_bounds.height > height

    -- If we need scrollbars, we shrink the control bounds to accomodate them.
    if x_overflow then
        control.h = height - control.listbox_scrollbar_mixin.scrollbar_thickness
    end
    if y_overflow then
        control.w = width - control.listbox_scrollbar_mixin.scrollbar_thickness
    end

    control.get_return_value = control.get_return_value or listbox_get_return_value
    local result = ugui.internal.control(control, 'listbox', fn, initialize_listbox_data)
    local data = ugui.internal.control_data[control.uid]

    local scrollbar_1_uid<const> = control.uid + listbox_uids.scrollbar_1
    local scrollbar_2_uid<const> = control.uid + listbox_uids.scrollbar_2

    if x_overflow then
        data.scroll_x = ugui.scrollbar(ugui.internal.deep_merge(control.listbox_scrollbar_mixin, {
            uid = scrollbar_1_uid,
            is_enabled = control._enabled,
            opacity = control.opacity,
            x = control.x,
            y = control.y + control.h,
            w = control.w,
            h = control.listbox_scrollbar_mixin.scrollbar_thickness,
            value = data.scroll_x,
            ratio = 1 / (content_bounds.width / control.w),
            z_index = control.z_index,
        }))
    end

    if y_overflow then
        data.scroll_y = ugui.scrollbar(ugui.internal.deep_merge(control.listbox_scrollbar_mixin, {
            uid = scrollbar_2_uid,
            is_enabled = control._enabled,
            opacity = control.opacity,
            x = control.x + control.w,
            y = control.y,
            w = control.listbox_scrollbar_mixin.scrollbar_thickness,
            h = control.h,
            value = data.scroll_y,
            ratio = 1 / (content_bounds.height / control.h),
            z_index = control.z_index,
        }))
    end

    return result.primary, result.meta
end
