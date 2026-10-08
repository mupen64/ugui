--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ColorPicker : UguiControl
---@field public color UguiRGBAF The current color and initial selection.
---@field public shape "square"|"circle"? The picker shape. Defaults to "square".
---@field public hue_bar_position "right"|"top"|"left"|"bottom"? Where the hue band is placed in square mode. Defaults to "right".
---A color picker with either a square saturation/value field and hue band, or a circular hue/saturation picker.

---Gets the number of UID slots reserved by a ColorPicker.
---@return integer
ugui.colorpicker_uids = function()
    return 1
end

local valid_hue_bar_positions = {right = true, top = true, left = true, bottom = true}
local valid_shapes = {square = true, circle = true}

---@param point UguiVector2
---@param circle UguiRect
---@return boolean
local function point_in_circle(point, circle)
    local radius = circle.width / 2
    local dx = point.x - (circle.x + radius)
    local dy = point.y - (circle.y + radius)
    return dx * dx + dy * dy <= radius * radius
end

---@param rectangle UguiRect
---@param shape string
---@param hue_bar_position string
---@return UguiRect square
---@return UguiRect hue_bar
local function get_picker_geometry(rectangle, shape, hue_bar_position)
    local shortest_side = math.min(rectangle.width, rectangle.height)
    if shape == 'circle' then
        local x = rectangle.x + (rectangle.width - shortest_side) / 2
        local y = rectangle.y + (rectangle.height - shortest_side) / 2
        return {x = x, y = y, width = shortest_side, height = shortest_side},
            {x = x + shortest_side / 2, y = y + shortest_side / 2, width = 0, height = 0}
    end
    local hue_bar_thickness = math.min(16, shortest_side * 0.12)
    local gap = math.min(4, shortest_side * 0.04)
    local square_side
    local square
    local hue_bar

    if hue_bar_position == 'left' or hue_bar_position == 'right' then
        square_side = math.max(0, math.min(rectangle.height, rectangle.width - hue_bar_thickness - gap))
        local y = rectangle.y + (rectangle.height - square_side) / 2
        if hue_bar_position == 'left' then
            hue_bar = {x = rectangle.x, y = y, width = hue_bar_thickness, height = square_side}
            square = {x = rectangle.x + hue_bar_thickness + gap, y = y, width = square_side, height = square_side}
        else
            square = {x = rectangle.x, y = y, width = square_side, height = square_side}
            hue_bar = {x = rectangle.x + square_side + gap, y = y, width = hue_bar_thickness, height = square_side}
        end
    else
        square_side = math.max(0, math.min(rectangle.width, rectangle.height - hue_bar_thickness - gap))
        local x = rectangle.x + (rectangle.width - square_side) / 2
        if hue_bar_position == 'top' then
            hue_bar = {x = x, y = rectangle.y, width = square_side, height = hue_bar_thickness}
            square = {x = x, y = rectangle.y + hue_bar_thickness + gap, width = square_side, height = square_side}
        else
            square = {x = x, y = rectangle.y, width = square_side, height = square_side}
            hue_bar = {x = x, y = rectangle.y + square_side + gap, width = square_side, height = hue_bar_thickness}
        end
    end

    return square, hue_bar
end

---@param control ColorPicker
---@param point UguiVector2
---@return boolean
local function colorpicker_hittest(control, point)
    local rectangle = control.render_rect
    if (control.shape or 'square') ~= 'circle' then
        return ugui.internal.point_in_rect(point, rectangle)
    end

    local circle = get_picker_geometry(rectangle, 'circle', control.hue_bar_position or 'right')
    return point_in_circle(point, circle)
end

