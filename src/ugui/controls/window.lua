--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@alias UguiWindowTitlebarPosition "top"|"left"|"right"|"bottom"
local window_titlebar_positions = {top = true, left = true, right = true, bottom = true}
ugui.internal.register_validator('UguiWindowTitlebarPosition', function(o)
    ugui.internal.assert(type(o) == 'string' and window_titlebar_positions[o], 'expected UguiWindowTitlebarPosition')
end)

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
---@field public window_back_color UguiColorSource? The titlebar background color.
---@field public window_border_color UguiColorSource? The titlebar border and grip color.
---@field public window_text_color UguiColorSource? The titlebar text color.
---@field public window_button_base UguiControlProps? Base properties for titlebar buttons.
---A window that hosts content in its slot.

ugui.internal.register_validator('UguiWindow', function(control)
    ugui.internal.validate_many({
        {'string', control.title},
        {'non-negative number?', control.titlebar_size},
        {'non-negative number?', control.resize_grip_size},
        {'UguiWindowTitlebarPosition?', control.titlebar_position},
        {'boolean?', control.draggable},
        {'boolean?', control.resizable},
        {'boolean?', control.minimizable},
        {'boolean?', control.maximizable},
        {'boolean?', control.closable},
        {'function?', control._window_callback},
        {'UguiColorSource', control.window_back_color},
        {'UguiColorSource', control.window_border_color},
        {'UguiColorSource', control.window_text_color},
        {'UguiControlProps', control.window_button_base},
    })

    control.w = ugui._prepare_dimension(control, 'w')
    control.h = ugui._prepare_dimension(control, 'h')
    ugui.internal.validate_many({
        {'number', control.w},
        {'number', control.h},
    })
end)

---@class UguiWindowResult
---@field public new_position Vector2? The window's new position if it was moved.
---@field public new_size Vector2? The window's new size if it was resized.
---@field public minimized boolean? Whether the minimize button was pressed.
---@field public maximized boolean? Whether the maximize button was pressed.
---@field public closed boolean? Whether the close button was pressed.

local function window_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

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


local function window_draw_resize_handle(control)
    local data = ugui.internal.control_data[control.uid]
    ugui.draw_icon(
        data.render_rect,
        ugui.internal.get_inherited_prop_value(control, 'window_border_color'),
        'diagonal_grip_bottom_right')
end

---Gets the number of UID slots reserved by a Window.
---@return integer
function ugui.window_uids()
    return window_uids.total
end

---Provides custom drawing for Window.
---@param control UguiWindow
---@param data UguiControlData
function ugui.window_draw(control, data)
    local titlebar = assert(ugui.internal.find_node(control.uid + window_uids.titlebar_panel))
    local title = assert(ugui.internal.find_node(control.uid + window_uids.title))
    titlebar.control.fill = control.window_back_color
    titlebar.control.stroke = control.window_border_color
    title.control.text_color = control.window_text_color
    if control.draggable ~= false then
        local grip = assert(ugui.internal.find_node(control.uid + window_uids.drag_grip))
        grip.control.text_color = control.window_border_color
    end
end

ugui.window_base = {
    window_back_color = '#E1E1E1',
    window_border_color = '#ADADAD',
    window_text_color = '#000000',
    states = {
        [ugui.visual_states.hovered] = {
            window_back_color = '#E5F1FB',
            window_border_color = '#0078D7',
        },
        [ugui.visual_states.active] = {
            window_back_color = '#CCE4F7',
            window_border_color = '#005499',
        },
        [ugui.visual_states.disabled] = {
            window_back_color = '#CCCCCC',
            window_border_color = '#BFBFBF',
            window_text_color = '#A0A0A0',
        },
    },
    window_button_base = ugui.button_base,
    draw = ugui.window_draw,
}

---Places a Window.
---@param control UguiWindow The control table.
---@param fn fun()? A callback whose placed controls become children of the window's content slot.
---@return UguiWindowResult, Meta # The window result.
function ugui.window(control, fn)
    control = ugui.internal.deep_merge(ugui.window_base, control)
    control._window_callback = fn
    ugui.internal.validate('UguiWindow', control)
    control._window_callback = nil
    local window_width = control.w
    local window_height = control.h
    ---@cast window_width number
    ---@cast window_height number

    local titlebar_size = control.titlebar_size or 24
    local titlebar_position = control.titlebar_position or 'top'

    local resize_grip_size = control.resize_grip_size or 8
    local rectangle = {x = control.x, y = control.y, width = window_width, height = window_height}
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
        local is_enabled = ugui.internal.control_data[control.uid].ugui_enabled
        ugui.panel({
            uid = control.uid + window_uids.titlebar_panel,
            x = titlebar_rectangle.x,
            y = titlebar_rectangle.y,
            w = titlebar_rectangle.width,
            h = titlebar_rectangle.height,
            stroke_style = {width = 1},
            hittestable = control.draggable ~= false,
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
                })
                title_start = 26
            end

            local title_length = math.max(0,
                (vertical_titlebar and rectangle.height or rectangle.width)
                - (vertical_titlebar and buttons_height or buttons_width)
                - resize_handle_reserve - title_start - 4)
            local title_rectangle = {
                x = vertical_titlebar and (titlebar_size - title_length) / 2 or title_start,
                y = vertical_titlebar and title_start + (title_length - titlebar_size) / 2 or 0,
                width = title_length,
                height = titlebar_size,
            }

            ugui.label({
                uid = control.uid + window_uids.title,
                rotate_z = vertical_titlebar
                    and (titlebar_position == 'left' and -math.pi / 2 or math.pi / 2) or nil,
                x = title_rectangle.x,
                y = title_rectangle.y,
                w = title_rectangle.width,
                h = title_rectangle.height,
                text = control.title,
                fit = true,
            })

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
                local pressed = ugui.button(ugui.internal.deep_merge(control.window_button_base, {
                    uid = control.uid + button.uid,
                    x = button_rectangle.x,
                    y = button_rectangle.y,
                    w = button_rectangle.width,
                    h = button_rectangle.height,
                    text = button.text,
                    is_enabled = is_enabled,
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
        }, fn)

        if control.resizable ~= false then
            ugui.panel({
                uid = control.uid + window_uids.resize_handle,
                x = rectangle.width - resize_handle_size,
                y = rectangle.height - resize_handle_size,
                w = resize_handle_size,
                h = resize_handle_size,
                draw = window_draw_resize_handle,
                hittestable = true,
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
