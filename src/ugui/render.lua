--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@param control UguiControl
local function render_begin_control_rectangle_path(current_painter, control)
    current_painter:begin_path()

    local data = ugui.internal.control_data[control._uid]
    local render_rectangle = data.render_rect
    local rectangle = {
        x = render_rectangle.x,
        y = render_rectangle.y,
        w = render_rectangle.width,
        h = render_rectangle.height,
    }

    if control.border_radius then
        current_painter:round_rect(rectangle, math.min(control.border_radius.x, control.border_radius.y))
    else
        current_painter:rect(rectangle)
    end
end

---@param control UguiControl
local function render_draw_control_background(current_painter, control)
    local data = ugui.internal.control_data[control._uid]
    local rectangle = data.render_rect
    local fill_color = control.fill

    if fill_color then
        render_begin_control_rectangle_path(current_painter, control)
        current_painter:fill(ugui.internal.color_source_to_painter_color(fill_color))
    end

    local image_source = control.background_image
    if not image_source then
        return
    end

    local nineslice_source = control.background_nineslice_source
    local nineslice_center = control.background_nineslice_center

    local repeat_mode = control.background_repeat or 'repeat'
    local position = control.background_position or {x = 0, y = 0}
    local size = control.background_size or 'auto'
    local repeats_x = repeat_mode == 'repeat' or repeat_mode == 'repeat-x'
    local repeats_y = repeat_mode == 'repeat' or repeat_mode == 'repeat-y'

    current_painter:save()
    current_painter:clip({
        x = rectangle.x,
        y = rectangle.y,
        w = rectangle.width,
        h = rectangle.height,
    })

    local image
    if type(image_source) == 'string' then
        image = ugui.internal.image_from_path(image_source)
    else
        ---@cast image_source PainterImage
        image = image_source
    end

    if nineslice_source then
        current_painter:image(image, {
            x = rectangle.x,
            y = rectangle.y,
            w = rectangle.width,
            h = rectangle.height,
        }, {
            source = nineslice_source,
            center = nineslice_center,
            sampling = 'nearest',
        })
        current_painter:restore()
        return
    end


    local image_width = image.w
    local image_height = image.h

    if type(size) == 'table' then
        image_width = size.x
        image_height = size.y
    elseif size == 'cover' or size == 'contain' then
        local scale_x = rectangle.width / image.w
        local scale_y = rectangle.height / image.h
        local image_scale = size == 'cover' and math.max(scale_x, scale_y) or math.min(scale_x, scale_y)
        image_width = image.w * image_scale
        image_height = image.h * image_scale
    end

    if image_width > 0 and image_height > 0 then
        local origin_x = rectangle.x + position.x
        local origin_y = rectangle.y + position.y
        local start_x = origin_x
        local start_y = origin_y

        if repeats_x then
            start_x = origin_x + math.floor((rectangle.x - origin_x) / image_width) * image_width
        end
        if repeats_y then
            start_y = origin_y + math.floor((rectangle.y - origin_y) / image_height) * image_height
        end

        local y = start_y
        while y < rectangle.y + rectangle.height do
            local x = start_x
            while x < rectangle.x + rectangle.width do
                current_painter:image(image, {
                    x = x,
                    y = y,
                    w = image_width,
                    h = image_height,
                })
                if not repeats_x then
                    break
                end
                local next_x = x + image_width
                if next_x <= x then
                    break
                end
                x = next_x
            end
            if not repeats_y then
                break
            end
            local next_y = y + image_height
            if next_y <= y then
                break
            end
            y = next_y
        end
    end

    current_painter:restore()
end

---@param control UguiControl
local function render_draw_control_stroke(current_painter, control)
    if not control.stroke then return end
    render_begin_control_rectangle_path(current_painter, control)
    current_painter:stroke(
        ugui.internal.color_source_to_painter_color(control.stroke),
        control.stroke_style
    )
end

