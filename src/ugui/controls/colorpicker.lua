--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@alias UguiColorPickerShape "square"|"circle"
local colorpicker_shapes = {square = true, circle = true}
ugui.internal.register_validator('UguiColorPickerShape', function(o)
    assert(type(o) == 'string' and colorpicker_shapes[o], 'expected UguiColorPickerShape')
end)

---@alias UguiColorPickerBandPosition "right"|"top"|"left"|"bottom"|"none"
local colorpicker_band_positions = {right = true, top = true, left = true, bottom = true, none = true}
ugui.internal.register_validator('UguiColorPickerBandPosition', function(o)
    assert(type(o) == 'string' and colorpicker_band_positions[o], 'expected UguiColorPickerBandPosition')
end)

---@class ColorPicker : UguiControl
---@field public color UguiRGBAF The current color and initial selection.
---@field public shape UguiColorPickerShape? The picker shape. Defaults to "square".
---@field public band_position UguiColorPickerBandPosition? Where the hue/value band is placed. Defaults to "right".
---@field public colorpicker_marker_border UguiColorSource? The marker's border color.
---@field public colorpicker_marker_fill UguiColorSource? The marker's fill color.
---@field public colorpicker_outline UguiColorSource? The picker's outline color.

ugui.internal.register_validator('ColorPicker', function(control)
    ugui.internal.validate('table', control)
    ugui.internal.validate_many({
        {'UguiRGBAF', control.color},
        {'UguiColorPickerShape?', control.shape},
        {'UguiColorPickerBandPosition?', control.band_position},
        {'UguiColorSource', control.colorpicker_marker_border},
        {'UguiColorSource', control.colorpicker_marker_fill},
        {'UguiColorSource', control.colorpicker_outline},
    })
end)

---A color picker with either a square saturation/value field and hue band, or a circular hue/saturation picker with a value band.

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


---Gets the number of UID slots reserved by a ColorPicker.
---@return integer
function ugui.colorpicker_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---@param control ColorPicker
---@param data UguiControlData
function ugui.colorpicker_logic(control, data)
    if data.event_color_pending then
        data.event_color_pending = nil
    else
        data.primary = ugui.internal.copy_color(control.color)
    end

    if not data.ugui_enabled or ugui.internal.mouse_captured_control ~= control.uid then
        data.drag_mode = nil
    end
    if not data.ugui_enabled then
        data.hover_mode = nil
    end

    local input_color = control.color
    local color = data.primary
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        input_color.r ~= color.r or input_color.g ~= color.g or input_color.b ~= color.b or
        (input_color.a or 1) ~= (color.a or 1))
end

local function colorpicker_event_geometry(control, data)
    return colorpicker_get_geometry({
        x = 0, y = 0, width = data.render_rect.width, height = data.render_rect.height,
    }, control.band_position or 'right')
end

local function colorpicker_event_mode(control, data, position)
    local square, band = colorpicker_event_geometry(control, data)
    local is_circle = control.shape == 'circle'
    if square.width > 0 and square.height > 0 and
        (is_circle and ugui.internal.point_in_circle(position, square) or
            not is_circle and ugui.internal.point_in_rect(position, square)) then
        return is_circle and 'circle' or 'square'
    end
    if band.width > 0 and band.height > 0 and ugui.internal.point_in_rect(position, band) then
        return is_circle and 'value' or 'band'
    end
end

local function colorpicker_set_event_hsv(control, data, hue, saturation, value)
    local color = data.primary or control.color
    local old_hue, old_saturation, old_value = ugui.internal.rgbaf_to_hsv(color)
    if hue == old_hue and saturation == old_saturation and value == old_value then
        return false
    end
    data.primary = ugui.internal.hsv_to_rgbaf(hue, saturation, value)
    data.primary.a = color.a or 1
    data.event_color_pending = true
    return true
end

