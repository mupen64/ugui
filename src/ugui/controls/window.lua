--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@alias UguiWindowTitlebarPosition "top"|"left"|"right"|"bottom"

---@class UguiWindow : UguiControl
---@field public title RichText The window's title.
---@field public titlebar_size number? The titlebar height or width. Defaults to 24.
---@field public titlebar_position UguiWindowTitlebarPosition? The titlebar's position. Defaults to `top`.
---@field public resize_grip_size number? The resize grip's size. Defaults to 8.
---@field public draggable boolean? Whether the window can be dragged. Defaults to `true`.
---@field public resizable boolean? Whether the window can be resized. Defaults to `true`.
---@field public minimizable boolean? Whether the window can be minimized. Defaults to `true`.
---@field public maximizable boolean? Whether the window can be maximized. Defaults to `true`.
---@field public closable boolean? Whether the window can be closed. Defaults to `true`.
---@field public window_back_colors? table<integer, UguiColorSource> Per-visual-state titlebar background colors.
---@field public window_border_colors? table<integer, UguiColorSource> Per-visual-state titlebar border colors.
---@field public window_text_colors? table<integer, UguiColorSource> Per-visual-state titlebar text colors.
---@field public window_button_mixin? table Style mixin for titlebar buttons.
---A window that hosts content in its slot.

ugui.window_mixin = {
    window_back_colors = ugui.button_mixin.button_back_colors,
    window_border_colors = ugui.button_mixin.button_border_colors,
    window_text_colors = ugui.button_mixin.button_text_colors,
    window_button_mixin = ugui.button_mixin,
}

---@class UguiWindowResult
---@field public new_position Vector2? The window's new position if it was moved.
---@field public new_size Vector2? The window's new size if it was resized.
---@field public minimized boolean? Whether the minimize button was pressed.
---@field public maximized boolean? Whether the maximize button was pressed.
---@field public closed boolean? Whether the close button was pressed.

local function window_get_uids()
    local n = 1

    local titlebar_panel<const> = n
    n = n + ugui.panel_uids()

    local content_panel<const> = n
    n = n + ugui.panel_uids()

    local title<const> = n
    n = n + ugui.label_uids()

    local minimize_button<const> = n
    n = n + ugui.button_uids()

    local maximize_button<const> = n
    n = n + ugui.button_uids()

    local close_button<const> = n
    n = n + ugui.button_uids()

    local resize_handle<const> = n
    n = n + ugui.panel_uids()

    local drag_grip<const> = n
    n = n + ugui.label_uids()

    return {
        total = n,
        titlebar_panel = titlebar_panel,
        content_panel = content_panel,
        title = title,
        minimize_button = minimize_button,
        maximize_button = maximize_button,
        close_button = close_button,
        resize_handle = resize_handle,
        drag_grip = drag_grip,
    }
end
local window_uids<const> = window_get_uids()

local function window_draw_rotated_title(control, angle)
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect
    local p = ugui.internal.painter
    local text_color = ugui.internal.get_inherited_prop_value(control, 'text_color')
    local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local text_align_x = ugui.internal.get_inherited_prop_value(control, 'text_align_x')
    local text_align_y = ugui.internal.get_inherited_prop_value(control, 'text_align_y')
    local text_wrap = ugui.internal.get_inherited_prop_value(control, 'text_wrap')
    local text_fit = ugui.internal.get_inherited_prop_value(control, 'text_fit')
    local text_clip = ugui.internal.get_inherited_prop_value(control, 'text_clip')
    p:save()
    p:translate(rectangle.x + rectangle.width / 2, rectangle.y + rectangle.height / 2)
    p:rotate(angle)
    ugui.standard_styler.draw_rich_text({
        rectangle = {
            x = -rectangle.height / 2,
            y = -rectangle.width / 2,
            width = rectangle.height,
            height = rectangle.width,
        },
        text = control.text,
        color = text_color,
        plaintext = plaintext,
        font_name = font_name,
        font_size = font_size,
        icon_size = icon_size,
        text_antialiased = text_antialiased,
        align_x = text_align_x or ugui.alignment.start,
        align_y = text_align_y or ugui.alignment.center,
        wrap = text_wrap or false,
        fit = text_fit,
        clip = text_clip ~= false,
    })
    p:restore()
