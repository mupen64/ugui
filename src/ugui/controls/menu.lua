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
---@field public menu_overlap_size number? The overlap between adjacent menus.
---@field public menu_back_color UguiColorSource? The menu background color.
---@field public menu_border_color UguiColorSource? The menu border color.
---@field public menu_item_height number? The height of each item.
---@field public menu_item_left_padding number? The space reserved before item text.
---@field public menu_item_right_padding number? The space reserved after item text.
---@field public menu_item_back_color UguiColorSource? The item background color.
---@field public menu_item_border_color UguiColorSource? The item border color (reserved).
---@field public menu_item_text_color UguiColorSource? The item text and icon color.
---A menu, which allows the user to choose from a list of items.

ugui.internal.register_validator('Menu', function(control)
    ugui.internal.validate_many({
        {'table', control.items},
        {'number', control.menu_overlap_size},
        {'number', control.menu_item_height},
        {'number', control.menu_item_left_padding},
        {'number', control.menu_item_right_padding},
        {'UguiColorSource', control.menu_back_color},
        {'UguiColorSource', control.menu_border_color},
        {'UguiColorSource', control.menu_item_back_color},
        {'UguiColorSource', control.menu_item_border_color},
        {'UguiColorSource', control.menu_item_text_color},
    })
end)

local function menu_init(_, data)
    data.dismissed = 0
    data.hovered_path = {}
end

---@param items MenuItem[]
---@param control Menu
local function menu_size(items, control)
    local font_name = ugui.internal.resolve_prop(control, 'font_name')
    local font_size = ugui.internal.resolve_prop(control, 'font_size')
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
    menu_fit(rectangle, nil, control)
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


---Gets the number of UID slots reserved by a Menu.
---@return integer
function ugui.menu_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---@param e UguiMouseEvent
---@return UguiVector2
local function menu_event_point(e)
    local rectangle = e.current_data.render_rect
    ---@cast rectangle UguiRect
    return {x = rectangle.x + e.position.x, y = rectangle.y + e.position.y}
end

---@param e UguiMouseEvent
---@return MenuItem?
local function menu_update_hover(e)
    local control = e.current
    ---@cast control Menu
    local data = e.current_data
    local point = menu_event_point(e)
    local visible_menus = menu_get_visible(control, data.hovered_path or {})
    for i = #visible_menus, 1, -1 do
        local menu = visible_menus[i]
        if ugui.internal.point_in_rect(point, menu.rectangle) then
            local item_index = math.floor((point.y - menu.rectangle.y) / control.menu_item_height) + 1
            if item_index >= 1 and item_index <= #menu.items then
                local hovered_path = {}
                for depth = 1, menu.depth - 1 do
                    hovered_path[depth] = data.hovered_path[depth]
                end
                hovered_path[menu.depth] = item_index
                data.hovered_path = hovered_path
                return menu.items[item_index]
            end
            return nil
        end
    end
end

---@param e UguiMouseEvent
function ugui.menu_mousemove(e)
    if not e.current_data.event_item_pending then
        menu_update_hover(e)
    end
end

