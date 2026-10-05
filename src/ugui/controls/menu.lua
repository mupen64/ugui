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

---@class Menu : Control
---@field public items MenuItem[] The items contained in the menu.
---A menu, which allows the user to choose from a list of items.

---@type ControlRegistryEntry
ugui.registry.menu = {
    uids = function(control)
        ugui.internal.assert(control, 'control is required')
        ---@cast control Menu
        local function max_depth(items)
            local depth = 0
            for _, item in ipairs(items) do
                if item.items and #item.items > 0 then
                    depth = math.max(depth, max_depth(item.items) + 1)
                end
            end
            return depth
        end
        return 1 + max_depth(control.items)
    end,
    ---@param control Menu
    validate = function(control)
        ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    end,
    ---@param control Menu
    setup = function(control, data)
        data.dismissed = 0
    end,
    ---@param control Menu
    ---@return ControlReturnValue
    logic = function(control, data)
        local function reset_hovered_index_for_all_child_menus(uid, items)
            if ugui.internal.control_data[uid] then
                ugui.internal.control_data[uid].hovered_index = nil
            end
            for _, item in pairs(items) do
                if item.items then
                    reset_hovered_index_for_all_child_menus(uid + 1, item.items)
                end
            end
        end

        local result = {
            item = nil,
            dismissed = false,
        }

        -- We want to delay returning the dismissed state by a frame because we don't get to handle inputs otherwise,
        -- so we turn the dismissed flag into a tristate.
        if data.dismissed == 2 then
            data.dismissed = 0
            result.dismissed = true
        end

        if data.dismissed == 1 then
            data.dismissed = 2
        end

        if ugui.internal.is_mouse_just_down() and not ugui.internal.point_in_rect(ugui.internal.mouse_down_position, control.rectangle) then
            data.dismissed = 1
        end

        if ugui.internal.hovered_control == control.uid then
            reset_hovered_index_for_all_child_menus(control.uid, control.items)

            local i = math.floor((ugui.internal.environment.mouse_position.y - control.rectangle.y) /
                ugui.standard_styler.params.menu_item.height) + 1
            data.hovered_index = ugui.internal.clamp(i, 1, #control.items)
        end

        if ugui.internal.clicked_control == control.uid then
            local item = control.items[data.hovered_index]

            -- Only child-less items can be clicked
            if item.enabled ~= false and (item.items == nil or #item.items == 0) then
                result.item = item
            end
        end

        if result.dismissed or result.item then
            reset_hovered_index_for_all_child_menus(control.uid, control.items)
        end

        -- FIXME: Cursed flag... does this make sense?
        data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
            result.item ~= nil or result.dismissed)

        return {
            primary = result,
            meta = { signal_change = data.signal_change },
        }
    end,
    ---@param control Menu
    draw = function(control)
        ugui.standard_styler.draw_menu(control, control.rectangle)
    end,
}

---Places a Menu.
---@param control Menu The control table.
---@param fn fun()? A callback whose placed controls become children of the menu.
---@return MenuResult, Meta # The menu result.
ugui.menu = function(control, fn)
    control.z_index = control.z_index or 1000

    -- We adjust the dimensions with what should fit the content
    local max_text_width = 0
    for _, item in pairs(control.items) do
        local size = painter.measure_text(item.text, { family = ugui.standard_styler.params.font_name, size = ugui.standard_styler.params.font_size})
        if size.w > max_text_width then
            max_text_width = size.w
        end
    end

    control.rectangle.width = max_text_width + ugui.standard_styler.params.menu_item.left_padding +
        ugui.standard_styler.params.menu_item.right_padding
    control.rectangle.height = #control.items * ugui.standard_styler.params.menu_item.height

    -- Overflow avoidance: shift the X/Y position to avoid going out of bounds.
    local render_rect = ugui.internal.compute_render_rect(control)
    local parent_offset_x = render_rect.x - control.rectangle.x
    local parent_offset_y = render_rect.y - control.rectangle.y
    if render_rect.x + render_rect.width > ugui.internal.environment.window_size.x then
        -- If the menu has a parent and there's an overflow on the X axis, try snaking out of the situation by moving left of the menu.
        local parent_rectangle = rawget(control, '_parent_rectangle')
        if parent_rectangle then
            render_rect.x = parent_rectangle.x - control.rectangle.width +
                ugui.standard_styler.params.menu.overlap_size
        else
            render_rect.x = render_rect.x -
                (render_rect.x + render_rect.width - ugui.internal.environment.window_size.x)
        end
        control.rectangle.x = render_rect.x - parent_offset_x
    end
    if render_rect.y + render_rect.height > ugui.internal.environment.window_size.y then
        render_rect.y = render_rect.y -
            (render_rect.y + render_rect.height - ugui.internal.environment.window_size.y)
        control.rectangle.y = render_rect.y - parent_offset_y
    end

    local result = ugui.internal.control(control, 'menu', fn)
    local data = ugui.internal.control_data[control.uid]

    -- Show child menu if there's any hovered one
    if data.hovered_index ~= nil then
        local i = data.hovered_index
        local item = control.items[i]

        if item.items and item.enabled ~= false then
            local submenu_control = {
                uid = control.uid + 1,
                rectangle = {
                    x = control.rectangle.x + control.rectangle.width - ugui.standard_styler.params.menu.overlap_size,
                    y = control.rectangle.y + ((i - 1) * ugui.standard_styler.params.menu_item.height),
                    width = 0,
                    height = 0,
                },
                items = item.items,
                opacity = control.opacity,
                z_index = (control.z_index or 0) + 1,
            }
            rawset(submenu_control, '_parent_rectangle', ugui.internal.deep_clone(data.render_rect))
            local submenu_result = ugui.menu(submenu_control)

            if submenu_result.item then
                result.dismissed = false
                result.item = submenu_result.item
            end
        end
    end

    return result, result.meta
end
