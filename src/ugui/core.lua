--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ControlRegistryEntry
---@field public uids fun(control: Control?): integer Gets the amount of UID slots reserved by an instance of this control type. Most controls don't require the `control` parameter, but some do and will assert it is not `nil`. If a control doesn't require an instance, the returned value is static across the program's lifetime.
---@field public validate (fun(control: Control))? Verifies that a control instance matches the desired type.
---@field public setup fun(control: Control, data: any)? Sets up the initial control data to be used in `logic` and `draw`.
---@field public added fun(control: Control, data: any)? Notifies about a control being added to a scene.
---@field public logic fun(control: Control, data: any): ControlReturnValue Executes control logic.
---@field public draw (fun(control: Control))? Draws the control.
---@field public hittestable (fun(control: Control): boolean)? A function returning whether a control instance of this type should participate in hit-testing. If `nil`, the instance-level `hittestable` field is used. If both are `nil`, the control is hittestable.
---Represents an entry in the control registry.

---@class Control
---@field public hittestable boolean? Whether this control instance participates in hit-testing. Overrides the registry-level `hittestable` function if specified. Defaults to `true` if neither this nor the registry function is set.

---@alias UID number
---Unique identifier for a control. Must be unique within a frame.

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

---@class ToolTip
---@field public text RichText The tooltip's text.
---A tooltip, which can be used to show additional information about a control.

---@class Meta
---@field public signal_change SignalChangeState The change state of the control's primary signal.
---Additional information about a placed control.

---@alias ControlReturnValue { primary: any, meta: Meta }

---@alias ControlType "label" | "button" | "toggle_button" | "carrousel_button" | "textbox" | "joystick" | "trackbar" | "listbox" | "scrollbar" | "combobox" | "menu" | "tabcontrol" | "numberbox" | "spinner" | "panel"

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

---@type { [string]: ControlRegistryEntry }
ugui.registry = {}

---Gets the basic visual state of a control.
---@param control Control The control.
---@return VisualState # The control's visual state.
ugui.get_visual_state = function(control)
    if control.is_enabled == false then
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

    ugui.internal.frame_in_progress = true
    ugui.internal.frame_index = ugui.internal.frame_index + 1
    ugui.internal.frame_start_time = os.clock()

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
    for i, e in ipairs(environment.key_events) do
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
    ugui.internal.current_parent = ugui.internal.scene_root
    ugui.internal.scene_node_order = 0
end

--- Ends the current frame.
ugui.end_frame = function()
    if not ugui.internal.frame_in_progress then
        error(
            "Tried to call end_frame() while a frame wasn't already in progress. Start a frame with begin_frame() before ending an in-progress one.")
    end

    -- 1. Z-Sorting pass
    ugui.internal.sort_scene()

    -- 2. Input processing pass
    ugui.internal.do_input_processing()

    -- 3. Event dispatching pass
    ugui.internal.dispatch_events()

    -- 4. Rendering pass
    local current_painter = painter.current()
    current_painter:save()
    current_painter:scale(ugui.internal.scale, ugui.internal.scale)

    ---@param control Control
    local function begin_control_rectangle_path(control)
        current_painter:begin_path()

        local rectangle = {
            x = control.rectangle.x,
            y = control.rectangle.y,
            w = control.rectangle.width,
            h = control.rectangle.height,
        }

        if control.border_radius then
            current_painter:round_rect(rectangle, math.min(control.border_radius.x, control.border_radius.y))
        else
            current_painter:rect(rectangle)
        end
    end

    ---@param control Control
    local function draw_control_background(control)
        local rectangle = control.rectangle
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

    ---@param control Control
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
        local entry = ugui.registry[node.type]

        ugui.internal.with_render_rect(control, function()
            local revert_styler_mixin = ugui.internal.apply_styler_mixin(control)

            local draw_start = os.clock()

            current_painter:save()
            current_painter:set_alpha(control.opacity or 1)
            draw_control_background(control)
            if entry.draw then
                entry.draw(control)
            end
            draw_control_stroke(control)
            current_painter:restore()

            ugui.internal.record_control_draw_time(control.uid, draw_start)

            revert_styler_mixin()

            ugui.internal.draw_debug_control_state(control)
        end)

        if control.clip_children then
            current_painter:save()
            current_painter:clip(ugui.internal.rect_to_painter_rect(ugui.internal.get_render_rect(control)))
        end

        for _, child in ipairs(node.children) do
            draw_scene_node(child)
        end

        if control.clip_children then
            current_painter:restore()
        end
    end

    for _, node in ipairs(ugui.internal.scene_root.children) do
        draw_scene_node(node)
    end

    ugui.internal.tooltip()

    ugui.internal.draw_debug_overlay()

    current_painter:restore()


    ugui.internal.scene_root.children = {}
    ugui.internal.current_parent = nil
    ugui.internal.last_control_rectangle = nil

    local frame_end_time = os.clock()
    ugui.internal.delta_time = frame_end_time - ugui.internal.frame_start_time
    ugui.internal.update_debug_frame_time(frame_end_time)
    ugui.internal.painter = nil
    ugui.internal.frame_in_progress = false