local function colorpicker_drag(e)
    local control = e.current
    local data = e.current_data
    local square, band = colorpicker_event_geometry(control, data)
    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(data.primary or control.color)
    local position = e.position
    local mode = data.drag_mode
    if mode == 'circle' and square.width > 0 then
        local dx = position.x - (square.x + square.width / 2)
        local dy = position.y - (square.y + square.height / 2)
        local distance = math.sqrt(dx * dx + dy * dy)
        saturation = ugui.internal.clamp(distance / (square.width / 2), 0, 1)
        hue = distance == 0 and hue or (math.atan(dy, dx) / (2 * math.pi)) % 1
    elseif mode == 'square' and square.width > 0 and square.height > 0 then
        saturation = ugui.internal.clamp((position.x - square.x) / square.width, 0, 1)
        value = 1 - ugui.internal.clamp((position.y - square.y) / square.height, 0, 1)
    elseif (mode == 'band' or mode == 'value') and band.width > 0 and band.height > 0 then
        local vertical = control.band_position == nil or control.band_position == 'left' or
            control.band_position == 'right'
        local coordinate = vertical and (position.y - band.y) / band.height or
            (position.x - band.x) / band.width
        if mode == 'value' then
            value = ugui.internal.clamp(vertical and 1 - coordinate or coordinate, 0, 1)
        else
            hue = ugui.internal.clamp(coordinate, 0, 1)
        end
    else
        return
    end
    colorpicker_set_event_hsv(control, data, hue, saturation, value)
    e.handled = true
end

---@param e UguiMouseDownEvent
function ugui.colorpicker_mousedown(e)
    if e.button ~= 0 then return end
    local data = e.current_data
    data.hover_mode = colorpicker_event_mode(e.current, data, e.position)
    data.drag_mode = data.hover_mode
    colorpicker_drag(e)
end

---@param e UguiMouseMoveEvent
function ugui.colorpicker_mousemove(e)
    local data = e.current_data
    data.hover_mode = colorpicker_event_mode(e.current, data, e.position)
    if ugui.internal.mouse_captured_control == e.current.uid then
        colorpicker_drag(e)
    else
        data.drag_mode = nil
    end
end

---@param e UguiMouseUpEvent
function ugui.colorpicker_mouseup(e)
    if e.button ~= 0 then return end
    local data = e.current_data
    colorpicker_drag(e)
    data.drag_mode = nil
    data.hover_mode = colorpicker_event_mode(e.current, data, e.position)
end

---@param e UguiClickEvent
function ugui.colorpicker_click(e)
    if e.button == 0 then e.handled = true end
end

---@param e UguiMouseEnterEvent
function ugui.colorpicker_mouseenter(e)
    e.current_data.hover_mode = colorpicker_event_mode(e.current, e.current_data, e.position)
end

---@param e UguiMouseLeaveEvent
function ugui.colorpicker_mouseleave(e)
    e.current_data.hover_mode = nil
end

local function colorpicker_active_mode(control, data)
    if ugui.internal.mouse_captured_control == control.uid then
        return data.drag_mode
    end
    return data.hover_mode
end

---@param e UguiKeyDownEvent
function ugui.colorpicker_keydown(e)
    local control = e.current
    ---@cast control ColorPicker
    local data = e.current_data
    local mode = colorpicker_active_mode(control, data)
    local key = e.keycode
    local keys = Mupen.keycode
    local horizontal = key == keys.SDLK_LEFT or key == keys.SDLK_RIGHT
    local vertical = key == keys.SDLK_UP or key == keys.SDLK_DOWN
    if not horizontal and not vertical then return end

    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(data.primary or control.color)
    local nudge = (key == keys.SDLK_LEFT or key == keys.SDLK_UP) and -0.01 or 0.01
    if mode == 'band' or mode == 'value' then
        local band_vertical = control.band_position == nil or control.band_position == 'left' or
            control.band_position == 'right'
        if band_vertical ~= vertical then return end
        if mode == 'value' then
            value = ugui.internal.clamp(value + (band_vertical and -nudge or nudge), 0, 1)
        else
            hue = ugui.internal.clamp(hue + nudge, 0, 1)
        end
    elseif control.shape == 'circle' then
        if mode ~= 'circle' then return end
        if horizontal then
            hue = ugui.internal.clamp(hue + nudge, 0, 1)
        else
            saturation = ugui.internal.clamp(saturation + nudge, 0, 1)
        end
    elseif horizontal then
        saturation = ugui.internal.clamp(saturation + nudge, 0, 1)
    else
        value = ugui.internal.clamp(value - nudge, 0, 1)
    end
    colorpicker_set_event_hsv(control, data, hue, saturation, value)
    e.handled = true
end