end

local function window_draw_resize_handle(control)
    local data = ugui.internal.control_data[control.uid]
    ugui.standard_styler.draw_icon(
        data.render_rect,
        control.window_border_colors[ugui.visual_states.normal],
        'diagonal_grip_bottom_right')
end

---Gets the number of UID slots reserved by a Window.
---@return integer
ugui.window_uids = function()
    return window_uids.total
end

---Places a Window.
---@param control UguiWindow The control table.
---@param fn fun()? A callback whose placed controls become children of the window's content slot.
---@return UguiWindowResult, Meta # The window result.
ugui.window = function(control, fn)
    ugui.internal.assert(type(control.title) == 'string', 'expected title to be string')
    ugui.internal.assert(type(control.titlebar_size) == 'number' or control.titlebar_size == nil,
        'expected titlebar_size to be number or nil')
    ugui.internal.assert(type(control.resize_grip_size) == 'number' or control.resize_grip_size == nil,
        'expected resize_grip_size to be number or nil')
    ugui.internal.assert(control.titlebar_size == nil or control.titlebar_size >= 0,
        'expected titlebar_size to be non-negative')
    ugui.internal.assert(control.resize_grip_size == nil or control.resize_grip_size >= 0,
        'expected resize_grip_size to be non-negative')
    ugui.internal.assert(type(control.draggable) == 'boolean' or control.draggable == nil,
        'expected draggable to be boolean or nil')
    ugui.internal.assert(type(control.resizable) == 'boolean' or control.resizable == nil,
        'expected resizable to be boolean or nil')
    ugui.internal.assert(type(control.minimizable) == 'boolean' or control.minimizable == nil,
        'expected minimizable to be boolean or nil')
    ugui.internal.assert(type(control.maximizable) == 'boolean' or control.maximizable == nil,
        'expected maximizable to be boolean or nil')
    ugui.internal.assert(type(control.closable) == 'boolean' or control.closable == nil,
        'expected closable to be boolean or nil')

    control = ugui.internal.deep_merge(ugui.window_mixin, control)

    local titlebar_size = control.titlebar_size or 24
    local titlebar_position = control.titlebar_position or 'top'
    ugui.internal.assert(titlebar_position == 'top' or titlebar_position == 'left'
        or titlebar_position == 'right' or titlebar_position == 'bottom',
        'expected titlebar_position to be top, left, right, or bottom')

    local resize_grip_size = control.resize_grip_size or 8
    local rectangle = {x = control.x, y = control.y, width = control.w, height = control.h}
    local vertical_titlebar = titlebar_position == 'left' or titlebar_position == 'right'
    local titlebar_rectangle = {
        x = titlebar_position == 'right' and rectangle.width - titlebar_size or 0,
        y = titlebar_position == 'bottom' and rectangle.height - titlebar_size or 0,
        width = vertical_titlebar and titlebar_size or rectangle.width,
        height = vertical_titlebar and rectangle.height or titlebar_size,
    }
    local content_rectangle = {
        x = titlebar_position == 'left' and titlebar_size or 0,
        y = titlebar_position == 'top' and titlebar_size or 0,
        width = math.max(0, rectangle.width - (vertical_titlebar and titlebar_size or 0)),
        height = math.max(0, rectangle.height - (vertical_titlebar and 0 or titlebar_size)),
    }
    local is_enabled = control._enabled
    local minimized = false
    local maximized = false
    local closed = false
    local titlebar_buttons = {}

    if control.minimizable ~= false then
        titlebar_buttons[#titlebar_buttons + 1] = {
            uid = window_uids.minimize_button,
            text = '[icon:minimize]',
            action = 'minimize',
        }
    end
    if control.maximizable ~= false then
        titlebar_buttons[#titlebar_buttons + 1] = {
            uid = window_uids.maximize_button,
            text = '[icon:maximize]',
            action = 'maximize',
        }
    end
    if control.closable ~= false then
        titlebar_buttons[#titlebar_buttons + 1] = {
            uid = window_uids.close_button,
            text = '[icon:close]',
            action = 'close',
        }
    end

    local button_count = #titlebar_buttons
    local resize_handle_size = control.resizable ~= false
        and math.min(resize_grip_size, math.max(0, rectangle.width), math.max(0, rectangle.height)) or 0
    local resize_handle_reserve = (titlebar_position == 'right' or titlebar_position == 'bottom')
        and resize_handle_size or 0
    local titlebar_length = (vertical_titlebar and rectangle.height or rectangle.width) - resize_handle_reserve
    local button_size = button_count > 0 and math.min(titlebar_size, titlebar_length / button_count) or 0
    local buttons_width = vertical_titlebar and titlebar_size or button_size * button_count
    local buttons_height = vertical_titlebar and button_size * button_count or titlebar_size

    local result = ugui.internal.control(control, 'window', function()
        ugui.panel({
            uid = control.uid + window_uids.titlebar_panel,
            x = titlebar_rectangle.x,
            y = titlebar_rectangle.y,
            w = titlebar_rectangle.width,
            h = titlebar_rectangle.height,
            fill = control.window_back_colors[ugui.visual_states.normal],
            stroke = control.window_border_colors[ugui.visual_states.normal],
            stroke_style = {width = 1},
            hittestable = control.draggable ~= false,
            opacity = control.opacity,
        }, function()
            local title_start = 8
            if control.draggable ~= false then
                local grip_rectangle = vertical_titlebar
                    and {x = 0, y = 6, width = titlebar_size, height = 12}
                    or {x = 6, y = 0, width = 12, height = titlebar_size}
                ugui.label({
                    uid = control.uid + window_uids.drag_grip,
                    x = grip_rectangle.x,
                    y = grip_rectangle.y,
                    w = grip_rectangle.width,
                    h = grip_rectangle.height,
                    text = vertical_titlebar and '[icon:vgrip]' or '[icon:hgrip]',
                    text_color = control.window_border_colors[ugui.visual_states.normal],
                    opacity = control.opacity,
                })
                title_start = 26
            end

            local title_rectangle = vertical_titlebar and {
                x = 0,
                y = title_start,
                width = titlebar_size,
                height = math.max(0,
                    rectangle.height - buttons_height - resize_handle_reserve - title_start - 4),
            } or {
                x = title_start,
                y = 0,
                width = math.max(0,
                    rectangle.width - buttons_width - resize_handle_reserve - title_start - 4),
                height = titlebar_size,
            }
            local title_label = {
                uid = control.uid + window_uids.title,
                x = title_rectangle.x,
                y = title_rectangle.y,
                w = title_rectangle.width,
                h = title_rectangle.height,
                text = control.title,
                text_color = control.window_text_colors[ugui.visual_states.normal],
                opacity = control.opacity,
            }
            if vertical_titlebar then
                title_label.draw = function(title_control)
                    window_draw_rotated_title(title_control,
                        titlebar_position == 'left' and -math.pi / 2 or math.pi / 2)
                end
            end
            ugui.label(title_label)

            for i = 1, button_count do
                local button = titlebar_buttons[i]
                local button_rectangle = vertical_titlebar and {
                    x = 0,
                    y = rectangle.height - resize_handle_reserve - buttons_height + (i - 1) * button_size,
                    width = titlebar_size,
                    height = button_size,
                } or {
                    x = rectangle.width - resize_handle_reserve - buttons_width + (i - 1) * button_size,
                    y = 0,
                    width = button_size,
                    height = titlebar_size,
                }
                local pressed = ugui.button(ugui.internal.deep_merge(control.window_button_mixin, {
                    uid = control.uid + button.uid,
                    x = button_rectangle.x,
                    y = button_rectangle.y,
                    w = button_rectangle.width,
                    h = button_rectangle.height,
                    text = button.text,
                    is_enabled = is_enabled,
                    opacity = control.opacity,
                }))
                if button.action == 'minimize' then
                    minimized = pressed
                elseif button.action == 'maximize' then
                    maximized = pressed
                elseif button.action == 'close' then
                    closed = pressed
                end
            end
        end)

        ugui.panel({
            uid = control.uid + window_uids.content_panel,
            x = content_rectangle.x,
            y = content_rectangle.y,
            w = content_rectangle.width,
            h = content_rectangle.height,
            opacity = control.opacity,
        }, fn)

        if control.resizable ~= false then
            ugui.panel({
                uid = control.uid + window_uids.resize_handle,
                x = rectangle.width - resize_handle_size,
                y = rectangle.height - resize_handle_size,
                w = resize_handle_size,
                h = resize_handle_size,
                window_border_colors = control.window_border_colors,
                draw = window_draw_resize_handle,
                hittestable = true,
                opacity = control.opacity,
            })
        end
    end)

    local data = ugui.internal.control_data[control.uid]
    local dragging = control.draggable ~= false
        and ugui.internal.mouse_captured_control == control.uid + window_uids.titlebar_panel
    local new_position

    if dragging then
        if not data.drag_start_position then
            data.drag_start_position = {x = control.x, y = control.y}
            data.drag_start_mouse_position = {
                x = ugui.internal.mouse_down_position.x,
                y = ugui.internal.mouse_down_position.y,
            }
        end

        local mouse_position = ugui.internal.environment.mouse_position
        local delta_x = mouse_position.x - data.drag_start_mouse_position.x
        local delta_y = mouse_position.y - data.drag_start_mouse_position.y
        if delta_x ~= 0 or delta_y ~= 0 then
            data.drag_moved = true
        end
        if data.drag_moved then
            new_position = {
                x = data.drag_start_position.x + delta_x,
                y = data.drag_start_position.y + delta_y,
            }
        end
    else
        data.drag_start_position = nil
        data.drag_start_mouse_position = nil
        data.drag_moved = nil
    end

    local resizing = control.resizable ~= false
        and ugui.internal.mouse_captured_control == control.uid + window_uids.resize_handle
    local minimum_width = vertical_titlebar and math.max(1, titlebar_size) or 1
    local minimum_height = vertical_titlebar and 1 or math.max(1, titlebar_size)
    local new_size

    if resizing then
        if not data.resize_start_size then
            data.resize_start_size = {x = rectangle.width, y = rectangle.height}
            data.resize_start_mouse_position = {
                x = ugui.internal.mouse_down_position.x,
                y = ugui.internal.mouse_down_position.y,
            }
        end

        local mouse_position = ugui.internal.environment.mouse_position
        local delta_x = mouse_position.x - data.resize_start_mouse_position.x
        local delta_y = mouse_position.y - data.resize_start_mouse_position.y
        if delta_x ~= 0 or delta_y ~= 0 then
            data.resize_moved = true
        end
        if data.resize_moved then
            new_size = {
                x = math.max(minimum_width, data.resize_start_size.x + delta_x),
                y = math.max(minimum_height, data.resize_start_size.y + delta_y),
            }
        end
    else
        data.resize_start_size = nil
        data.resize_start_mouse_position = nil
        data.resize_moved = nil
    end

    return {
        new_position = new_position,
        new_size = new_size,
        minimized = minimized,
        maximized = maximized,
        closed = closed,
    }, result.meta
end
