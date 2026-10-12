--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ColorPicker : UguiControl
---@field public color UguiRGBAF The current color and initial selection.
---@field public shape "square"|"circle"? The picker shape. Defaults to "square".
---@field public band_position "right"|"top"|"left"|"bottom"|"none"? Where the hue/value band is placed. Defaults to "right".
---@field public colorpicker_hue_colors? any Style mixin override.
---@field public colorpicker_marker_border? any Style mixin override.
---@field public colorpicker_marker_fill? any Style mixin override.
---@field public colorpicker_outline? any Style mixin override.
---@field public colorpicker_disabled_outline? any Style mixin override.
---@field public colorpicker_white? any Style mixin override.
---@field public colorpicker_transparent_white? any Style mixin override.
---@field public colorpicker_black? any Style mixin override.
---@field public colorpicker_transparent_black? any Style mixin override.
---A color picker with either a square saturation/value field and hue band, or a circular hue/saturation picker with a value band.

ugui.colorpicker_mixin = {
    colorpicker_hue_colors = {'#FF0000', '#FFFF00', '#00FF00', '#00FFFF', '#0000FF', '#FF00FF', '#FF0000'},
    colorpicker_marker_border = '#000000',
    colorpicker_marker_fill = '#FFFFFFFF',
    colorpicker_outline = '#000000',
    colorpicker_disabled_outline = '#808080',
    colorpicker_white = {r = 1, g = 1, b = 1, a = 1},
    colorpicker_transparent_white = {r = 1, g = 1, b = 1, a = 0},
    colorpicker_black = {r = 0, g = 0, b = 0, a = 1},
    colorpicker_transparent_black = {r = 0, g = 0, b = 0, a = 0},
}

---Gets the number of UID slots reserved by a ColorPicker.
---@return integer
ugui.colorpicker_uids = function()
    return 1
end

local valid_band_positions = {right = true, top = true, left = true, bottom = true, none = true}
local valid_shapes = {square = true, circle = true}

---@param rectangle UguiRect
---@param band_position string
---@return UguiRect picker
---@return UguiRect band
local function colorpicker_get_geometry(rectangle, band_position)
    local shortest_side = math.min(rectangle.width, rectangle.height)
    if band_position == 'none' then
        local x = rectangle.x + (rectangle.width - shortest_side) / 2
        local y = rectangle.y + (rectangle.height - shortest_side) / 2
        return {x = x, y = y, width = shortest_side, height = shortest_side},
            {x = x + shortest_side / 2, y = y + shortest_side / 2, width = 0, height = 0}
    end

    local band_thickness = math.min(16, shortest_side * 0.12)
    local gap = math.min(4, shortest_side * 0.04)
    local picker_side
    local picker
    local band

    if band_position == 'left' or band_position == 'right' then
        picker_side = math.max(0, math.min(rectangle.height, rectangle.width - band_thickness - gap))
        local y = rectangle.y + (rectangle.height - picker_side) / 2
        if band_position == 'left' then
            band = {x = rectangle.x, y = y, width = band_thickness, height = picker_side}
            picker = {x = rectangle.x + band_thickness + gap, y = y, width = picker_side, height = picker_side}
        else
            picker = {x = rectangle.x, y = y, width = picker_side, height = picker_side}
            band = {x = rectangle.x + picker_side + gap, y = y, width = band_thickness, height = picker_side}
        end
    else
        picker_side = math.max(0, math.min(rectangle.width, rectangle.height - band_thickness - gap))
        local x = rectangle.x + (rectangle.width - picker_side) / 2
        if band_position == 'top' then
            band = {x = x, y = rectangle.y, width = picker_side, height = band_thickness}
            picker = {x = x, y = rectangle.y + band_thickness + gap, width = picker_side, height = picker_side}
        else
            picker = {x = x, y = rectangle.y, width = picker_side, height = picker_side}
            band = {x = x, y = rectangle.y + picker_side + gap, width = picker_side, height = band_thickness}
        end
    end

    return picker, band
end

---@param control ColorPicker
---@param point UguiVector2
---@return boolean
local function colorpicker_hittest(control, point)
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect
    if (control.shape or 'square') ~= 'circle' then
        return ugui.internal.point_in_rect(point, rectangle)
    end

    local circle, band = colorpicker_get_geometry(rectangle, control.band_position or 'right')
    return ugui.internal.point_in_circle(point, circle) or
        (band.width > 0 and band.height > 0 and ugui.internal.point_in_rect(point, band))
end