---@param e UguiWheelEvent
function ugui.colorpicker_wheel(e)
    if e.delta.y == 0 then return end
    local control = e.current
    ---@cast control ColorPicker
    local data = e.current_data
    local mode = ugui.internal.mouse_captured_control == control.uid and data.drag_mode or
        colorpicker_event_mode(control, data, e.position)
    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(data.primary or control.color)
    local nudge = e.delta.y * 0.01
    if mode == 'value' then
        value = ugui.internal.clamp(value + nudge, 0, 1)
    elseif mode == 'band' or (control.shape == 'circle' and mode == 'circle' and e.shift) then
        hue = ugui.internal.clamp(hue - nudge, 0, 1)
    elseif control.shape == 'circle' then
        if mode ~= 'circle' then return end
        saturation = ugui.internal.clamp(saturation + nudge, 0, 1)
    elseif e.shift then
        saturation = ugui.internal.clamp(saturation + nudge, 0, 1)
    else
        value = ugui.internal.clamp(value + nudge, 0, 1)
    end
    if colorpicker_set_event_hsv(control, data, hue, saturation, value) then
        e.handled = true
    end
end

---@type PainterImage?
local colorpicker_circle_image

---@type table<string, PainterImage>
local colorpicker_band_images = {}

---@type PainterImage?
local colorpicker_square_image

---@type PainterImage?
local colorpicker_square_hue_image

local function colorpicker_get_band_image(horizontal, value_band)
    local key = (value_band and 'value_' or 'hue_') .. (horizontal and 'horizontal' or 'vertical')
    local image = colorpicker_band_images[key]
    if not image then
        local width = horizontal and 256 or 1
        local height = horizontal and 1 or 256
        image = painter.new_image(width, height)
        image:paint(function(band_painter)
            local stops
            if value_band then
                local black = {r = 0, g = 0, b = 0, a = 1}
                local white = {r = 1, g = 1, b = 1, a = 1}
                stops = {
                    {offset = 0, color = horizontal and black or white},
                    {offset = 1, color = horizontal and white or black},
                }
            else
                stops = {
                    {offset = 0, color = '#FF0000'},
                    {offset = 1 / 6, color = '#FFFF00'},
                    {offset = 2 / 6, color = '#00FF00'},
                    {offset = 3 / 6, color = '#00FFFF'},
                    {offset = 4 / 6, color = '#0000FF'},
                    {offset = 5 / 6, color = '#FF00FF'},
                    {offset = 1, color = '#FF0000'},
                }
            end
            band_painter:begin_path()
            band_painter:rect({x = 0, y = 0, w = width, h = height})
            band_painter:fill({
                type = 'linear_gradient',
                x0 = 0,
                y0 = 0,
                x1 = horizontal and width or 0,
                y1 = horizontal and 0 or height,
                stops = stops,
            })
        end)
        colorpicker_band_images[key] = image
    end
    return image
end

