--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Joystick : UguiControl
---@field public position UguiVector2 The joystick's position with the range `-128` to `128` on both axes.
---@field public mag number? The joystick's magnitude circle radius with the range `0-128`. If nil, no magnitude circle will be drawn.
---@field public x_snap number? The snap distance to 0 on the X axis. If nil, no snap will be applied.
---@field public y_snap number? The snap distance to 0 on the Y axis. If nil, no snap will be applied.
---@field public joystick_back_color UguiColorSource?
---@field public joystick_outline_color UguiColorSource?
---@field public joystick_tip_color UguiColorSource?
---@field public joystick_line_color UguiColorSource?
---@field public joystick_inner_mag_color UguiColorSource?
---@field public joystick_outer_mag_color UguiColorSource?
---@field public joystick_tip_size number?
---@field public joystick_mag_thickness number?
---A joystick which can be interacted with.

ugui.internal.register_validator('Joystick', function(control)
    ugui.internal.validate_many({
        {'UguiVector2', control.position},
        {'number?', control.mag},
        {'number?', control.x_snap},
        {'number?', control.y_snap},
        {'UguiColorSource', control.joystick_back_color},
        {'UguiColorSource', control.joystick_outline_color},
        {'UguiColorSource', control.joystick_tip_color},
        {'UguiColorSource', control.joystick_line_color},
        {'UguiColorSource', control.joystick_inner_mag_color},
        {'UguiColorSource', control.joystick_outer_mag_color},
        {'number', control.joystick_tip_size},
        {'number', control.joystick_mag_thickness},
    })
end)

---Gets the number of UID slots reserved by a Joystick.
---@return integer
function ugui.joystick_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---@param control Joystick
---@param data UguiControlData
function ugui.joystick_logic(control, data)
    if data.event_position_pending then
        data.event_position_pending = nil
    else
        data.position = {x = control.position.x, y = control.position.y}
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        control.position.x ~= data.position.x or control.position.y ~= data.position.y)

    data.primary = data.position
end

---@param e UguiMouseEvent
local function joystick_set_event_position(e)
    local control = e.current
    ---@cast control Joystick
    local data = e.current_data
    local rectangle = data.render_rect

    local position = {
        x = ugui.internal.clamp(ugui.internal.remap(e.position.x, 0, rectangle.width, -128, 128), -128, 128),
        y = ugui.internal.clamp(ugui.internal.remap(e.position.y, 0, rectangle.height, -128, 128), -128, 128),
    }
    if control.x_snap and position.x > -control.x_snap and position.x < control.x_snap then
        position.x = 0
    end
    if control.y_snap and position.y > -control.y_snap and position.y < control.y_snap then
        position.y = 0
    end

    data.position = position
    data.primary = position
    data.event_position_pending = true
end

---@param e UguiMouseDownEvent
function ugui.joystick_mousedown(e)
    if e.button ~= 0 then
        return
    end

    ugui.internal.mouse_captured_control = e.current.uid
    e.current_data.is_dragging = true
    joystick_set_event_position(e)
    e.handled = true
end

---@param e UguiMouseMoveEvent
function ugui.joystick_mousemove(e)
    local data = e.current_data
    if not data.is_dragging then
        return
    end
    if ugui.internal.mouse_captured_control ~= e.current.uid then
        data.is_dragging = nil
        return
    end

    joystick_set_event_position(e)
    e.handled = true
end

---@param e UguiMouseUpEvent
function ugui.joystick_mouseup(e)
    if e.button ~= 0 or not e.current_data.is_dragging then
        return
    end

    joystick_set_event_position(e)
    e.current_data.is_dragging = nil
    if ugui.internal.mouse_captured_control == e.current.uid then
        ugui.internal.mouse_captured_control = nil
    end
    e.handled = true
end

---@param e UguiClickEvent
function ugui.joystick_click(e)
    if e.button == 0 then
        e.handled = true
    end
end

