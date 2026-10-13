--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class MenuItem
---@field public items MenuItem[]? The item's child items. If nil or empty, the item has no child items and is clickable.
---@field public enabled boolean? Whether the item is enabled. If nil or true, the item is enabled.
---@field public checked boolean? Whether the item is checked. If true, the item is checked.
---@field public text RichText The item's text.
---Represents an item inside of a Menu.

---@class MenuResult
---@field public item MenuItem? The item that was clicked, or nil if none was.
---@field public dismissed boolean Whether the menu was dismissed by clicking outside of it.

---@class Menu : UguiControl
---@field public items MenuItem[] The items contained in the menu.
---@field public menu_overlap_size? any Style mixin override.
---@field public menu_back_colors? any Style mixin override.
---@field public menu_border_colors? any Style mixin override.
---@field public menu_item_height? any Style mixin override.
---@field public menu_item_left_padding? any Style mixin override.
---@field public menu_item_right_padding? any Style mixin override.
---@field public menu_item_back_colors? any Style mixin override.
---@field public menu_item_border_colors? any Style mixin override.
---@field public menu_item_text_colors? any Style mixin override.
---A menu, which allows the user to choose from a list of items.

ugui.menu_mixin = {
    menu_overlap_size = 3,
    menu_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#F2F2F2'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#F2F2F2'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#F2F2F2'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#F2F2F2'),
    },
    menu_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#CCCCCC'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#CCCCCC'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#CCCCCC'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    menu_item_height = 22,
    menu_item_left_padding = 32,
    menu_item_right_padding = 32,
    menu_item_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#00000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#91C9F7'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#91C9F7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#00000000'),
    },
    menu_item_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#CCCCCC'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#CCCCCC'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#CCCCCC'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    menu_item_text_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#6D6D6D'),
    },
}

---Gets the number of UID slots reserved by a Menu.
---@return integer
ugui.menu_uids = function()
    return 1
end

local function menu_init(_, data)
    data.dismissed = 0
    data.hovered_path = {}
end

---@param items MenuItem[]
---@param control Menu
local function menu_size(items, control)
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local max_text_width = 0
    for i = 1, #items do
        local size = painter.measure_text(items[i].text, {
            family = font_name,
            size = font_size,
        })
        max_text_width = math.max(max_text_width, size.w)
    end
    return {
        width = max_text_width + control.menu_item_left_padding + control.menu_item_right_padding,
        height = #items * control.menu_item_height,
    }
end

---@param rectangle UguiRect
---@param parent_rectangle UguiRect?
---@param control Menu
local function menu_fit(rectangle, parent_rectangle, control)
    local window_size = ugui.internal.environment.window_size or {x = math.maxinteger, y = math.maxinteger}
    local overlap = control.menu_overlap_size
    if rectangle.x + rectangle.width > window_size.x then
        if parent_rectangle then
            rectangle.x = parent_rectangle.x - rectangle.width + overlap
        else
            rectangle.x = rectangle.x - (rectangle.x + rectangle.width - window_size.x)
        end
    end
    if rectangle.y + rectangle.height > window_size.y then
        rectangle.y = rectangle.y - (rectangle.y + rectangle.height - window_size.y)
    end
    return rectangle
end

---@param control Menu
---@param hovered_path integer[]
---@return {items: MenuItem[], rectangle: UguiRect, depth: integer}[]
local function menu_get_visible(control, hovered_path)
    local visible = {}
    local data = ugui.internal.control_data[control.uid]
    local rectangle = ugui.internal.deep_clone(data.render_rect)
    visible[1] = {items = control.items, rectangle = rectangle, depth = 1}

    for depth = 1, #hovered_path do
        local item_index = hovered_path[depth]
        local parent = visible[depth]
        local item = parent and parent.items[item_index]
        if not item or item.enabled == false or not item.items or #item.items == 0 then
            break
        end

        local size = menu_size(item.items, control)
        local item_height = control.menu_item_height
        local overlap = control.menu_overlap_size
        local child_rectangle = {
            x = parent.rectangle.x + parent.rectangle.width - overlap,
            y = parent.rectangle.y + (item_index - 1) * item_height,
            width = size.width,
            height = size.height,
        }
        menu_fit(child_rectangle, parent.rectangle, control)
        visible[#visible + 1] = {
            items = item.items,
            rectangle = child_rectangle,
            depth = depth + 1,
        }
    end
    return visible
end

---@param control Menu
---@param point UguiVector2
---@return boolean
local function menu_hittest(control, point)
    local data = ugui.internal.control_data[control.uid]
    local hovered_path = data and data.hovered_path or {}
    local visible_menus = menu_get_visible(control, hovered_path)
    for i = 1, #visible_menus do
        if ugui.internal.point_in_rect(point, visible_menus[i].rectangle) then
            return true
        end
    end
    return false
end

