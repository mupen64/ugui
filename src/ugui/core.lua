--
-- Copyright (c) 2027, Mupen64 Organization (https://mupen64.com)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--


---@alias UguiUID number
---Local identifier for a control. Must be unique among siblings and stable across frames.
---Negative local IDs are reserved for controls owned by the library.

---@alias UguiResolvedUID number|string
---Internal identifier including the control's hierarchy.

---@class UguiEnvironment
---@field public mouse_position { x: number, y: number } The mouse position.
---@field public key_events KeyEventArgs[] The key events that happened since the last frame.
---@field public mouse_events MouseEventArgs[] The mouse events that happened since the last frame.
---@field public scale number? The global GUI scale. Defaults to 1.
---@field public time number? Monotonic elapsed time in seconds for transitions. Defaults to `os.clock()`.
---@field public window_size { x: number, y: number }? The rendering bounds in device pixels. If nil, no rendering bounds are considered and certain controls, such as menus, might overflow off-screen.
---@field public shift boolean? Whether the shift key is being held down during this frame.

---@alias UguiRichText string
---Text which can contain other inline elements, such as icons.
---
---Examples:
---
---    [icon:arrow_left] Go Back
---    Move up [icon:arrow_up]
---    Down [icon:arrow_down:#FFFF00]
---    [icon:arrow_right:textbox.selection] Go Forward
---    Hello World!

---@alias UguiRichTextSegment { type: ["text"|"icon"], value: string, color: string? }
---Represents a computed segment from a rich text string.

---@class UguiToolTip
---@field public text UguiRichText The tooltip's text.
---A tooltip, which can be used to show additional information about a control.

---@class UguiMeta
---@field public signal_change UguiSignalChangeState The change state of the control's primary signal.
---@field public context_menu_result UguiMenuResult? The result of this control's context menu, when it is dismissed or an item is selected.
---Additional information about a placed control.

---@alias UguiGetReturnValue fun(control: UguiControl, data: any): any, UguiMeta


---@enum UguiVisualState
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

---@enum UguiSignalChangeState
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

---@enum UguiOverflow
--- The overflow behavior for child controls.
ugui.overflow = {
    --- Child controls are not clipped and can overflow outside the parent bounds.
    visible = 1,
    --- Child controls are clipped to the parent's bounds.
    clip = 2,
    --- Child controls are clipped to the parent's bounds and scrollbars are shown when content overflows.
    scroll = 3,
}

---Gets the basic visual state of a control.
---@param control UguiControl The control.
---@return UguiVisualState # The control's visual state.
ugui.get_visual_state = function(control)
    local node = ugui.internal.find_node(control._uid)
    if node and node.exiting and node.visual_state then
        return node.visual_state
    end

    if not ugui.internal.is_control_enabled(control) then
        return ugui.visual_states.disabled
    end

    local uid = control._uid or ugui.internal.resolve_uid(control.uid)
    if ugui.internal.clicked_control == uid then
        return ugui.visual_states.active
    end

    if ugui.internal.mouse_captured_control == uid then
        return ugui.visual_states.active
    end

    if ugui.internal.hovered_control == uid then
        return ugui.visual_states.hovered
    end

    return ugui.visual_states.normal
end

---Begins a new frame.
---@param environment UguiEnvironment The environment for the current frame.
ugui.begin_frame = function(environment)
    if ugui.internal.frame_in_progress then
        error(
            'Tried to call begin_frame() while a frame is already in progress. End the previous frame with end_frame() before starting a new one.')
    end

    ugui.internal.painter = painter.current()

    local scale = ugui.internal.update_debug_scale(environment)
    if type(scale) ~= 'number' or scale <= 0 or scale ~= scale or scale == math.huge then
        error('The GUI scale must be a finite number greater than zero.')
    end

    local frame_start_time = os.clock()
    local transition_time = environment.time or frame_start_time
    if type(transition_time) ~= 'number' or transition_time ~= transition_time or math.abs(transition_time) == math.huge then
        error('The transition time must be a finite number.')
    end

    ugui.internal.frame_in_progress = true
    ugui.internal.frame_index = ugui.internal.frame_index + 1
    ugui.internal.context_menu_owner_seen = false
    ugui.internal.frame_start_time = frame_start_time
    ugui.internal.transition_time = transition_time
    if ugui.DEBUG then
        ugui.internal.control_execution_times = {}
        ugui.internal.control_draw_times = {}
    end

    if not environment.window_size then
        -- Assume unbounded window size if user is too lazy to provide one
        environment.window_size = {x = math.maxinteger, y = math.maxinteger}
    end

    if not environment.mouse_events then
        environment.mouse_events = {}
    end

    local scroll_delta = {x = 0, y = 0}
    for i = 1, #environment.mouse_events, 1 do
        local e = environment.mouse_events[i]
        if ugui.internal.is_primary_press(e) then
            ugui.internal.is_primary_down = true
        elseif e.button == 0 and e.pressed == false then
            ugui.internal.is_primary_down = false
        end
        if e.x_wheel ~= nil then
            scroll_delta.x = scroll_delta.x + ugui.internal.sign(e.x_wheel)
        end
        if e.y_wheel ~= nil then
            scroll_delta.y = scroll_delta.y + ugui.internal.sign(e.y_wheel)
        end
    end

    ---@diagnostic disable-next-line: inject-field
    environment._scroll_delta = scroll_delta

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

    -- Only the event lists are copied, so that the caller can keep appending to its own. The events themselves are
    -- shared: ugui never writes to them, and replaces pasted ones above.
    local normalized_environment = ugui.internal.shallow_clone(environment)
    normalized_environment.key_events = ugui.internal.shallow_clone(environment.key_events)
    normalized_environment.mouse_events = ugui.internal.shallow_clone(environment.mouse_events)
    normalized_environment.scale = scale
    normalized_environment.mouse_position = {
        x = environment.mouse_position.x / scale,
        y = environment.mouse_position.y / scale,
    }
    normalized_environment.window_size = {
        x = environment.window_size.x / scale,
        y = environment.window_size.y / scale,
    }

    -- Each frame builds its own environment, so the last one can be kept as it is.
    ugui.internal.previous_environment = ugui.internal.environment or normalized_environment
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

    if ugui.DEBUG then
        ugui.internal.add_debug_overlay_controls()
    end

    ugui.internal.finish_transitions()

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

        local render_rectangle = control._render_rect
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
        local rectangle = control._render_rect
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

    ---@param node _UguiInternalSceneNode
    local function draw_scene_node(node, transition_opacity)
        transition_opacity = transition_opacity or 1
        local control = node.control
        local sx, sy = control.sx or 1, control.sy or 1
        if sx == 0 or sy == 0 then
            return
        end
        local revert_styler_mixin

        revert_styler_mixin = ugui.internal.apply_styler_mixin(control)

        local draw_start = ugui.DEBUG and os.clock()

        current_painter:save()
        local rect = assert(control._render_rect)
        local cx = rect.x + (control.cx or rect.width / 2)
        local cy = rect.y + (control.cy or rect.height / 2)
        current_painter:translate((control._t_tx or control.tx or 0) + cx, (control._t_ty or control.ty or 0) + cy)
        current_painter:scale(sx, sy)
        current_painter:translate(-cx, -cy)

        current_painter:save()
        local opacity = ugui.internal.clamp(control._t_opacity or control.opacity or 1, 0, 1)
        current_painter:set_alpha(opacity * transition_opacity)
        if not node.transition_shell then
            draw_control_background(control)
            if control.draw then
                control.draw(control)
            end
            draw_control_stroke(control)
        end
        current_painter:restore()

        if draw_start then
            ugui.internal.record_control_draw_time(control._uid, draw_start)
            ugui.internal.draw_debug_control_state(control)
        end

        local children = ugui.internal.get_sorted_scene_children(node)
        for i = 1, #children do
            local child = children[i]
            local clip = ugui.internal.get_child_clip_rect(node, child)
            if clip then
                current_painter:save()
                current_painter:clip(ugui.internal.rect_to_painter_rect(clip))
            end
            local inherited = control._t_opacity and ugui.internal.clamp(control._t_opacity, 0, 1) or 1
            draw_scene_node(child, transition_opacity * inherited)
            if clip then
                current_painter:restore()
            end
        end

        current_painter:restore()
        revert_styler_mixin()
    end

    local scene_nodes = ugui.internal.get_sorted_scene_children(ugui.internal.scene_root)
    for i = 1, #scene_nodes do
        draw_scene_node(scene_nodes[i])
    end
    if section_start then
        ugui.internal.record_debug_end_frame_time('Rendering', os.clock() - section_start)
    end

    section_start = ugui.DEBUG and os.clock()
    ugui.internal.tooltip()
    if section_start then
        ugui.internal.record_debug_end_frame_time('Tooltip', os.clock() - section_start)
    end

    if ugui.DEBUG then
        section_start = os.clock()
        ugui.internal.draw_debug_overlay()
        ugui.internal.record_debug_end_frame_time('Debug overlay', os.clock() - section_start)
    end

    current_painter:restore()


    ugui.internal.save_transition_scene()
    ugui.internal.release_scene_nodes()
    ugui.internal.scene_root.children = {}
    ugui.internal.scene_root.sorted_children = nil
    ugui.internal.scene_nodes_by_uid = {}
    ugui.internal.current_parent = nil
    ugui.internal.last_control_rectangle = nil

    local frame_end_time = os.clock()
    ugui.internal.delta_time = frame_end_time - ugui.internal.frame_start_time
    if ugui.DEBUG then
        ugui.internal.update_debug_frame_time(frame_end_time)
    end
    ugui.internal.painter = nil
    ugui.internal.frame_in_progress = false
end
