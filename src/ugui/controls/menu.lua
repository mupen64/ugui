--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiMenuItem
---@field public items UguiMenuItem[]? The item's child items. If nil or empty, the item has no child items and is clickable.
---@field public enabled boolean? Whether the item is enabled. If nil or true, the item is enabled.
---@field public checked boolean? Whether the item is checked. If true, the item is checked.
---@field public text UguiRichText The item's text.
---Represents an item inside of a UguiMenu.

---@class UguiMenuResult
---@field public item UguiMenuItem? The item that was clicked, or nil if none was.
---@field public dismissed boolean Whether the menu was dismissed by clicking outside of it.

---@class UguiMenu : UguiControl
---@field public items UguiMenuItem[] The items contained in the menu.
---A menu, which allows the user to choose from a list of items.

local function menu_init(_, data)
    data.dismissed = 0
    data.hovered_path = {}
end

local function menu_size(items)
    local max_text_width = 0
    for i = 1, #items do
        local size = painter.measure_text(items[i].text, {
            family = ugui.standard_styler.params.font_name,
            size = ugui.standard_styler.params.font_size,
        })
        max_text_width = math.max(max_text_width, size.w)
    end
    return {
        width = max_text_width + ugui.standard_styler.params.menu_item.left_padding +
            ugui.standard_styler.params.menu_item.right_padding,
        height = #items * ugui.standard_styler.params.menu_item.height,
    }
end

local function menu_fit(rectangle, parent_rectangle)
    local window_size = ugui.internal.environment.window_size or {x = math.maxinteger, y = math.maxinteger}
    local overlap = ugui.standard_styler.params.menu.overlap_size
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

---@param control UguiMenu
---@param hovered_path integer[]
---@return {items: UguiMenuItem[], rectangle: UguiRect, depth: integer}[]
local function menu_get_visible(control, hovered_path)
    local visible = {}
    local rectangle = ugui.internal.deep_clone(assert(control._render_rect))
    visible[1] = {items = control.items, rectangle = rectangle, depth = 1}

    for depth = 1, #hovered_path do
        local item_index = hovered_path[depth]
        local parent = visible[depth]
        local item = parent and parent.items[item_index]
        if not item or item.enabled == false or not item.items or #item.items == 0 then
            break
        end

        local size = menu_size(item.items)
        local item_height = ugui.standard_styler.params.menu_item.height
        local overlap = ugui.standard_styler.params.menu.overlap_size
        local child_rectangle = {
            x = parent.rectangle.x + parent.rectangle.width - overlap,
            y = parent.rectangle.y + (item_index - 1) * item_height,
            width = size.width,
            height = size.height,
        }
        menu_fit(child_rectangle, parent.rectangle)
        visible[#visible + 1] = {
            items = item.items,
            rectangle = child_rectangle,
            depth = depth + 1,
        }
    end
    return visible
end

---@param control UguiMenu
---@param point UguiVector2
---@return boolean
local function menu_hittest(control, point)
    local data = ugui.internal.control_data[control._uid]
    local hovered_path = data and data.hovered_path or {}
    local visible_menus = menu_get_visible(control, hovered_path)
    for i = 1, #visible_menus do
        if ugui.internal.point_in_rect(point, visible_menus[i].rectangle) then
            return true
        end
    end
    return false
end

---@param control UguiMenu
---@param data any
---@return UguiControlReturnValue
local function menu_get_return_value(control, data)
    data.hovered_path = data.hovered_path or {}
    local result = {item = nil, dismissed = false}
    local visible_menus = menu_get_visible(control, data.hovered_path)
    local mouse_position = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
        or ugui.internal.environment.mouse_position

    if data.dismissed == 2 then
        data.dismissed = 0
        result.dismissed = true
    elseif data.dismissed == 1 then
        data.dismissed = 2
    end

    local mouse_down_position = ugui.internal.untransform_point(control, ugui.internal.mouse_down_position)
        or ugui.internal.mouse_down_position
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
        local item_height = ugui.standard_styler.params.menu_item.height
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

    if ugui.internal.clicked_control == control._uid and hovered_menu and hovered_item_index then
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

local menu_draw = function(control)
    local data = ugui.internal.control_data[control._uid]
    local visible_menus = menu_get_visible(control, data.hovered_path or {})
    for i = 1, #visible_menus do
        local menu = visible_menus[i]
        ugui.standard_styler.draw_menu(control, menu.rectangle, data.hovered_path[menu.depth])
    end
end

---Places a UguiMenu.
---@param control UguiMenu The control table.
---@return UguiMenuResult, UguiMeta # The menu result.
ugui.menu = function(control)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    control.z_index = control.z_index or 1000

    local size = menu_size(control.items)
    local rectangle = assert(control.rectangle)
    rectangle.width = size.width
    rectangle.height = size.height
    control.draw = control.draw or menu_draw
    control.hittest = control.hittest or menu_hittest
    control.get_return_value = control.get_return_value or menu_get_return_value

    local render_rect = ugui.internal.compute_render_rect(control)
    local parent_offset_x = render_rect.x - rectangle.x
    local parent_offset_y = render_rect.y - rectangle.y
    menu_fit(render_rect, rawget(control, '_parent_rectangle'))
    rectangle.x = render_rect.x - parent_offset_x
    rectangle.y = render_rect.y - parent_offset_y

    local result = ugui.internal.control(control, 'menu', nil, menu_init)
    return result.primary, result.meta
end