---@param control ColorPicker
---@param data any
---@return ControlReturnValue
local function colorpicker_get_return_value(control, data)
    local input_color = control.color
    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(input_color)
    local color = ugui.internal.copy_color(input_color)
    local shape = control.shape or 'square'
    local band_position = control.band_position or 'right'
    local data = ugui.internal.control_data[control.uid]
    local square, band = colorpicker_get_geometry(data.render_rect, band_position)

    local selection_changed = false
    if ugui.internal.clicked_control == control.uid then
        local mouse_down_position = ugui.internal.mouse_down_position
        if shape == 'circle' then
            if square.width > 0 and ugui.internal.point_in_circle(mouse_down_position, square) then
                data.drag_mode = 'circle'
            elseif band.width > 0 and ugui.internal.point_in_rect(mouse_down_position, band) then
                data.drag_mode = 'value'
            else
                data.drag_mode = nil
            end
        elseif square.width > 0 and ugui.internal.point_in_rect(mouse_down_position, square) then
            data.drag_mode = 'square'
        elseif band.width > 0 and ugui.internal.point_in_rect(mouse_down_position, band) then
            data.drag_mode = 'band'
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
        elseif shape == 'circle' and data.drag_mode == 'value' and band.width > 0 then
            local new_value
            if band_position == 'left' or band_position == 'right' then
                new_value = 1 - (mouse_position.y - band.y) / band.height
            else
                new_value = (mouse_position.x - band.x) / band.width
            end
            new_value = ugui.internal.clamp(new_value, 0, 1)
            selection_changed = new_value ~= value
            value = new_value
        elseif data.drag_mode == 'square' and square.width > 0 then
            local new_saturation = ugui.internal.clamp((mouse_position.x - square.x) / square.width, 0, 1)
            local new_value = 1 - ugui.internal.clamp((mouse_position.y - square.y) / square.height, 0, 1)
            selection_changed = new_saturation ~= saturation or new_value ~= value
            saturation = new_saturation
            value = new_value
        elseif shape == 'square' and data.drag_mode == 'band' and band.width > 0 then
            local new_hue
            if band_position == 'left' or band_position == 'right' then
                new_hue = (mouse_position.y - band.y) / band.height
            else
                new_hue = (mouse_position.x - band.x) / band.width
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
        ugui.internal.point_in_circle(mouse_position, square))
    local band_is_active = band.width > 0 and band.height > 0 and (
        ugui.internal.mouse_captured_control == control.uid and
        (data.drag_mode == 'band' or data.drag_mode == 'value') or
        ugui.internal.mouse_captured_control ~= control.uid and ugui.internal.hovered_control == control.uid and
        ugui.internal.point_in_rect(mouse_position, band))

    if ugui.internal.keyboard_captured_control == control.uid then
        for i = 1, #ugui.internal.environment.key_events do
            local event = ugui.internal.environment.key_events[i]
            if event.keycode2 and event.pressed then
                local nudge = 0.01
                if shape == 'circle' then
                    if band_is_active then
                        local new_value = value
                        if band_position == 'left' or band_position == 'right' then
                            if event.keycode2 == Mupen.keycode.SDLK_UP then
                                new_value = value + nudge
                            elseif event.keycode2 == Mupen.keycode.SDLK_DOWN then
                                new_value = value - nudge
                            end
                        else
                            if event.keycode2 == Mupen.keycode.SDLK_LEFT then
                                new_value = value - nudge
                            elseif event.keycode2 == Mupen.keycode.SDLK_RIGHT then
                                new_value = value + nudge
                            end
                        end
                        new_value = ugui.internal.clamp(new_value, 0, 1)
                        selection_changed = selection_changed or new_value ~= value
                        value = new_value
                    elseif circle_is_active then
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
                elseif band_is_active then
                    local new_hue = hue
                    if band_position == 'left' or band_position == 'right' then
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

    if ugui.internal.hovered_control == control.uid and control._enabled then
        local scroll_delta = ugui.internal.environment._scroll_delta.y
        if scroll_delta ~= 0 then
            local nudge = scroll_delta * 0.01
            if band_is_active then
                if shape == 'circle' then
                    local new_value = ugui.internal.clamp(value + nudge, 0, 1)
                    selection_changed = selection_changed or new_value ~= value
                    value = new_value
                else
                    local new_hue = ugui.internal.clamp(hue - nudge, 0, 1)
                    selection_changed = selection_changed or new_hue ~= hue
                    hue = new_hue
                end
            elseif shape == 'circle' then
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