---@param node _UguiInternalSceneNode
---@param parent_opacity number Ordinary inherited opacity limit, excluding transitions.
---@param transition_opacity number Inherited multiplicative transition alpha.
local function render_draw_scene_node(current_painter, node, parent_opacity, transition_opacity)
    local control = node.control
    if control.sx == 0 or control.sy == 0 then return end

    local states = control.states
    if states then
        local props = states[ugui.get_visual_state(control)]
        if props then
            ugui.internal.deep_merge_direct(props, control)
        end
    end

    local draw_start = ugui.DEBUG and os.clock()

    local ordinary_opacity = math.min(parent_opacity, ugui.internal.clamp(control.opacity or 1, 0, 1))
    local opacity = ordinary_opacity * transition_opacity
    local child_transition_opacity = transition_opacity
    if control._t_opacity ~= nil then
        local transition_alpha = ugui.internal.clamp(control._t_opacity, 0, 1)
        opacity = math.min(parent_opacity, transition_alpha) * transition_opacity
        child_transition_opacity = transition_opacity * transition_alpha
    end

    current_painter:save()
    local sx, sy = control.sx or 1, control.sy or 1
    local tx, ty = control._t_tx or control.tx or 0, control._t_ty or control.ty or 0
    if sx ~= 1 or sy ~= 1 or tx ~= 0 or ty ~= 0 then
        local transform_rect = ugui.internal.control_data[control._uid].render_rect
        local cx = transform_rect.x + (control.cx or transform_rect.width / 2)
        local cy = transform_rect.y + (control.cy or transform_rect.height / 2)
        current_painter:translate(tx + cx, ty + cy)
        current_painter:scale(sx, sy)
        current_painter:translate(-cx, -cy)
    end
    local rotate_angle = control.rotate_z or 0
    if rotate_angle ~= 0 then
        local rotate_data = ugui.internal.control_data[control._uid]
        local rotate_rect = rotate_data.render_rect
        local center_x = rotate_rect.x + rotate_rect.width / 2
        local center_y = rotate_rect.y + rotate_rect.height / 2
        current_painter:translate(center_x, center_y)
        current_painter:rotate(rotate_angle)
        current_painter:translate(-center_x, -center_y)
    end
    current_painter:save()
    current_painter:set_alpha(opacity)
    if not node.transition_shell then
        render_draw_control_background(current_painter, control)
        if control.draw then
            local data = ugui.internal.control_data[control._uid]
            control.draw(control, data)
        end
        render_draw_control_stroke(current_painter, control)
    end
    current_painter:restore()

    if draw_start then
        ugui.internal.record_control_draw_time(control._uid, draw_start)
    end

    local children = node.children
    for i = 1, #children do
        local child = children[i]
        local clip = ugui.internal.get_child_clip_rect(node, child)
        if clip then
            current_painter:save()
            current_painter:clip(ugui.internal.rect_to_painter_rect(clip))
        end
        render_draw_scene_node(current_painter, child, ordinary_opacity, child_transition_opacity)
        if clip then current_painter:restore() end
    end
    current_painter:restore()
    node.control = control
end

local function render_scene()
    local section_start = ugui.DEBUG and os.clock()
    local current_painter = painter.current()
    current_painter:save()
    current_painter:scale(ugui.internal.scale, ugui.internal.scale)

    local scene_nodes = ugui.internal.scene_root.children
    local debug_draw_time = 0
    local debug_uids = ugui.DEBUG and ugui.internal.debug_overlay_control_uids
    for i = 1, #scene_nodes do
        local node = scene_nodes[i]
        local uid = node.control._uid
        local is_debug = debug_uids and (uid == debug_uids.panel
            or uid == debug_uids.keyboard_marker or uid == debug_uids.mouse_marker)
        if is_debug then
            local start = os.clock()
            ugui.internal.pause_debug_profile(true)
            render_draw_scene_node(current_painter, node, 1, 1)
            ugui.internal.pause_debug_profile(false)
            debug_draw_time = debug_draw_time + os.clock() - start
        else
            render_draw_scene_node(current_painter, node, 1, 1)
        end
    end
    if section_start then
        ugui.internal.record_debug_end_frame_time('Rendering', os.clock() - section_start - debug_draw_time)
        ugui.internal.record_debug_end_frame_time('Debug overlay', debug_draw_time)
    end
    ugui.internal.finish_debug_profile()

    current_painter:restore()
end