end

---Places a Control of the specified type.
---@param control Control The control.
---@param type ControlType | "" The control's type. If the type is `""`, no control will be placed, but the control data entry will be initialized.
---@param fn fun()? A callback invoked after placement. Controls placed by the callback become children of this control.
---@return ControlReturnValue? # The control's return value, or `nil` if the type is `""`.
ugui.control = function(control, type, fn)
    local function init_control_data(uid, render_rect)
        ugui.internal.control_data[uid] = {
            signal_change = ugui.signal_change_states.none,
            render_rect = render_rect or {x = 0, y = 0, width = 0, height = 0},
        }
    end

    if type == '' then
        init_control_data(control.uid)
        return nil
    end
    ---@cast type ControlType

    ---@type ControlRegistryEntry?
    local registry_entry = ugui.registry[type]

    if registry_entry == nil then
        error(string.format("Unknown control type '%s'", type))
    end

    local execution_start = os.clock()
    local return_value
    local render_rect = ugui.internal.compute_render_rect(control)
    local revert_styler_mixin = ugui.internal.apply_styler_mixin(control)

    local is_new_control = ugui.internal.control_data[control.uid] == nil
    if is_new_control then
        init_control_data(control.uid, render_rect)
    else
        ugui.internal.control_data[control.uid].render_rect = render_rect
    end

    local control_data = ugui.internal.control_data[control.uid]
    if is_new_control and registry_entry.setup then
        ugui.internal.with_render_rect(control, function()
            registry_entry.setup(control, control_data)
        end)
    end

    -- Run logic once to stabilize the return value for the first state.
    if is_new_control then
        return_value = ugui.internal.with_render_rect(control, function()
            return registry_entry.logic(control, control_data)
        end)
    end

    local stored_control_type = ugui.internal.control_types[control.uid]
    if stored_control_type then
        if stored_control_type.frame == ugui.internal.frame_index then
            error(string.format(
                'Attempted to show a control with uid %d, which is already in use! Note that some controls reserve more than one uid slot after them.',
                control.uid))
        elseif stored_control_type.type ~= type then
            error(string.format('Attempted to reuse UID %d of %s for %s.', control.uid,
                stored_control_type.type, type))
        end
    end

    if registry_entry.validate then
        registry_entry.validate(control)
    end

    -- Run logic pass immediately for the current frame so callers receive an up-to-date value instead of the previous frame's result.
    return_value = ugui.internal.with_render_rect(control, function()
        return registry_entry.logic(control, control_data)
    end)

    ugui.internal.record_control_execution_time(control.uid, execution_start)

    ugui.internal.scene_node_order = ugui.internal.scene_node_order + 1
    local scene_node = {
        control = control,
        type = type,
        parent = ugui.internal.current_parent or ugui.internal.scene_root,
        children = {},
        order = ugui.internal.scene_node_order,
    }
    local parent_node = scene_node.parent
    parent_node.children[#parent_node.children + 1] = scene_node
    ugui.internal.control_types[control.uid] = {
        type = type,
        frame = ugui.internal.frame_index,
    }

    if (not stored_control_type or stored_control_type.frame ~= ugui.internal.frame_index - 1) and registry_entry.added then
        ugui.internal.pending_added[#ugui.internal.pending_added + 1] = scene_node
    end

    revert_styler_mixin()

    if fn then
        local previous_parent = ugui.internal.current_parent
        ugui.internal.current_parent = scene_node
        local ok, error_message = pcall(fn)
        ugui.internal.current_parent = previous_parent
        if not ok then
            error(error_message, 0)
        end
    end

    return return_value
end