---Provides custom drawing for Joystick.
---@param control Joystick
---@param data UguiControlData
function ugui.joystick_draw(control, data)
    local back_color<const> = ugui.internal.color_source_to_painter_color(control.joystick_back_color)
    local outline_color<const> = ugui.internal.color_source_to_painter_color(control.joystick_outline_color)
    local tip_color<const> = ugui.internal.color_source_to_painter_color(control.joystick_tip_color)
    local line_color<const> = ugui.internal.color_source_to_painter_color(control.joystick_line_color)
    local inner_mag_color<const> = ugui.internal.color_source_to_painter_color(control.joystick_inner_mag_color)
    local outer_mag_color<const> = ugui.internal.color_source_to_painter_color(control.joystick_outer_mag_color)
    local tip_size<const> = control.joystick_tip_size
    local mag_thickness<const> = control.joystick_mag_thickness

    local rectangle = data.render_rect
    local x = control.position and control.position.x or 0
    local y = control.position and control.position.y or 0
    local mag = control.mag or 0

    local position = {
        x = ugui.internal.remap(ugui.internal.clamp(x, -128, 128), -128, 128,
            rectangle.x, rectangle.x + rectangle.width),
        y = ugui.internal.remap(ugui.internal.clamp(y, -128, 128), -128, 128,
            rectangle.y, rectangle.y + rectangle.height),
        r = ugui.internal.remap(ugui.internal.clamp(mag, 0, 128), 0, 128, 0,
            math.min(rectangle.width, rectangle.height)),
    }

    local p = ugui.internal.painter
    local inner_rect = ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1))

    p:begin_path()
    p:circle(inner_rect)
    p:fill(back_color)
    p:begin_path()
    p:circle(inner_rect)
    p:stroke(outline_color, {width = 1})

    local center_x = rectangle.x + rectangle.width / 2
    local center_y = rectangle.y + rectangle.height / 2
    local guide_radius = math.max(0, math.min(rectangle.width, rectangle.height) / 2 - 1)
    p:begin_path()
    p:line(center_x, center_y - guide_radius, center_x, center_y + guide_radius)
    p:stroke(outline_color, {width = 1})
    p:begin_path()
    p:line(center_x - guide_radius, center_y, center_x + guide_radius, center_y)
    p:stroke(outline_color, {width = 1})

    local r = position.r - mag_thickness
    if r > 0 then
        p:begin_path()
        p:circle({x = center_x - r / 2, y = center_y - r / 2, w = r, h = r})
        p:fill(inner_mag_color)
        r = position.r

        p:begin_path()
        p:circle({x = center_x - r / 2, y = center_y - r / 2, w = r, h = r})
        p:stroke(outer_mag_color,
            {width = mag_thickness})
    end

    p:begin_path()
    p:line(center_x, center_y, position.x, position.y)
    p:stroke(line_color, {width = 3})

    p:begin_path()
    p:circle({x = position.x - tip_size / 2, y = position.y - tip_size / 2, w = tip_size, h = tip_size})
    p:fill(tip_color)
end

ugui.joystick_base = {
    joystick_back_color = ugui.color_source_to_rgbaf('#FFFFFF'),
    joystick_outline_color = ugui.color_source_to_rgbaf('#000000'),
    joystick_tip_color = ugui.color_source_to_rgbaf('#FF0000'),
    joystick_line_color = ugui.color_source_to_rgbaf('#0000FF'),
    joystick_inner_mag_color = ugui.color_source_to_rgbaf('#FF000022'),
    joystick_outer_mag_color = ugui.color_source_to_rgbaf('#FF0000'),
    joystick_tip_size = 8,
    joystick_mag_thickness = 2,
    states = {
        [ugui.visual_states.normal] = {
            fill = ugui.color_source_to_rgbaf('#E1E1E1'),
            stroke = ugui.color_source_to_rgbaf('#ADADAD'),
        },
        [ugui.visual_states.hovered] = {
            fill = ugui.color_source_to_rgbaf('#E5F1FB'),
            stroke = ugui.color_source_to_rgbaf('#0078D7'),
        },
        [ugui.visual_states.active] = {
            fill = ugui.color_source_to_rgbaf('#CCE4F7'),
            stroke = ugui.color_source_to_rgbaf('#005499'),
        },
        [ugui.visual_states.disabled] = {
            fill = ugui.color_source_to_rgbaf('#CCCCCC'),
            stroke = ugui.color_source_to_rgbaf('#BFBFBF'),
            text_color = ugui.color_source_to_rgbaf('#A0A0A0'),
            joystick_tip_color = ugui.color_source_to_rgbaf('#FF8080'),
            joystick_line_color = ugui.color_source_to_rgbaf('#8080FF'),
            joystick_inner_mag_color = ugui.color_source_to_rgbaf('#00000000'),
            joystick_outer_mag_color = ugui.color_source_to_rgbaf('#FF8080'),
        },
    },
    draw = ugui.joystick_draw,
    logic = ugui.joystick_logic,
    onmousedown = ugui.joystick_mousedown,
    onmousemove = ugui.joystick_mousemove,
    onmouseup = ugui.joystick_mouseup,
    onclick = ugui.joystick_click,
}

---Places a Joystick.
---@param control Joystick The control table.
---@param fn fun()? A callback whose placed controls become children of the joystick.
---@return UguiVector2, Meta
function ugui.joystick(control, fn)
    control = ugui.internal.deep_merge(ugui.joystick_base, control)

    ugui.internal.validate('Joystick', control)

    local result = ugui.internal.control(control, 'joystick', function()
        if fn then fn() end
    end)

    return result.primary, result.meta
end