---Provides custom drawing for ColorPicker.
---@param control ColorPicker
function ugui.colorpicker_draw(control, data)
    local hue, saturation, value = ugui.internal.rgbaf_to_hsv(control.color)
    local shape = control.shape or 'square'
    local band_position = control.band_position or 'right'
    local square, band = colorpicker_get_geometry(data.render_rect, band_position)

    local marker_border = ugui.internal.color_source_to_painter_color(control.colorpicker_marker_border)
    local marker_fill = ugui.internal.color_source_to_painter_color(control.colorpicker_marker_fill)
    local outline = ugui.internal.color_source_to_painter_color(control.colorpicker_outline)

    local p = ugui.internal.painter
    if shape == 'circle' then
        local painter_rect = ugui.internal.rect_to_painter_rect(square)
        local center_x = square.x + square.width / 2
        local center_y = square.y + square.height / 2
        local radius = square.width / 2
        if square.width > 0 and square.height > 0 then
            local image_width = 256
            local image_height = 256
            local image = colorpicker_circle_image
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
                            {offset = 0, color = {r = 1, g = 1, b = 1, a = 1}},
                            {offset = 1, color = {r = 1, g = 1, b = 1, a = 0}},
                        },
                    })
                end)
                colorpicker_circle_image = image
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

            p:image(colorpicker_get_band_image(band_is_horizontal, true), band_painter_rect, {
                sampling = 'linear',
                tint = value_color,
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
            p:stroke(marker_border, {width = 3})
            p:stroke(marker_fill, {width = 1})
            p:restore()
            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke(outline, {width = 1})
        end

        local marker_x = center_x + math.cos(hue * 2 * math.pi) * saturation * radius
        local marker_y = center_y + math.sin(hue * 2 * math.pi) * saturation * radius
        p:save()
        p:clip(painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke(marker_border, {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke(marker_fill, {width = 1})
        p:restore()

        p:begin_path()
        p:circle(painter_rect)
        p:stroke(outline, {width = 1})
    else
        local square_painter_rect = ugui.internal.rect_to_painter_rect(square)

        if band.width > 0 and band.height > 0 then
            local band_painter_rect = ugui.internal.rect_to_painter_rect(band)
            local band_is_horizontal = band_position == 'top' or band_position == 'bottom'

            p:image(colorpicker_get_band_image(band_is_horizontal, false), band_painter_rect, {
                sampling = 'linear',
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
            p:stroke(marker_border, {width = 3})
            p:begin_path()
            if band_is_horizontal then
                p:line(hue_marker, band.y, hue_marker, band.y + band.height)
            else
                p:line(band.x, hue_marker, band.x + band.width, hue_marker)
            end
            p:stroke(marker_fill, {width = 1})
            p:restore()

            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke(outline, {width = 1})
        end

        if square.width > 0 and square.height > 0 then
            local image = colorpicker_square_image
            if not image then
                image = painter.new_image(256, 256)
                image:paint(function(square_painter)
                    square_painter:begin_path()
                    square_painter:rect({x = 0, y = 0, w = 256, h = 256})
                    square_painter:fill({
                        type = 'linear_gradient',
                        x0 = 0,
                        y0 = 0,
                        x1 = 256,
                        y1 = 0,
                        stops = {
                            {offset = 0, color = {r = 1, g = 1, b = 1, a = 1}},
                            {offset = 1, color = {r = 1, g = 1, b = 1, a = 0}},
                        },
                    })
                    square_painter:begin_path()
                    square_painter:rect({x = 0, y = 0, w = 256, h = 256})
                    square_painter:fill({
                        type = 'linear_gradient',
                        x0 = 0,
                        y0 = 0,
                        x1 = 0,
                        y1 = 256,
                        stops = {
                            {offset = 0, color = {r = 0, g = 0, b = 0, a = 0}},
                            {offset = 1, color = {r = 0, g = 0, b = 0, a = 1}},
                        },
                    })
                end)
                colorpicker_square_image = image
            end

            local hue_image = colorpicker_square_hue_image
            if not hue_image then
                hue_image = painter.new_image(1, 1)
                hue_image:paint(function(hue_painter)
                    hue_painter:begin_path()
                    hue_painter:rect({x = 0, y = 0, w = 1, h = 1})
                    hue_painter:fill({r = 1, g = 1, b = 1, a = 1})
                end)
                colorpicker_square_hue_image = hue_image
            end

            p:image(hue_image, square_painter_rect, {
                sampling = 'linear',
                tint = ugui.internal.rgbaf_to_painter_color(ugui.internal.hsv_to_rgbaf(hue, 1, 1)),
            })
            p:image(image, square_painter_rect, {sampling = 'linear'})
        end

        local marker_x = square.x + saturation * square.width
        local marker_y = square.y + (1 - value) * square.height
        p:save()
        p:clip(square_painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke(marker_border, {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke(marker_fill, {width = 1})
        p:restore()

        p:begin_path()
        p:rect(square_painter_rect)
        p:stroke(outline, {width = 1})
    end
end

ugui.colorpicker_base = {

    colorpicker_marker_border = '#000000',
    colorpicker_marker_fill = '#FFFFFFFF',
    colorpicker_outline = '#000000',
    states = {
        [ugui.visual_states.disabled] = {
            colorpicker_marker_border = '#808080',
            colorpicker_marker_fill = '#CCCCCC',
            colorpicker_outline = '#808080',
        },
    },

    hittest = colorpicker_hittest,
    draw = ugui.colorpicker_draw,
    logic = ugui.colorpicker_logic,
    onmousedown = ugui.colorpicker_mousedown,
    onmousemove = ugui.colorpicker_mousemove,
    onmouseup = ugui.colorpicker_mouseup,
    onclick = ugui.colorpicker_click,
    onmouseenter = ugui.colorpicker_mouseenter,
    onmouseleave = ugui.colorpicker_mouseleave,
    onkeydown = ugui.colorpicker_keydown,
    onwheel = ugui.colorpicker_wheel,
}

---Places a ColorPicker.
---@param control ColorPicker The control table.
---@param fn fun()? A callback whose placed controls become children of the color picker.
---@return UguiRGBAF, Meta The selected color and its change metadata.
function ugui.colorpicker(control, fn)
    control = ugui.internal.deep_merge(ugui.colorpicker_base, control)
    ugui.internal.validate('ColorPicker', control)
    local result = ugui.internal.control(control, 'colorpicker', fn)
    return result.primary, result.meta
end