---@param e UguiKeyDownEvent
function ugui.menu_keydown(e)
    local control = e.current
    ---@cast control Menu
    local data = e.current_data
    local path = data.hovered_path or {}
    local visible = menu_get_visible(control, path)
    local depth = #visible
    local menu = visible[depth]
    if not menu then return end

    local key = e.keycode
    if key == Mupen.keycode.SDLK_UP or key == Mupen.keycode.SDLK_DOWN then
        local step = key == Mupen.keycode.SDLK_UP and -1 or 1
        local index = path[depth] or (step > 0 and 0 or #menu.items + 1)
        for _ = 1, #menu.items do
            index = ((index - 1 + step) % #menu.items) + 1
            if menu.items[index].enabled ~= false then
                for i = depth, #path do path[i] = nil end
                path[depth] = index
                data.hovered_path = path
                break
            end
        end
    elseif key == Mupen.keycode.SDLK_RIGHT then
        local item = menu.items[path[depth] or 0]
        if item and item.enabled ~= false and item.items and #item.items > 0 then
            path[depth + 1] = 1
            data.hovered_path = path
        end
    elseif key == Mupen.keycode.SDLK_LEFT and depth > 1 then
        path[depth] = nil
        data.hovered_path = path
    elseif key == Mupen.keycode.SDLK_RETURN or key == Mupen.keycode.SDLK_KP_ENTER then
        local item = menu.items[path[depth] or 0]
        if item and item.enabled ~= false then
            if item.items and #item.items > 0 then
                path[depth + 1] = 1
                data.hovered_path = path
            else
                data.event_item_pending = item
            end
        end
    end
end

---@param e UguiUnfocusEvent
function ugui.menu_focuslost(e)
    e.current_data.dismissed = 1
end

---@param e UguiClickEvent
function ugui.menu_click(e)
    if e.button ~= 0 then return end

    local item = menu_update_hover(e)
    if item and item.enabled ~= false and (not item.items or #item.items == 0) then
        e.current_data.event_item_pending = item
    end
    e.handled = true
end

---@param control Menu
---@param data UguiControlData
function ugui.menu_logic(control, data)
    data.hovered_path = data.hovered_path or {}
    local result = {item = data.event_item_pending, dismissed = false}
    data.event_item_pending = nil

    if data.dismissed == 2 then
        data.dismissed = 0
        result.dismissed = true
    elseif data.dismissed == 1 then
        data.dismissed = 2
    end

    if result.dismissed or result.item then
        data.hovered_path = {}
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        result.item ~= nil or result.dismissed)
    data.primary = result
end

---Provides custom drawing for Menu.
---@param control Menu
---@param data UguiControlData
function ugui.menu_draw(control, data)
    -- The scene renderer has already resolved the menu state, but items need independent states.
    local base_control = data.menu_style_control or control
    local item_styles = {}
    local function item_style(state)
        if not item_styles[state] then
            local overrides = base_control.states and base_control.states[state]
            item_styles[state] = overrides and ugui.internal.deep_merge(base_control, overrides) or base_control
        end
        return item_styles[state]
    end
    local visible_menus = menu_get_visible(control, data.hovered_path or {})
    local text_antialiased = ugui.internal.resolve_prop(control, 'text_antialiased')
    local font_name = ugui.internal.resolve_prop(control, 'font_name')
    local font_size = ugui.internal.resolve_prop(control, 'font_size')

    for i = 1, #visible_menus do
        local menu = visible_menus[i]
        local rectangle = menu.rectangle
        local hovered_index = data.hovered_path[menu.depth]

        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.menu_border_color))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(control.menu_back_color))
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

            local style = item_style(item_visual_state)
            p:begin_path()
            p:rect(ugui.internal.rect_to_painter_rect(item_rectangle))
            p:fill(ugui.internal.color_source_to_painter_color(style.menu_item_back_color))
            local text_color = style.menu_item_text_color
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

ugui.menu_base = {
    menu_overlap_size = 3,
    menu_back_color = '#F2F2F2',
    menu_border_color = '#CCCCCC',
    menu_item_height = 22,
    menu_item_left_padding = 32,
    menu_item_right_padding = 32,
    menu_item_back_color = '#00000000',
    menu_item_border_color = '#CCCCCC',
    menu_item_text_color = '#000000',
    states = {
        [ugui.visual_states.hovered] = {
            menu_item_back_color = '#91C9F7',
        },
        [ugui.visual_states.active] = {
            menu_item_back_color = '#91C9F7',
        },
        [ugui.visual_states.disabled] = {
            menu_item_text_color = '#6D6D6D',
        },
    },
    draw = ugui.menu_draw,
    hittest = menu_hittest,
    logic = ugui.menu_logic,
    onmouseenter = ugui.menu_mousemove,
    onmousemove = ugui.menu_mousemove,
    onkeydown = ugui.menu_keydown,
    onfocuslost = ugui.menu_focuslost,
    onclick = ugui.menu_click,
}

---Places a Menu.
---@param control Menu The control table.
---@return MenuResult, Meta # The menu result.
function ugui.menu(control)
    local items = control.items
    control = ugui.internal.deep_merge(ugui.menu_base, control)
    if items ~= nil then control.items = items end
    ugui.internal.validate('Menu', control)

    control.z_index = control.z_index or 1000

    local size = menu_size(control.items, control)
    control.w = size.width
    control.h = size.height

    local result = ugui.internal.control(control, 'menu', nil, menu_init)
    ugui.internal.control_data[control.uid].menu_style_control = control
    return result.primary, result.meta
end