---@param control ColorPicker
---@param data any
---@return ControlReturnValue
local function colorpicker_get_return_value(control, data)
    local input_color = control.color
    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(input_color)
    local color = ugui.internal.copy_color(input_color)
    local shape = control.shape or 'square'
    local hue_bar_position = control.hue_bar_position or 'right'
    local square, hue_bar = get_picker_geometry(control.render_rect, shape, hue_bar_position)

    local selection_changed = false
    if ugui.internal.clicked_control == control.uid then
        local mouse_down_position = ugui.internal.mouse_down_position
        if shape == 'circle' then
            data.drag_mode = square.width > 0 and point_in_circle(mouse_down_position, square) and 'circle' or nil
        elseif square.width > 0 and ugui.internal.point_in_rect(mouse_down_position, square) then
            data.drag_mode = 'square'
        elseif hue_bar.width > 0 and ugui.internal.point_in_rect(mouse_down_position, hue_bar) then
            data.drag_mode = 'hue'
        else
            data.drag_mode = nil
        end
    end

    if ugui.internal.mouse_captured_control == control.uid then
        local mouse_position = ugui.internal.environment.mouse_position
        if data.drag_mode == 'circle' and square.width > 0 then
            local center_x = square.x + square.width / 2
            local center_y = square.y + square.height / 2
            local dx = mouse_position.x - center_x
            local dy = mouse_position.y - center_y
            local distance = math.sqrt(dx * dx + dy * dy)
            local new_saturation = ugui.internal.clamp(distance / (square.width / 2), 0, 1)
            local new_hue = distance == 0 and hue or (math.atan(dy, dx) / (2 * math.pi)) % 1
            selection_changed = new_saturation ~= saturation or new_hue ~= hue
            saturation = new_saturation
            hue = new_hue
        elseif data.drag_mode == 'square' and square.width > 0 then
            local new_saturation = ugui.internal.clamp((mouse_position.x - square.x) / square.width, 0, 1)
            local new_value = 1 - ugui.internal.clamp((mouse_position.y - square.y) / square.height, 0, 1)
            selection_changed = new_saturation ~= saturation or new_value ~= value
            saturation = new_saturation
            value = new_value
        elseif data.drag_mode == 'hue' and hue_bar.width > 0 then
            local new_hue
            if hue_bar_position == 'left' or hue_bar_position == 'right' then
                new_hue = (mouse_position.y - hue_bar.y) / hue_bar.height
            else
                new_hue = (mouse_position.x - hue_bar.x) / hue_bar.width
            end
            new_hue = ugui.internal.clamp(new_hue, 0, 1)
            selection_changed = new_hue ~= hue
            hue = new_hue
        end
    else
        data.drag_mode = nil
    end

    local mouse_position = ugui.internal.environment.mouse_position
    local circle_is_active = shape == 'circle' and (
        ugui.internal.mouse_captured_control == control.uid and data.drag_mode == 'circle' or
        ugui.internal.mouse_captured_control ~= control.uid and ugui.internal.hovered_control == control.uid and
        point_in_circle(mouse_position, square))
    local hue_is_active = shape == 'square' and (
        ugui.internal.mouse_captured_control == control.uid and data.drag_mode == 'hue' or
        ugui.internal.mouse_captured_control ~= control.uid and ugui.internal.hovered_control == control.uid and
        ugui.internal.point_in_rect(mouse_position, hue_bar))

    if ugui.internal.keyboard_captured_control == control.uid then
        for i = 1, #ugui.internal.environment.key_events do
            local event = ugui.internal.environment.key_events[i]
            if event.keycode2 and event.pressed then
                local nudge = 0.01
                if shape == 'circle' then
                    if circle_is_active then
                        local new_hue = hue
                        local new_saturation = saturation
                        if event.keycode2 == Mupen.keycode.SDLK_LEFT then
                            new_hue = hue - nudge
                        elseif event.keycode2 == Mupen.keycode.SDLK_RIGHT then
                            new_hue = hue + nudge
                        elseif event.keycode2 == Mupen.keycode.SDLK_UP then
                            new_saturation = saturation - nudge
                        elseif event.keycode2 == Mupen.keycode.SDLK_DOWN then
                            new_saturation = saturation + nudge
                        end
                        new_hue = ugui.internal.clamp(new_hue, 0, 1)
                        new_saturation = ugui.internal.clamp(new_saturation, 0, 1)
                        selection_changed = selection_changed or new_hue ~= hue or new_saturation ~= saturation
                        hue = new_hue
                        saturation = new_saturation
                    end
                elseif hue_is_active then
                    local new_hue = hue
                    if hue_bar_position == 'left' or hue_bar_position == 'right' then
                        if event.keycode2 == Mupen.keycode.SDLK_UP then
                            new_hue = hue - nudge
                        elseif event.keycode2 == Mupen.keycode.SDLK_DOWN then
                            new_hue = hue + nudge
                        end
                    else
                        if event.keycode2 == Mupen.keycode.SDLK_LEFT then
                            new_hue = hue - nudge
                        elseif event.keycode2 == Mupen.keycode.SDLK_RIGHT then
                            new_hue = hue + nudge
                        end
                    end
                    new_hue = ugui.internal.clamp(new_hue, 0, 1)
                    selection_changed = selection_changed or new_hue ~= hue
                    hue = new_hue
                else
                    local new_saturation = saturation
                    local new_value = value

                    if event.keycode2 == Mupen.keycode.SDLK_LEFT then
                        new_saturation = saturation - nudge
                    elseif event.keycode2 == Mupen.keycode.SDLK_RIGHT then
                        new_saturation = saturation + nudge
                    elseif event.keycode2 == Mupen.keycode.SDLK_UP then
                        new_value = value + nudge
                    elseif event.keycode2 == Mupen.keycode.SDLK_DOWN then
                        new_value = value - nudge
                    end

                    new_saturation = ugui.internal.clamp(new_saturation, 0, 1)
                    new_value = ugui.internal.clamp(new_value, 0, 1)
                    selection_changed = selection_changed or new_saturation ~= saturation or new_value ~= value
                    saturation = new_saturation
                    value = new_value
                end
            end
        end
    end

    if ugui.internal.hovered_control == control.uid and ugui.internal.is_control_enabled(control) then
        local scroll_delta = ugui.internal.environment._scroll_delta.y
        if scroll_delta ~= 0 then
            local nudge = scroll_delta * 0.01
            if shape == 'circle' then
                if circle_is_active then
                    if ugui.internal.environment.shift then
                        local new_hue = ugui.internal.clamp(hue - nudge, 0, 1)
                        selection_changed = selection_changed or new_hue ~= hue
                        hue = new_hue
                    else
                        local new_saturation = ugui.internal.clamp(saturation + nudge, 0, 1)
                        selection_changed = selection_changed or new_saturation ~= saturation
                        saturation = new_saturation
                    end
                end
            elseif hue_is_active then
                local new_hue = ugui.internal.clamp(hue - nudge, 0, 1)
                selection_changed = selection_changed or new_hue ~= hue
                hue = new_hue
            elseif ugui.internal.environment.shift then
                local new_saturation = ugui.internal.clamp(saturation + nudge, 0, 1)
                selection_changed = selection_changed or new_saturation ~= saturation
                saturation = new_saturation
            else
                local new_value = ugui.internal.clamp(value + nudge, 0, 1)
                selection_changed = selection_changed or new_value ~= value
                value = new_value
            end
        end
    end

    if selection_changed then
        color = ugui.internal.hsv_to_rgbaf(hue, saturation, value)
        color.a = input_color.a or 1
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        input_color.r ~= color.r or input_color.g ~= color.g or input_color.b ~= color.b or
        (input_color.a or 1) ~= color.a)

    return {
        primary = color,
        meta = {signal_change = data.signal_change},
    }
