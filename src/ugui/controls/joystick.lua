--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Joystick : UguiControl
---@field public position UguiVector2 The joystick's position with the range 0-128 on both axes.
---@field public mag number? The joystick's magnitude circle radius with the range `0-128`. If nil, no magnitude circle will be drawn.
---@field public x_snap integer? The snap distance to 0 on the X axis. If nil, no snap will be applied.
---@field public y_snap integer? The snap distance to 0 on the Y axis. If nil, no snap will be applied.
---@field public joystick_tip_size? number The joystick tip size.
---@field public joystick_border_colors? table<integer, UguiColorSource> Per-visual-state frame border colors.
---@field public joystick_frame_back_colors? table<integer, UguiColorSource> Per-visual-state frame background colors.
---@field public joystick_back_colors? table<integer, UguiColorSource> Per-visual-state joystick background colors.
---@field public joystick_outline_colors? table<integer, UguiColorSource> Per-visual-state outline colors.
---@field public joystick_tip_colors? table<integer, UguiColorSource> Per-visual-state tip colors.
---@field public joystick_line_colors? table<integer, UguiColorSource> Per-visual-state line colors.
---@field public joystick_inner_mag_colors? table<integer, UguiColorSource> Per-visual-state magnitude fill colors.
---@field public joystick_outer_mag_colors? table<integer, UguiColorSource> Per-visual-state magnitude outline colors.
---@field public joystick_mag_thicknesses? table<integer, number> Per-visual-state magnitude outline thicknesses.
---A joystick which can be interacted with.

ugui.joystick_mixin = {
    joystick_tip_size = 8,
    joystick_border_colors = ugui.button_mixin.button_border_colors,
    joystick_frame_back_colors = ugui.button_mixin.button_back_colors,
    joystick_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FFFFFF'),
    },
    joystick_outline_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#000000'),
    },
    joystick_tip_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FF0000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FF0000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FF0000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FF8080'),
    },
    joystick_line_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#0000FF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#0000FF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#0000FF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#8080FF'),
    },
    joystick_inner_mag_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FF000022'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FF000022'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FF000022'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#00000000'),
    },
    joystick_outer_mag_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FF0000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FF0000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FF0000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FF8080'),
    },
    joystick_mag_thicknesses = {
        [ugui.visual_states.normal] = 2,
        [ugui.visual_states.hovered] = 2,
        [ugui.visual_states.active] = 2,
        [ugui.visual_states.disabled] = 2,
    },
}

---Gets the number of UID slots reserved by a Joystick.
---@return integer
ugui.joystick_uids = function()
    return 1
end

---@param control Joystick
---@param data any
---@return ControlReturnValue
local function joystick_get_return_value(control, data)
    data.position = {x = control.position.x, y = control.position.y}
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect

    if ugui.internal.mouse_captured_control == control.uid then
        data.position.x = ugui.internal.clamp(
            ugui.internal.remap(ugui.internal.environment.mouse_position.x - rectangle.x, 0,
                rectangle.width, -128, 128), -128, 128)
        data.position.y = ugui.internal.clamp(
            ugui.internal.remap(ugui.internal.environment.mouse_position.y - rectangle.y, 0,
                rectangle.height, -128, 128), -128, 128)
        if control.x_snap and data.position.x > -control.x_snap and data.position.x < control.x_snap then
            data.position.x = 0
        end
        if control.y_snap and data.position.y > -control.y_snap and data.position.y < control.y_snap then
            data.position.y = 0
        end
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        control.position.x ~= data.position.x or control.position.y ~= data.position.y)

    return {
        primary = data.position,
        meta = {signal_change = data.signal_change},
    }
end


local function joystick_visual_state(control)
    local visual_state = ugui.get_visual_state(control)

    if visual_state ~= ugui.visual_states.disabled then
        return ugui.visual_states.normal
    end
    return visual_state
end