---@param control Menu
---@param data UguiControlData
---@return ControlReturnValue
local function menu_get_return_value(control, data)
    data.hovered_path = data.hovered_path or {}
    local result = {item = nil, dismissed = false}
    local visible_menus = menu_get_visible(control, data.hovered_path)
    local mouse_position = ugui.internal.environment.mouse_position

    if data.dismissed == 2 then
        data.dismissed = 0
        result.dismissed = true
    elseif data.dismissed == 1 then
        data.dismissed = 2
    end

    local mouse_down_position = ugui.internal.mouse_down_position
    if ugui.internal.is_mouse_just_down() then
        local inside_menu = false
        for i = 1, #visible_menus do
            if ugui.internal.point_in_rect(mouse_down_position, visible_menus[i].rectangle) then
                inside_menu = true
                break
            end
        end
        if not inside_menu then
            data.dismissed = 1
        end
    end

    local hovered_menu
    for i = #visible_menus, 1, -1 do
        if ugui.internal.point_in_rect(mouse_position, visible_menus[i].rectangle) then
            hovered_menu = visible_menus[i]
            break
        end
    end

    local hovered_item_index
    if hovered_menu then
        local item_height = control.menu_item_height
        local item_index = math.floor((mouse_position.y - hovered_menu.rectangle.y) / item_height) + 1
        if item_index >= 1 and item_index <= #hovered_menu.items then
            local hovered_path = {}
            for depth = 1, hovered_menu.depth - 1 do
                hovered_path[depth] = data.hovered_path[depth]
            end
            hovered_path[hovered_menu.depth] = item_index
            data.hovered_path = hovered_path
            hovered_item_index = item_index
        end
    end

    if ugui.internal.clicked_control == control.uid and hovered_menu and hovered_item_index then
        local item = hovered_menu.items[hovered_item_index]
        if item.enabled ~= false and (not item.items or #item.items == 0) then
            result.item = item
        end
    end

    if result.dismissed or result.item then
        data.hovered_path = {}
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        result.item ~= nil or result.dismissed)
    return {
        primary = result,
        meta = {signal_change = data.signal_change},
    }
end

---Provides custom drawing for Menu.
---@param control Menu
ugui.menu_draw = function(control)
    local data = ugui.internal.control_data[control.uid]
    local visible_menus = menu_get_visible(control, data.hovered_path or {})
    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')

    for i = 1, #visible_menus do
        local menu = visible_menus[i]
        local rectangle = menu.rectangle
        local hovered_index = data.hovered_path[menu.depth]
        local visual_state = ugui.get_visual_state(control)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.menu_border_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(control.menu_back_colors[visual_state]))
        if hovered_index == nil then
            hovered_index = ugui.internal.control_data[control.uid].hovered_index
        end

        local y = rectangle.y

        for item_index = 1, #control.items do
            local item = control.items[item_index]
            local item_rectangle = ugui.internal.inflate_rect({
                x = rectangle.x,
                y = y,
                width = rectangle.width,
                height = control.menu_item_height,
            }, -1)

            local item_visual_state = ugui.visual_states.normal
            if hovered_index == item_index then
                item_visual_state = ugui.visual_states.hovered
            end
            if item.enabled == false then
                item_visual_state = ugui.visual_states.disabled
            end

            p:begin_path()
            p:rect(ugui.internal.rect_to_painter_rect(item_rectangle))
            p:fill(ugui.internal.color_source_to_painter_color(control.menu_item_back_colors[item_visual_state]))
            local text_color = control.menu_item_text_colors[item_visual_state]
            p:save()
            p:clip(ugui.internal.rect_to_painter_rect(item_rectangle))

            if item.checked then
                local icon_rect = ugui.internal.inflate_rect({
                    x = item_rectangle.x + (control.menu_item_left_padding - item_rectangle.height) * 0.5,
                    y = item_rectangle.y,
                    width = item_rectangle.height,
                    height = item_rectangle.height,
                }, -3)
                ugui.draw_icon(icon_rect, text_color, 'checkmark')
            end

            if item.items then
                local icon_rect = ugui.internal.inflate_rect({
                    x = item_rectangle.x + item_rectangle.width - control.menu_item_right_padding,
                    y = item_rectangle.y,
                    width = control.menu_item_right_padding,
                    height = item_rectangle.height,
                }, -3)
                ugui.draw_icon(icon_rect, text_color, 'arrow_right')
            end

            local text_rect = {
                x = item_rectangle.x + control.menu_item_left_padding,
                y = item_rectangle.y,
                width = 9999999,
                height = item_rectangle.height,
            }

            p:begin_path()
            p:text(item.text, ugui.internal.rect_to_painter_rect(text_rect), {
                family = font_name,
                size = font_size,
                weight = 400,
                slant = 'normal',
                align_x = 'left',
                align_y = 'center',
                antialiased = text_antialiased ~= false,
                overflow = 'visible',
                clip = false,
            })
            p:fill(ugui.internal.color_source_to_painter_color(text_color))
            p:restore()
            y = y + control.menu_item_height
        end
    end
end

---Places a Menu.
---@param control Menu The control table.
---@return MenuResult, Meta # The menu result.
ugui.menu = function(control)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    local items = control.items
    control = ugui.internal.deep_merge(ugui.menu_mixin, control)
    control.items = items

    control.z_index = control.z_index or 1000

    local size = menu_size(control.items, control)
    control.w = size.width
    control.h = size.height
    control.draw = control.draw or ugui.menu_draw
    control.hittest = control.hittest or menu_hittest
    control.get_return_value = control.get_return_value or menu_get_return_value

    local result = ugui.internal.control(control, 'menu', nil, menu_init)
    return result.primary, result.meta
end