end

local colorpicker_draw = function(control)
    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(control.color)
    local shape = control.shape or 'square'
    local hue_bar_position = control.hue_bar_position or 'right'
    local square, hue_bar = get_picker_geometry(control.render_rect, shape, hue_bar_position)

    if shape == 'circle' then
        ugui.standard_styler.draw_colorpicker_circle(control, square, hue, saturation, value)
    else
        ugui.standard_styler.draw_colorpicker(control, square, hue_bar, hue,
            ugui.internal.hsv_to_rgbaf(hue, 1, 1), saturation, value, hue_bar_position)
    end
end

---Places a ColorPicker.
---@param control ColorPicker The control table.
---@param fn fun()? A callback whose placed controls become children of the color picker.
---@return UguiRGBAF, Meta The selected color and its change metadata.
ugui.colorpicker = function(control, fn)
    ugui.internal.assert(type(control.color) == 'table', 'expected color to be table')
    ugui.internal.assert(type(control.color.r) == 'number' and control.color.r >= 0 and control.color.r <= 1,
        'expected color.r to be a number in the range 0-1')
    ugui.internal.assert(type(control.color.g) == 'number' and control.color.g >= 0 and control.color.g <= 1,
        'expected color.g to be a number in the range 0-1')
    ugui.internal.assert(type(control.color.b) == 'number' and control.color.b >= 0 and control.color.b <= 1,
        'expected color.b to be a number in the range 0-1')
    ugui.internal.assert(control.color.a == nil or
        (type(control.color.a) == 'number' and control.color.a >= 0 and control.color.a <= 1),
        'expected color.a to be nil or a number in the range 0-1')
    ugui.internal.assert(control.shape == nil or
        (type(control.shape) == 'string' and valid_shapes[control.shape]),
        'expected shape to be nil, square, or circle')
    ugui.internal.assert(control.hue_bar_position == nil or
        (type(control.hue_bar_position) == 'string' and valid_hue_bar_positions[control.hue_bar_position]),
        'expected hue_bar_position to be nil, right, top, left, or bottom')

    control.hittest = control.hittest or colorpicker_hittest
    control.draw = control.draw or colorpicker_draw
    control.get_return_value = control.get_return_value or colorpicker_get_return_value
    local result = ugui.internal.control(control, 'colorpicker', fn)
    return result.primary, result.meta
end