---Provides custom drawing for ColorPicker.
---@param control ColorPicker
ugui.colorpicker_draw = function(control)
    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(control.color)
    local shape = control.shape or 'square'
    local band_position = control.band_position or 'right'
    local data = ugui.internal.control_data[control.uid]
    local square, band = colorpicker_get_geometry(data.render_rect, band_position)

    local p = ugui.internal.painter
    if shape == 'circle' then
        local painter_rect = ugui.internal.rect_to_painter_rect(square)
        local center_x = square.x + square.width / 2
        local center_y = square.y + square.height / 2
        local radius = square.width / 2
        if square.width > 0 and square.height > 0 then
            local image_width = 256
            local image_height = 256
            local image = ugui.internal.colorpicker_circle_image
            if not image then
                image = painter.new_image(image_width, image_height)
                image:paint(function(wheel_painter)
                    local wheel_center_x = image_width / 2
                    local wheel_center_y = image_height / 2
                    local wheel_radius = image_width / 2
                    local segment_count = 120
                    local angle_step = 2 * math.pi / segment_count
                    local overlap = angle_step / 2

                    for i = 0, segment_count - 1 do
                        local angle_start = i * angle_step - overlap
                        local angle_end = (i + 1) * angle_step + overlap
                        wheel_painter:begin_path()
                        wheel_painter:move_to(wheel_center_x, wheel_center_y)
                        wheel_painter:arc(wheel_center_x, wheel_center_y, wheel_radius,
                            angle_start, angle_end)
                        wheel_painter:close_path()
                        wheel_painter:fill(ugui.internal.rgbaf_to_painter_color(
                            ugui.internal.hsv_to_rgbaf((i + 0.5) / segment_count, 1, 1)))
                    end

                    wheel_painter:begin_path()
                    wheel_painter:rect({x = 0, y = 0, w = image_width, h = image_height})
                    wheel_painter:fill({
                        type = 'radial_gradient',
                        center_x = wheel_center_x,
                        center_y = wheel_center_y,
                        radius_x = wheel_radius,
                        radius_y = wheel_radius,
                        stops = {
                            {offset = 0, color = control.colorpicker_white},
                            {offset = 1, color = control.colorpicker_transparent_white},
                        },
                    })
                end)
                ugui.internal.colorpicker_circle_image = image
            end

            p:image(image, painter_rect, {
                sampling = 'linear',
                tint = {r = value, g = value, b = value, a = 1},
            })
        end

        if band.width > 0 and band.height > 0 then
            local band_is_horizontal = band_position == 'top' or band_position == 'bottom'
            local band_painter_rect = ugui.internal.rect_to_painter_rect(band)
            local value_color = ugui.internal.rgbaf_to_painter_color(ugui.internal.hsv_to_rgbaf(hue, saturation, 1))
            local dark_color = control.colorpicker_black
            p:begin_path()
            p:rect(band_painter_rect)
            p:fill({
                type = 'linear_gradient',
                x0 = band_is_horizontal and band.x or band.x + band.width / 2,
                y0 = band_is_horizontal and band.y + band.height / 2 or band.y,
                x1 = band_is_horizontal and band.x + band.width or band.x + band.width / 2,
                y1 = band_is_horizontal and band.y + band.height / 2 or band.y + band.height,
                stops = band_is_horizontal
                    and {{offset = 0, color = dark_color}, {offset = 1, color = value_color}}
                    or {{offset = 0, color = value_color}, {offset = 1, color = dark_color}},
            })

            local value_marker = band_is_horizontal
                and band.x + value * band.width
                or band.y + (1 - value) * band.height
            p:save()
            p:clip(band_painter_rect)
            p:begin_path()
            if band_is_horizontal then
                p:line(value_marker, band.y, value_marker, band.y + band.height)
            else
                p:line(band.x, value_marker, band.x + band.width, value_marker)
            end
            p:stroke(control.colorpicker_marker_border, {width = 3})
            p:stroke(control.colorpicker_marker_fill, {width = 1})
            p:restore()
            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke(control.colorpicker_outline, {width = 1})
        end

        local marker_x = center_x + math.cos(hue * 2 * math.pi) * saturation * radius
        local marker_y = center_y + math.sin(hue * 2 * math.pi) * saturation * radius
        p:save()
        p:clip(painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke(control.colorpicker_marker_border, {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke(control.colorpicker_marker_fill, {width = 1})
        p:restore()

        p:begin_path()
        p:circle(painter_rect)
        p:stroke(control.is_enabled == false and control.colorpicker_disabled_outline or
            control.colorpicker_outline, {width = 1})
    else
        local square_painter_rect = ugui.internal.rect_to_painter_rect(square)

        if band.width > 0 and band.height > 0 then
            local band_painter_rect = ugui.internal.rect_to_painter_rect(band)
            local band_is_horizontal = band_position == 'top' or band_position == 'bottom'

            p:begin_path()
            p:rect(band_painter_rect)
            p:fill({
                type = 'linear_gradient',
                x0 = band_is_horizontal and band.x or band.x + band.width / 2,
                y0 = band_is_horizontal and band.y + band.height / 2 or band.y,
                x1 = band_is_horizontal and band.x + band.width or band.x + band.width / 2,
                y1 = band_is_horizontal and band.y + band.height / 2 or band.y + band.height,
                stops = {
                    {offset = 0, color = control.colorpicker_hue_colors[1]},
                    {offset = 1 / 6, color = control.colorpicker_hue_colors[2]},
                    {offset = 2 / 6, color = control.colorpicker_hue_colors[3]},
                    {offset = 3 / 6, color = control.colorpicker_hue_colors[4]},
                    {offset = 4 / 6, color = control.colorpicker_hue_colors[5]},
                    {offset = 5 / 6, color = control.colorpicker_hue_colors[6]},
                    {offset = 1, color = control.colorpicker_hue_colors[7]},
                },
            })

            local hue_marker = band_is_horizontal
                and band.x + hue * band.width
                or band.y + hue * band.height
            p:save()
            p:clip(band_painter_rect)
            p:begin_path()
            if band_is_horizontal then
                p:line(hue_marker, band.y, hue_marker, band.y + band.height)
            else
                p:line(band.x, hue_marker, band.x + band.width, hue_marker)
            end
            p:stroke(control.colorpicker_marker_border, {width = 3})
            p:begin_path()
            if band_is_horizontal then
                p:line(hue_marker, band.y, hue_marker, band.y + band.height)
            else
                p:line(band.x, hue_marker, band.x + band.width, hue_marker)
            end
            p:stroke(control.colorpicker_marker_fill, {width = 1})
            p:restore()

            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke(control.colorpicker_outline, {width = 1})
        end

        p:begin_path()
        p:rect(square_painter_rect)
        p:fill(ugui.internal.rgbaf_to_painter_color(ugui.internal.hsv_to_rgbaf(hue, 1, 1)))

        p:begin_path()
        p:rect(square_painter_rect)
        p:fill({
            type = 'linear_gradient',
            x0 = square.x,
            y0 = square.y,
            x1 = square.x + square.width,
            y1 = square.y,
            stops = {
                {offset = 0, color = control.colorpicker_white},
                {offset = 1, color = control.colorpicker_transparent_white},
            },
        })

        p:begin_path()
        p:rect(square_painter_rect)
        p:fill({
            type = 'linear_gradient',
            x0 = square.x,
            y0 = square.y,
            x1 = square.x,
            y1 = square.y + square.height,
            stops = {
                {offset = 0, color = control.colorpicker_transparent_black},
                {offset = 1, color = control.colorpicker_black},
            },
        })

        local marker_x = square.x + saturation * square.width
        local marker_y = square.y + (1 - value) * square.height
        p:save()
        p:clip(square_painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke(control.colorpicker_marker_border, {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke(control.colorpicker_marker_fill, {width = 1})
        p:restore()

        p:begin_path()
        p:rect(square_painter_rect)
        p:stroke(control.is_enabled == false and control.colorpicker_disabled_outline or
            control.colorpicker_outline, {width = 1})
    end
end

---Places a ColorPicker.
---@param control ColorPicker The control table.
---@param fn fun()? A callback whose placed controls become children of the color picker.
---@return UguiRGBAF, Meta The selected color and its change metadata.
ugui.colorpicker = function(control, fn)
    ugui.internal.assert(type(control.color) == 'table', 'expected color to be table')
    ugui.internal.assert(type(control.color.r) == 'number', 'expected color.r to be a number')
    ugui.internal.assert(type(control.color.g) == 'number', 'expected color.g to be a number')
    ugui.internal.assert(type(control.color.b) == 'number', 'expected color.b to be a number')
    ugui.internal.assert(control.color.a == nil or type(control.color.a) == 'number',
        'expected color.a to be nil or a number')
    ugui.internal.assert(control.shape == nil or
        (type(control.shape) == 'string' and valid_shapes[control.shape]),
        'expected shape to be nil, square, or circle')
    ugui.internal.assert(control.band_position == nil or
        (type(control.band_position) == 'string' and valid_band_positions[control.band_position]),
        'expected band_position to be nil, right, top, left, bottom, or none')

    control = ugui.internal.deep_merge(ugui.colorpicker_mixin, control)
    control.hittest = control.hittest or colorpicker_hittest
    control.draw = control.draw or ugui.colorpicker_draw
    control.get_return_value = control.get_return_value or colorpicker_get_return_value
    local result = ugui.internal.control(control, 'colorpicker', fn)
    return result.primary, result.meta
end
