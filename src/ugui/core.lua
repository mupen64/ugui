--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--


---@alias UID number
---Unique identifier for a control. Must be unique within a frame.
--- Reserved: `-1`, `-2, `-3`.

---@class Environment
---@field public mouse_position { x: number, y: number } The mouse position.
---@field public wheel number? **DEPRECATED**, use `mouse_events` instead. The mouse wheel delta.
---@field public is_primary_down boolean? Whether the primary mouse button is being pressed.
---@field public key_events KeyEventArgs[] The key events that happened since the last frame.
---@field public mouse_events MouseEventArgs[] The mouse events that happened since the last frame.
---@field public scale number? The global GUI scale. Defaults to 1.
---@field public window_size { x: number, y: number }? The rendering bounds in device pixels. If nil, no rendering bounds are considered and certain controls, such as menus, might overflow off-screen.
---@field public shift boolean? Whether the shift key is being held down during this frame.

---@alias RichText string
---Text which can contain other inline elements, such as icons.
---
---Examples:
---
---    [icon:arrow_left] Go Back
---    Move up [icon:arrow_up]
---    Down [icon:arrow_down:#FFFF00]
---    [icon:arrow_right:textbox.selection] Go Forward
---    Hello World!

---@alias RichTextSegment { type: ["text"|"icon"], value: string, color: string? }
---Represents a computed segment from a rich text string.


---@class Meta
---@field public signal_change SignalChangeState The change state of the control's primary signal.
---@field public context_menu_result MenuResult? The result of this control's context menu, when it is dismissed or an item is selected.
---Additional information about a placed control.

---@alias ControlReturnValue { primary: any, meta: Meta }


---@enum VisualState
-- The possible states of a control, which are used by the styler for drawing.
ugui.visual_states = {
    --- The control doesn't accept user interactions.
    disabled = 0,
    --- The control isn't being interacted with.
    normal = 1,
    --- The mouse is over the control.
    hovered = 2,
    --- The control is currently capturing inputs.
    active = 3,
}

---@enum SignalChangeState
--- The change in the primary signal ("return value") of a control.
ugui.signal_change_states = {
    --- The signal isn't changing.
    none = 0,
    --- The signal has just started changing.
    started = 1,
    --- The signal is currently changing.
    ongoing = 2,
    --- The signal has just stopped changing.
    ended = 3,
}

---@enum UguiAlignment
--- The alignment inside a container.
ugui.alignment = {
    --- The item is aligned to the start of the container.
    start = 1,
    --- The item is aligned to the center of the container.
    center = 2,
    --- The item is aligned to the end of the container.
    ['end'] = 3,
    --- The item is stretched to fill the container.
    stretch = 4,
}


---Gets the basic visual state of a control.
---@param control UguiControl The control.
---@return VisualState # The control's visual state.
ugui.get_visual_state = function(control)
    if not control._enabled then
        return ugui.visual_states.disabled
    end

    if ugui.internal.clicked_control == control.uid then
        return ugui.visual_states.active
    end

    if ugui.internal.mouse_captured_control == control.uid then
        return ugui.visual_states.active
    end

    if ugui.internal.hovered_control == control.uid then
        return ugui.visual_states.hovered
    end

    return ugui.visual_states.normal
end

---Begins a new frame.
---@param environment Environment The environment for the current frame.
---@param root_control UguiControl The user-owned root control, also placed by the caller during this frame. It must provide all inherited text properties.
ugui.begin_frame = function(environment, root_control)
    if ugui.internal.frame_in_progress then
        error(
            'Tried to call begin_frame() while a frame is already in progress. End the previous frame with end_frame() before starting a new one.')
    end
    if type(root_control) ~= 'table' or type(root_control.uid) ~= 'number' then
        error('begin_frame() requires a root control table with a numeric uid as its second argument.', 2)
    end

    local function assert_root_property(property, expected_type)
        ugui.internal.assert(type(root_control[property]) == expected_type,
            string.format('root_control.%s must be a %s.', property, expected_type))
    end
    assert_root_property('text_antialiased', 'boolean')
    ugui.internal.assert(type(root_control.text_color) == 'table' or type(root_control.text_color) == 'string'
        or (type(root_control.text_color) == 'number' and math.type(root_control.text_color) == 'integer'),
        'root_control.text_color must be a color source.')
    assert_root_property('font_size', 'number')
    assert_root_property('font_name', 'string')
    assert_root_property('icon_size', 'number')
    assert_root_property('plaintext', 'boolean')
    assert_root_property('text_align_x', 'number')
    assert_root_property('text_align_y', 'number')
    assert_root_property('text_wrap', 'boolean')
    assert_root_property('text_clip', 'boolean')
    assert_root_property('text_fit', 'boolean')

    ugui.internal.root_control = root_control
    ugui.internal.painter = painter.current()

    local scale = ugui.internal.update_debug_scale(environment)
    if type(scale) ~= 'number' or scale <= 0 or scale ~= scale or scale == math.huge then
        error('The GUI scale must be a finite number greater than zero.')
    end

    ugui.internal.frame_in_progress = true
    ugui.internal.frame_index = ugui.internal.frame_index + 1
    ugui.internal.context_menu_owner_seen = false
    ugui.internal.frame_start_time = os.clock()
    if ugui.DEBUG then
        ugui.internal.control_execution_times = {}
        ugui.internal.control_draw_times = {}
    end

    if not environment.window_size then
        -- Assume unbounded window size if user is too lazy to provide one
        environment.window_size = {x = math.maxinteger, y = math.maxinteger}
    end

    -- Compute scroll delta.
    local scroll_delta = {x = 0, y = 0}
    if environment.mouse_events then
        for i = 1, #environment.mouse_events, 1 do
            local e = environment.mouse_events[i]
            if e.x_wheel ~= nil then
                scroll_delta.x = scroll_delta.x + ugui.internal.sign(e.x_wheel)
            end
            if e.y_wheel ~= nil then
                scroll_delta.y = scroll_delta.y + ugui.internal.sign(e.y_wheel)
            end
        end
    elseif environment.wheel ~= nil then
        scroll_delta = {x = 0, y = ugui.internal.sign(environment.wheel)}
    end

    ---@diagnostic disable-next-line: inject-field
    environment._scroll_delta = scroll_delta

    if not environment.mouse_events then
        environment.mouse_events = {}
    end

    -- Replace paste operations with synthetic type events.
    local clipboard_text
    for i = 1, #environment.key_events do
        local e = environment.key_events[i]
        if e.pressed and e.keycode2 == Mupen.keycode.SDLK_V and e.ctrl then
            if not clipboard_text then
                clipboard_text = clipboard.get('text')
            end

            if clipboard_text then
                environment.key_events[i] = {
                    ctrl = false,
                    shift = false,
                    alt = false,
                    meta = false,
                    text = clipboard_text,
                    ['repeat'] = false,
                }
            end
        end
    end

    local normalized_environment = ugui.internal.deep_clone(environment)
    normalized_environment.scale = scale
    normalized_environment.mouse_position = {
        x = environment.mouse_position.x / scale,
        y = environment.mouse_position.y / scale,
    }
    normalized_environment.window_size = {
        x = environment.window_size.x / scale,
        y = environment.window_size.y / scale,
    }

    if not ugui.internal.environment then
        ugui.internal.environment = normalized_environment
    end

    ugui.internal.previous_environment = ugui.internal.deep_clone(ugui.internal.environment)
    ugui.internal.environment = normalized_environment
    ugui.internal.scale = scale

    if ugui.internal.is_mouse_just_down() then
        ugui.internal.mouse_down_position = ugui.internal.environment.mouse_position
    end

    ugui.internal.scene_root.children = {}
    ugui.internal.scene_root.sorted_children = nil
    ugui.internal.current_parent = ugui.internal.scene_root
    ugui.internal.scene_node_order = 0
end

--- Ends the current frame.
ugui.end_frame = function()
    if not ugui.internal.frame_in_progress then
        error(
            "Tried to call end_frame() while a frame wasn't already in progress. Start a frame with begin_frame() before ending an in-progress one.")
    end

    -- 1. Measure
    ugui.internal.foreach_scene_node(function(node)
        local desired_size = nil
        if node.control.measure then
            desired_size = node.control.measure(node.control, {x = math.huge, y = math.huge})
        end

        ugui.internal.control_data[node.control.uid].desired_size = desired_size
    end, true)

    ugui.internal.foreach_scene_node(function(node)
        local data = ugui.internal.control_data[node.control.uid]

        if node.control.w ~= 'auto' then
            data.render_rect.width = node.control.w
        end
        if node.control.h ~= 'auto' then
            data.render_rect.height = node.control.h
        end
    end, true)

    ugui.internal.foreach_scene_node(function(node)
        local data = ugui.internal.control_data[node.control.uid]

        local parent_render_rect
        if node.parent and node.parent.control then
            local parent_data = ugui.internal.control_data[node.parent.control.uid]
            parent_render_rect = parent_data.render_rect
        else
            parent_render_rect = {
                x = 0,
                y = 0,
                width = ugui.internal.environment.window_size.x,
                height = ugui.internal.environment.window_size.y,
            }
        end
        data.render_rect.x = node.control.x + parent_render_rect.x
        data.render_rect.y = node.control.y + parent_render_rect.y
    end)

    -- Resolve auto sizing for pre-determined sizing (simple case)
    ugui.internal.foreach_scene_node(function(node)
        local data = ugui.internal.control_data[node.control.uid]
        if not data.desired_size then
            return
        end

        if node.control.w == 'auto' then
            data.render_rect.width = data.desired_size.x
        end
        if node.control.h == 'auto' then
            data.render_rect.height = data.desired_size.y
        end
    end, true)

    -- Resolve auto sizing for "child fit" sizing
    -- We try to fit all the children
    ugui.internal.foreach_scene_node(function(node)
        local data = ugui.internal.control_data[node.control.uid]
        if data.desired_size then
            return
        end

        if node.control.w == 'auto' then
            local max_child = 0
            for i = 1, #node.children, 1 do
                local child = node.children[i].control
                local child_data = ugui.internal.control_data[child.uid]
                local child_edge = child.x + child_data.render_rect.width
                max_child = math.max(max_child, child_edge)
            end
            data.render_rect.width = max_child
        end
        if node.control.h == 'auto' then
            local max_child = 0
            for i = 1, #node.children, 1 do
                local child = node.children[i].control
                local child_data = ugui.internal.control_data[child.uid]
                local child_edge = child.y + child_data.render_rect.height
                max_child = math.max(max_child, child_edge)
            end
            data.render_rect.height = max_child
        end
    end, true)

    ---@param control UguiControl?
    ---@return { pl: number, pr: number, pt: number, pb: number }
    local function normalize_padding(control)
        if not control then return {pl = 0, pr = 0, pt = 0, pb = 0} end
        local p = {pl = 0, pr = 0, pt = 0, pb = 0}
        if control.pl then
            p.pl = control.pl
        end
        if control.pr then
            p.pr = control.pr
        end
        if control.pt then
            p.pt = control.pt
        end
        if control.pb then
            p.pb = control.pb
        end
        if control.px then
            p.pl = control.px
            p.pr = control.px
        end
        if control.py then
            p.pt = control.py
            p.pb = control.py
        end
        if control.p then
            p.pl = control.p
            p.pr = control.p
            p.pt = control.p
            p.pb = control.p
        end
        return p
    end

    ugui.internal.foreach_scene_node(function(node)
        local data = ugui.internal.control_data[node.control.uid]
        local p = normalize_padding(node.control)
        data.render_rect.width = data.render_rect.width + (p.pl + p.pr) * 2
        data.render_rect.height = data.render_rect.height + (p.pt + p.pb) * 2
    end, true)

    ugui.internal.foreach_scene_node(function(node)
        local data = ugui.internal.control_data[node.control.uid]
        local p = normalize_padding(node.parent and node.parent.control or nil)
        data.render_rect.x = data.render_rect.x + p.pl + p.pr
        data.render_rect.y = data.render_rect.y + p.pt + p.pb
    end)

    if ugui.DEBUG then
        ugui.internal.add_debug_overlay_controls()
    end

    -- 1. Input processing pass
    local section_start = ugui.DEBUG and os.clock()
    ugui.internal.do_input_processing()
    if section_start then
        ugui.internal.record_debug_end_frame_time('Input processing', os.clock() - section_start)
    end

    -- 2. Rendering pass
    section_start = ugui.DEBUG and os.clock()
    local current_painter = painter.current()
    current_painter:save()
    current_painter:scale(ugui.internal.scale, ugui.internal.scale)

    ---@param control UguiControl
    local function begin_control_rectangle_path(control)
        current_painter:begin_path()

        local data = ugui.internal.control_data[control.uid]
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
    local function draw_control_background(control)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect
        local fill_color = control.fill

        if fill_color then
            begin_control_rectangle_path(control)
            current_painter:fill(ugui.internal.color_source_to_painter_color(fill_color))
        end

        local image_source = control.background_image
        if not image_source then
            return
        end

        local nineslice_source = control.background_nineslice_source
        local nineslice_center = control.background_nineslice_center
        ugui.internal.assert(
            (nineslice_source == nil) == (nineslice_center == nil),
            'background_nineslice_source and background_nineslice_center must be set together'
        )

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

        ugui.internal.assert(
            repeat_mode == 'repeat' or repeat_mode == 'repeat-x' or repeat_mode == 'repeat-y' or
            repeat_mode == 'no-repeat',
            string.format("Unknown background repeat mode '%s'", tostring(repeat_mode))
        )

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
        else
            ugui.internal.assert(size == 'auto', string.format("Unknown background size '%s'", tostring(size)))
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
    local function draw_control_stroke(control)
        if not control.stroke then return end
        begin_control_rectangle_path(control)
        current_painter:stroke(
            ugui.internal.color_source_to_painter_color(control.stroke),
            control.stroke_style
        )
    end

    ---@param node SceneNode
    local function draw_scene_node(node)
        local control = node.control

        local draw_start = ugui.DEBUG and os.clock()

        local opacity = control.opacity or 1
        ugui.internal.walk_up(node, function(parent)
            if parent.control then
                opacity = math.min(opacity, parent.control.opacity or 1)
            end
        end)

        current_painter:save()
        current_painter:set_alpha(opacity)
        draw_control_background(control)
        if control.draw then
            control.draw(control)
        end
        draw_control_stroke(control)
        current_painter:restore()

        if draw_start then
            ugui.internal.record_control_draw_time(control.uid, draw_start)
            ugui.internal.draw_debug_control_state(control)
        end

        if control.clip_children then
            current_painter:save()
            local data = ugui.internal.control_data[control.uid]
            current_painter:clip(ugui.internal.rect_to_painter_rect(data.render_rect))
        end

        local children = ugui.internal.get_sorted_scene_children(node)
        for i = 1, #children do
            draw_scene_node(children[i])
        end

        if control.clip_children then
            current_painter:restore()
        end
    end

    local scene_nodes = ugui.internal.get_sorted_scene_children(ugui.internal.scene_root)
    for i = 1, #scene_nodes do
        draw_scene_node(scene_nodes[i])
    end
    if section_start then
        ugui.internal.record_debug_end_frame_time('Rendering', os.clock() - section_start)
    end


    if ugui.DEBUG then
        section_start = os.clock()
        ugui.internal.draw_debug_overlay()
        ugui.internal.record_debug_end_frame_time('Debug overlay', os.clock() - section_start)
    end

    current_painter:restore()


    ugui.internal.scene_root.children = {}
    ugui.internal.scene_root.sorted_children = nil
    ugui.internal.scene_nodes_by_uid = {}
    ugui.internal.current_parent = nil
    ugui.internal.root_control = nil
    ugui.internal.last_control_rectangle = nil

    local frame_end_time = os.clock()
    ugui.internal.delta_time = frame_end_time - ugui.internal.frame_start_time
    if ugui.DEBUG then
        ugui.internal.update_debug_frame_time(frame_end_time)
    end
    ugui.internal.painter = nil
    ugui.internal.frame_in_progress = false
end