---Provides custom drawing for Joystick.
---@param control Joystick
ugui.joystick_draw = function(control)
    local data = ugui.internal.control_data[control.uid]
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

    local visual_state = joystick_visual_state(control)
    local outline_color = control.joystick_outline_colors[visual_state]
    local p = ugui.internal.painter
    local inner_rect = ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1))

    p:begin_path()
    p:circle(inner_rect)
    p:fill(ugui.internal.color_source_to_painter_color(control.joystick_back_colors[visual_state]))
    p:begin_path()
    p:circle(inner_rect)
    p:stroke(ugui.internal.color_source_to_painter_color(outline_color), {width = 1})

    local center_x = rectangle.x + rectangle.width / 2
    local center_y = rectangle.y + rectangle.height / 2
    local guide_radius = math.max(0, math.min(rectangle.width, rectangle.height) / 2 - 1)
    p:begin_path()
    p:line(center_x, center_y - guide_radius, center_x, center_y + guide_radius)
    p:stroke(ugui.internal.color_source_to_painter_color(outline_color), {width = 1})
    p:begin_path()
    p:line(center_x - guide_radius, center_y, center_x + guide_radius, center_y)
    p:stroke(ugui.internal.color_source_to_painter_color(outline_color), {width = 1})

    local mag_thickness = control.joystick_mag_thicknesses[visual_state]
    local r = position.r - mag_thickness
    if r > 0 then
        p:begin_path()
        p:circle({x = center_x - r / 2, y = center_y - r / 2, w = r, h = r})
        p:fill(ugui.internal.color_source_to_painter_color(control.joystick_inner_mag_colors[visual_state]))
        r = position.r

        p:begin_path()
        p:circle({x = center_x - r / 2, y = center_y - r / 2, w = r, h = r})
        p:stroke(ugui.internal.color_source_to_painter_color(control.joystick_outer_mag_colors[visual_state]),
            {width = mag_thickness})
    end

    p:begin_path()
    p:line(center_x, center_y, position.x, position.y)
    p:stroke(ugui.internal.color_source_to_painter_color(control.joystick_line_colors[visual_state]), {width = 3})

    local tip_size = control.joystick_tip_size or ugui.joystick_mixin.joystick_tip_size
    p:begin_path()
    p:circle({x = position.x - tip_size / 2, y = position.y - tip_size / 2, w = tip_size, h = tip_size})
    p:fill(ugui.internal.color_source_to_painter_color(control.joystick_tip_colors[visual_state]))
end

---Places a Joystick.
---@param control Joystick The control table.
---@param fn fun()? A callback whose placed controls become children of the joystick.
---@return UguiVector2, Meta
ugui.joystick = function(control, fn)
    ugui.internal.assert(type(control.position) == 'table', 'expected position to be table')
    ugui.internal.assert(type(control.position.x) == 'number', 'expected position.x to be number')
    ugui.internal.assert(type(control.position.y) == 'number', 'expected position.y to be number')
    ugui.internal.assert(type(control.mag) == 'nil' or type(control.mag) == 'number',
        'expected mag to be nil or number')
    ugui.internal.assert(type(control.x_snap) == 'nil' or type(control.x_snap) == 'number',
        'expected x_snap to be nil or number')
    ugui.internal.assert(type(control.y_snap) == 'nil' or type(control.y_snap) == 'number',
        'expected y_snap to be nil or number')
    control = ugui.internal.deep_merge(ugui.joystick_mixin, control)
    control.draw = control.draw or ugui.joystick_draw
    control.get_return_value = control.get_return_value or joystick_get_return_value
    local result = ugui.internal.control(control, 'joystick', function()
        local visual_state = joystick_visual_state(control)
        local frame_back = control.joystick_frame_back_colors or control.joystick_back_colors
        control.fill = control.fill or frame_back[visual_state]
        control.stroke = control.stroke or control.joystick_border_colors[visual_state]
        if fn then fn() end
    end)
    return result.primary, result.meta
end
