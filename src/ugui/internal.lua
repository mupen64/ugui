--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class _UguiInternalSceneNode
---@field public control UguiControl
---@field public type string
---@field public parent _UguiInternalSceneNode|_UguiInternalSceneRoot
---@field public children _UguiInternalSceneNode[]
---@field public order integer
---@field public flex_rect UguiRect? Parent-assigned flex bounds relative to its content origin.
---@field public scroll_content_right number? Descendant right bound excluding this owner's scrollbar subtrees.
---@field public scroll_content_bottom number? Descendant bottom bound excluding this owner's scrollbar subtrees.


---@class _UguiInternalSceneRoot
---@field public children _UguiInternalSceneNode[]

---@class _UguiInternalControlState
---@field public type string The type last used with this UID.
---@field public frame integer The most recent frame in which this UID was placed.

---@class _UguiInternalControlData
---@field public render_rect UguiRect
---@field public desired_size UguiVector2?
---@field public ugui_padding_left number
---@field public ugui_padding_right number
---@field public ugui_padding_top number
---@field public ugui_padding_bottom number

local rich_text_icon_pattern = '%[icon:([^%]:]+)(:?)([^%]]*)%]'
local unpack_values = table.unpack or unpack
local function pack_values(...)
    return {n = select('#', ...), ...}
end

ugui.internal = {
    ---@type _UguiInternalSceneRoot
    scene_root = {children = {}},

    ---@type UguiCoreProperties?
    core_properties = nil,

    ---@type table<_UguiInternalResolvedUID, _UguiInternalSceneNode>
    ---Current scene nodes indexed by their control UID.
    scene_nodes_by_uid = {},

    ---@type (_UguiInternalSceneNode|_UguiInternalSceneRoot)?
    current_parent = nil,

    ---@type integer
    scene_node_order = 0,

    ---@type Painter
    painter = nil,

    ---@type table<_UguiInternalResolvedUID, _UguiInternalControlState>
    control_types = {},

    ---@type integer
    frame_index = 0,

    ---@type { frame: integer, fn: fun() }[]
    ---Callbacks queued for the end of a future frame.
    next_frame_callbacks = {},

    ---@type table<_UguiInternalResolvedUID, any>
    ---Map of control UIDs to their data.
    control_data = {},

    ---@type { owner_uid: UguiUID, items: UguiMenuItem[], position: UguiVector2, opened_frame: integer, focus_requested: boolean? }?
    ---The single currently open control context menu.
    context_menu_state = nil,

    ---Whether the current context-menu owner has been placed in this frame.
    context_menu_owner_seen = false,

    placing_reserved_uid = false,

    context_menu_uid = -1,
    tooltip_uid = -2,
    tooltip_label_uid = -3,

    ---@type table<_UguiInternalResolvedUID, number>
    ---Execution time, in seconds, accumulated for each control during the current frame.
    control_execution_times = {},

    ---@type table<_UguiInternalResolvedUID, number>
    ---Draw time, in seconds, accumulated for each control during the current frame.
    control_draw_times = {},

    ---@type table<_UguiInternalResolvedUID, number>
    ---Measure-pass time, in seconds, accumulated for each control during the current frame.
    control_measure_times = {},


    ---@type UguiEnvironment
    ---The environment for the current frame.
    environment = nil,

    ---@type UguiEnvironment
    ---The environment for the previous frame.
    previous_environment = nil,

    ---@type UguiVector2
    -- The position of the mouse the last time the primary button was pressed.
    mouse_down_position = {x = 0, y = 0},

    ---@type table<MouseButton, { uid: UguiUID, click_count: integer }>
    ---Controls pressed by each mouse button, retained until the corresponding release.
    mouse_down_controls = {},

    ---@type _UguiInternalSceneNode?
    ---The keyboard-focused node from before the most recent input-processing pass.
    previous_keyboard_captured_node = nil,

    ---@type _UguiInternalSceneNode?
    ---The most recently keyboard-focused node, retained across frame scene rebuilds.
    keyboard_captured_node = nil,

    ---@type UguiUID?
    ---The control hovered before the most recent input-processing pass.
    previous_hovered_control = nil,

    ---@type _UguiInternalSceneNode?
    ---The most recently hovered node, retained across frame scene rebuilds.
    hovered_node = nil,

    ---@type _UguiInternalSceneNode?
    ---The hovered node from before the most recent input-processing pass.
    previous_hovered_node = nil,


    ---@type UguiUID?
    ---The control that is currently capturing mouse inputs.
    mouse_captured_control = nil,

    ---@type UguiUID?
    ---The control that currently has keyboard focus.
    focused_control = nil,

    ---@type UguiUID?
    ---A control to focus during the next input-dispatch pass.
    pending_keyboard_focus_uid = nil,

    ---@type number
    ---The most recent time at which the hovered node changed, as returned by `os.clock`.
    hover_start_time = 0,

    ---@type number
    ---The global GUI scale for the current frame.
    scale = 1,

    ---Whether a frame is currently in progress.
    frame_in_progress = false,

    ---The `os.clock` timestamp captured at the start of the current frame.
    frame_start_time = 0,
    ---The duration of the most recently completed frame, in seconds.
    delta_time = 0,

    ---@type { t: number, dt: number }[]
    ---Recent frame durations used to compute the rolling debug frametime average.
    frame_times = {},

    ---@type number
    ---Average frame duration over the most recent second, in seconds.
    average_frame_time = 0,

    ---@type { t: number, sections: table<string, number> }[]
    ---Recent end_frame section durations used by the debug overlay.
    debug_end_frame_times = {},

    ---@type table<string, number>
    ---Current end_frame section durations, in seconds.
    debug_end_frame_sample = {},

    ---@type table<string, number>
    ---Smoothed one-second rolling averages of end_frame section durations, in seconds.
    average_debug_end_frame_times = {},

    ---@type { t: number, controls: table<_UguiInternalResolvedUID, { execution_time: number, draw_time: number, measure_time: number }> }[]
    ---Recent control timing samples used by the debug overlay.
    debug_control_time_samples = {},

    ---@type table<_UguiInternalResolvedUID, { execution_time: number, draw_time: number, measure_time: number }>
    ---Smoothed one-second rolling averages of per-control timings, in seconds.
    average_debug_control_times = {},

    ---The timestamp of the most recent debug timing smoothing update.
    debug_timing_average_updated_at = nil,

    ---The section selected in the debug timing pie, or nil for the Internals overview.
    debug_timing_view = nil,

    ---Whether debug control timing charts aggregate controls by type instead of UID.
    debug_control_time_group_by_type = true,

    ---Whether the debug timing panel is minimized.
    debug_panel_collapsed = false,

    ---UIDs reserved for the debug panel's scene controls.
    debug_overlay_control_uids = nil,

    ---@type table<string, integer>
    ---Cache of nineslice drawings. Only used after calling `ugui.apply_nineslice`.
    nineslice_draw_cache = {},

    ---@type table<string, PainterImage>
    image_cache = {},


    base_uids_per_control = function()
        return 0
    end,

    ---Queues a callback to run after the following frame has ended.
    ---@param fn fun() The callback to run.
    on_next_frame = function(fn)
        if type(fn) ~= 'function' then
            error('on_next_frame() expects a function.', 2)
        end
        local internal = ugui.internal
        internal.next_frame_callbacks[#internal.next_frame_callbacks + 1] = {
            frame = internal.frame_index + 1,
            fn = fn,
        }
    end,

    ---Runs callbacks whose scheduled frame has just completed.
    run_next_frame_callbacks = function()
        local internal = ugui.internal
        local due_callbacks = {}
        local pending_callbacks = {}
        for i = 1, #internal.next_frame_callbacks do
            local callback = internal.next_frame_callbacks[i]
            if callback.frame <= internal.frame_index then
                due_callbacks[#due_callbacks + 1] = callback.fn
            else
                pending_callbacks[#pending_callbacks + 1] = callback
            end
        end
        internal.next_frame_callbacks = pending_callbacks

        for i = 1, #due_callbacks do
            due_callbacks[i]()
        end
    end,

    ---Runs a callback with a temporary scene parent, then restores the previous parent.
    ---@param parent _UguiInternalSceneNode|_UguiInternalSceneRoot
    ---@param fn fun(): ...
    ---@return ...
    with_parent = function(parent, fn)
        local previous_parent = ugui.internal.current_parent
        ugui.internal.current_parent = parent
        local results = pack_values(fn())
        ugui.internal.current_parent = previous_parent
        return unpack_values(results, 1, results.n)
    end,

    ---@return boolean # Whether LMB was just pressed.
    is_mouse_just_down = function()
        for i = 1, #ugui.internal.environment.mouse_events do
            local event = ugui.internal.environment.mouse_events[i]
            if event.button == 0 and event.pressed then
                return true
            end
        end
        return false
    end,

    ---@return boolean # Whether LMB was just released.
    is_mouse_just_up = function()
        for i = 1, #ugui.internal.environment.mouse_events do
            local event = ugui.internal.environment.mouse_events[i]
            if event.button == 0 and not event.pressed then
                return true
            end
        end
        return false
    end,

    ---@return boolean # Whether the mouse wheel was just moved up.
    ---@deprecated Kept for external compat, do not use internally.
    is_mouse_wheel_up = function()
        return ugui.internal.environment._scroll_delta.y > 0
    end,

    ---@return boolean # Whether the mouse wheel was just moved down.
    ---@deprecated Kept for external compat, do not use internally.
    is_mouse_wheel_down = function()
        return ugui.internal.environment._scroll_delta.y < 0
    end,

    ---Checks whether the specified point lies inside the control's bounds, considering special cases such as the enabled state, hittest-free and offscreen regions.
    ---@param point UguiVector2 A point.
    ---@param control UguiControl A control.
    ---@return boolean # Whether the point lies inside the control.
    is_point_inside_control = function(point, control)
        local data<const> = ugui.internal.control_data[control._uid]
        if not data or not data.ugui_enabled then
            return false
        end
        local node = ugui.internal.find_node(control._uid)
        if not node or not ugui.internal.hittest_node(point, node) then
            return false
        end
        if point.x < 0 or point.x > ugui.internal.environment.window_size.x
            or point.y < 0 or point.y > ugui.internal.environment.window_size.y then
            return false
        end
        return true
    end,

    ---@param path string
    ---@return PainterImage
    image_from_path = function(path)
        local cached_image = ugui.internal.image_cache[path]
        if cached_image then
            return cached_image
        end

        local image, error_message = painter.load_image(path)
        if not image then
            error(error_message or ('failed to load background image: ' .. path), 2)
        end

        ugui.internal.image_cache[path] = image
        return image
    end,

    ---@param rect UguiRect
    ---@return PainterRect rect
    rect_to_painter_rect = function(rect)
        return {
            x = rect.x,
            y = rect.y,
            w = rect.width,
            h = rect.height,
        }
    end,




    ---Handles transitions between signal change state.
    ---@param signal_change_state UguiSignalChangeState The control's current signal change state.
    ---@param signal_changing boolean Whether the control's signal is changing.
    process_signal_changes = function(signal_change_state, signal_changing)
        if signal_change_state == ugui.signal_change_states.started then
            return ugui.signal_change_states.ongoing
        end

        if signal_change_state == ugui.signal_change_states.ended then
            return ugui.signal_change_states.none
        end

        if signal_change_state == ugui.signal_change_states.ongoing and signal_changing then
            return ugui.signal_change_states.ongoing
        end

        if signal_change_state == ugui.signal_change_states.ongoing and not signal_changing then
            return ugui.signal_change_states.ended
        end

        if signal_change_state == ugui.signal_change_states.none and signal_changing then
            return ugui.signal_change_states.started
        end

        if signal_change_state == ugui.signal_change_states.none and not signal_changing then
            return ugui.signal_change_states.none
        end

        assert(false, string.format('Got unexpected signal change state %s and changing %s combination',
            tostring(signal_change_state), tostring(signal_changing)))
    end,


    ---Parses rich text into content segments.
    ---@param text UguiRichText The rich text to parse.
    ---@return _UguiInternalRichTextSegment[] # The content segments.
    parse_rich_text = function(text)
        local segments = {}
        local text_length = #text

        local last_pos = 1
        while true do
            local first, last, icon_name, _, color = text:find(rich_text_icon_pattern, last_pos)
            if not first then break end
            if first > last_pos then
                segments[#segments + 1] = {type = 'text', value = text:sub(last_pos, first - 1)}
            end
            segments[#segments + 1] = {type = 'icon', value = icon_name, color = color ~= '' and color or nil}
            last_pos = last + 1
        end

        if last_pos <= text_length then
            local remaining_text = text:sub(last_pos)
            if remaining_text ~= '' then
                segments[#segments + 1] = {type = 'text', value = remaining_text}
            end
        end

        return segments
    end,


    ---Does core input processing work, such as control capture/hover/click state management.
    do_input_processing = function()
        ---@type UguiControl?
        local clicked_control = nil

        local mouse_captured_control = ugui.internal.find_node(ugui.internal.mouse_captured_control)
        local keyboard_captured_control = ugui.internal.find_node(ugui.internal.focused_control)
        ugui.internal.previous_keyboard_captured_node = keyboard_captured_control
            or ugui.internal.keyboard_captured_node

        if mouse_captured_control and not ugui.internal.control_data[mouse_captured_control.control._uid].ugui_enabled then
            mouse_captured_control = nil
        end
        if keyboard_captured_control and not ugui.internal.control_data[keyboard_captured_control.control._uid].ugui_enabled then
            keyboard_captured_control = nil
        end

        local prev_hovered_control = ugui.internal.hovered_node and ugui.internal.hovered_node.control._uid or nil
        local hovered_control = nil
        ugui.internal.previous_hovered_control = prev_hovered_control
        ugui.internal.previous_hovered_node = ugui.internal.hovered_node

        ugui.internal.foreach_scene_node(function(entry)
            local control = entry.control
            local effective_hittestable = control.hittestable ~= false

            -- Determine the clicked control if we haven't already
            if clicked_control == nil and effective_hittestable then
                if ugui.internal.is_mouse_just_down() then
                    if ugui.internal.hittest_node(ugui.internal.mouse_down_position, entry) then
                        clicked_control = control
                        keyboard_captured_control = entry
                        mouse_captured_control = entry
                    end
                end
            end

            -- Determine the hovered control if we haven't already
            if hovered_control == nil and effective_hittestable then
                if ugui.internal.hittest_node(ugui.internal.environment.mouse_position, entry) then
                    hovered_control = entry

                    if control._uid ~= prev_hovered_control then
                        ugui.internal.hover_start_time = os.clock()
                    end
                end
            end
        end, true)

        -- Context menu.
        for i = 1, #ugui.internal.environment.mouse_events do
            local mouse_event = ugui.internal.environment.mouse_events[i]
            if mouse_event.button == 1 and mouse_event.pressed then
                local point = {
                    x = mouse_event.x / ugui.internal.scale,
                    y = mouse_event.y / ugui.internal.scale,
                }
                local target_node
                ugui.internal.foreach_scene_node(function(entry)
                    if entry.control.hittestable ~= false and ugui.internal.hittest_node(point, entry) then
                        target_node = entry
                        return false
                    end
                end, true)

                local target = target_node and target_node.control
                if target and ugui.internal.control_data[target._uid].ugui_enabled and type(target.context_menu) == 'table'
                    and #target.context_menu > 0 and target._uid ~= ugui.internal.context_menu_uid then
                    ugui.internal.context_menu_state = {
                        owner_uid = target._uid,
                        items = target.context_menu,
                        position = point,
                        opened_frame = ugui.internal.frame_index,
                    }
                    local menu_data = ugui.internal.control_data[ugui.internal.context_menu_uid]
                    if menu_data then
                        menu_data.dismissed = 0
                        menu_data.hovered_path = {}
                    end
                else
                    ugui.internal.context_menu_state = nil
                end
            end
        end

        -- Clear the mouse captured control if we released the mouse
        if ugui.internal.is_mouse_just_up() then
            mouse_captured_control = nil
        end

        -- If we have a captured control, the hovered control must be locked to that as well.
        if mouse_captured_control ~= nil then
            hovered_control = mouse_captured_control
        end

        -- If the clicked control is disabled, we clear it now at the end of input processing, effectively "swallowing" the click.
        if clicked_control then
            local clicked_node = ugui.internal.find_node(clicked_control._uid)
            if clicked_node and not ugui.internal.control_data[clicked_control._uid].ugui_enabled then
                clicked_control = nil
            end
        end

        -- If we click outside of any control, we reset mouse and keyboard capture.
        if ugui.internal.is_mouse_just_down() and clicked_control == nil then
            mouse_captured_control = nil
            keyboard_captured_control = nil
        end


        -- Clear hovered control if it's disabled
        if hovered_control and not ugui.internal.control_data[hovered_control.control._uid].ugui_enabled then
            hovered_control = nil
        end

        -- Clear mouse captured control if it's disabled
        if mouse_captured_control and not ugui.internal.control_data[mouse_captured_control.control._uid].ugui_enabled then
            mouse_captured_control = nil
        end

        -- Clear keyboard captured control if it's disabled
        if keyboard_captured_control and not ugui.internal.control_data[keyboard_captured_control.control._uid].ugui_enabled then
            keyboard_captured_control = nil
        end

        ugui.internal.mouse_captured_control = mouse_captured_control and mouse_captured_control.control._uid or nil
        ugui.internal.focused_control = keyboard_captured_control and keyboard_captured_control.control._uid or nil
        ugui.internal.keyboard_captured_node = keyboard_captured_control
        ugui.internal.hovered_node = hovered_control

        local context_menu_state = ugui.internal.context_menu_state
        if context_menu_state and context_menu_state.opened_frame < ugui.internal.frame_index
            and not ugui.internal.context_menu_owner_seen then
            ugui.internal.context_menu_state = nil
        end
    end,

    ---Dispatches an event through the capture and bubble phases for a target node.
    ---@param event any
    ---@param target_node _UguiInternalSceneNode
    ---@param screen_position UguiVector2?
    dispatch_event = function(event, target_node, screen_position)
        if not target_node then
            return
        end

        local path = {}
        ---@type any
        local node = target_node
        while node and node ~= ugui.internal.scene_root do
            path[#path + 1] = node
            node = node.parent
        end

        event.target = target_node.control
        event.target_data = ugui.internal.control_data[target_node.control._uid]
        event.current = target_node.control
        event.current_data = ugui.internal.control_data[target_node.control._uid]

        local function invoke_handler(current_node, capture)
            local control = current_node.control
            event.current = control
            event.current_data = ugui.internal.control_data[control._uid]
            if screen_position then
                local position = ugui.internal.normalize_point({x = screen_position.x, y = screen_position.y}, control)
                local rectangle = ugui.internal.control_data[control._uid].render_rect
                ---@diagnostic disable-next-line: inject-field
                event.position = {x = position.x - rectangle.x, y = position.y - rectangle.y}
            end
            local handler = control['on' .. event.type .. (capture and 'capture' or '')]
            if handler then
                handler(event)
            end
        end

        for i = #path, 1, -1 do
            invoke_handler(path[i], true)
            if event.handled then
                return
            end
        end

        for i = 1, #path do
            invoke_handler(path[i], false)
            if event.handled then
                return
            end
        end
    end,

    ---Dispatches input events to their relevant controls.
    dispatch_input_events = function()
        local internal = ugui.internal
        local environment = internal.environment

        local function find_mouse_target(point)
            local target
            internal.foreach_scene_node(function(node)
                if internal.control_data[node.control._uid].ugui_enabled and node.control.hittestable ~= false and internal.hittest_node(point, node) then
                    target = node
                    return false
                end
            end, true)
            return target
        end

        local function make_event(event_type, target, properties, screen_position, cancelable)
            if not target then
                return
            end
            ---@type any
            local event = properties or {}
            event.type = event_type
            event.target = target.control
            event.current = target.control
            event.cancelable = cancelable == true
            event.handled = false
            event.cancelled = false
            internal.dispatch_event(event, target, screen_position)

            -- Special handling: if control doesnt handle a scroll, we try with its built-in scrollbars :D
            if event_type == 'wheel' and not event.handled then
                local node = target
                while node and node ~= internal.scene_root do
                    local control = node.control
                    if rawget(control, '_ugui_scrollbar_owner_uid') == nil then
                        local y_scrollbar = internal.find_node(internal.child_uid(control, -2))
                        local has_y_scrollbar = y_scrollbar
                            and rawget(y_scrollbar.control, '_ugui_scrollbar_owner_uid') == control._uid
                            and y_scrollbar.control.hittestable == true

                        local function try_scrollbar(scrollbar_node)
                            if scrollbar_node and scrollbar_node.control._uid ~= target.control._uid then
                                internal.dispatch_event(event, scrollbar_node, screen_position)
                            end
                            return event.handled
                        end

                        if event.delta.y ~= 0 and has_y_scrollbar and try_scrollbar(y_scrollbar) then
                            return
                        end

                        if event.delta.x ~= 0 then
                            local x_scrollbar = internal.find_node(internal.child_uid(control, -1))
                            local has_x_scrollbar = x_scrollbar
                                and rawget(x_scrollbar.control, '_ugui_scrollbar_owner_uid') == control._uid
                                and x_scrollbar.control.hittestable == true
                            if has_x_scrollbar and try_scrollbar(x_scrollbar) then
                                return
                            end
                        end
                    end
                    node = node.parent
                end
            end
        end

        local function mouse_properties(source)
            return {
                ctrl = source.ctrl or false,
                alt = source.alt or false,
                shift = source.shift or false,
                meta = source.meta or false,
            }
        end

        local previous_focus = internal.previous_keyboard_captured_node
        local current_focus = internal.find_node(internal.focused_control)
        local requested_focus = internal.pending_keyboard_focus_uid
            and internal.find_node(internal.pending_keyboard_focus_uid)
        internal.pending_keyboard_focus_uid = nil

        local had_primary_mouse_down = false
        for i = 1, #environment.mouse_events do
            local source = environment.mouse_events[i]
            if source.button == 0 and source.pressed then
                local point = {x = source.x / internal.scale, y = source.y / internal.scale}
                current_focus = find_mouse_target(point)
                had_primary_mouse_down = true
            end
        end
        if requested_focus and not had_primary_mouse_down then
            current_focus = requested_focus
        end
        internal.focused_control = current_focus and current_focus.control._uid or nil
        internal.keyboard_captured_node = current_focus

        local transition_focus = previous_focus
        if requested_focus and (not transition_focus or transition_focus.control._uid ~= requested_focus.control._uid) then
            if transition_focus then
                make_event('focuslost', transition_focus, {}, nil, false)
            end
            make_event('focus', requested_focus, {}, nil, false)
            transition_focus = requested_focus
        end
        if transition_focus and (not current_focus or transition_focus.control._uid ~= current_focus.control._uid) then
            make_event('focuslost', transition_focus, {}, nil, false)
        end
        if current_focus and (not transition_focus or transition_focus.control._uid ~= current_focus.control._uid) then
            make_event('focus', current_focus, {}, nil, false)
        end

        for i = 1, #environment.mouse_events do
            local source = environment.mouse_events[i]
            local point = {x = source.x / internal.scale, y = source.y / internal.scale}
            local target = find_mouse_target(point)
            local button = source.button
            local click_count = source.triple_click and 3 or source.double_click and 2 or 1

            if button ~= nil and source.pressed then
                local properties = mouse_properties(source)
                properties.button = button
                properties.click_count = click_count
                make_event('mousedown', target, properties, point, true)
                if target then
                    internal.mouse_down_controls[button] = {uid = target.control._uid, click_count = click_count}
                else
                    internal.mouse_down_controls[button] = nil
                end
            elseif button ~= nil and source.pressed == false then
                local pressed = internal.mouse_down_controls[button]
                local pressed_node = pressed and internal.find_node(pressed.uid)
                local release_target = pressed_node or target
                local properties = mouse_properties(source)
                properties.button = button
                properties.click_count = pressed and pressed.click_count or click_count
                make_event('mouseup', release_target, properties, point, true)

                if pressed_node and internal.control_data[pressed_node.control._uid].ugui_enabled and internal.hittest_node(point, pressed_node) then
                    make_event('click', pressed_node, properties, point, true)
                end
                internal.mouse_down_controls[button] = nil
            end

            if source.x_wheel ~= nil or source.y_wheel ~= nil then
                local properties = mouse_properties(source)
                properties.delta = {
                    x = source.x_wheel and internal.sign(source.x_wheel) or 0,
                    y = source.y_wheel and internal.sign(source.y_wheel) or 0,
                }
                make_event('wheel', target, properties, point, true)
            end
        end

        if #environment.mouse_events == 0 and
            (environment._scroll_delta.x ~= 0 or environment._scroll_delta.y ~= 0) then
            local point = environment.mouse_position
            make_event('wheel', find_mouse_target(point), {
                ctrl = false,
                alt = false,
                shift = false,
                meta = false,
                delta = {x = environment._scroll_delta.x, y = environment._scroll_delta.y},
            }, point, true)
        end

        local previous_mouse = internal.previous_environment.mouse_position
        local current_mouse = environment.mouse_position
        local mouse_moved = previous_mouse.x ~= current_mouse.x or previous_mouse.y ~= current_mouse.y
        local mouse_target = internal.find_node(internal.mouse_captured_control)
            or internal.hovered_node
        if mouse_moved then
            make_event('mousemove', mouse_target, {
                ctrl = false,
                alt = false,
                shift = environment.shift or false,
                meta = false,
            }, current_mouse, true)
        end

        local previous_hovered = internal.previous_hovered_node
        local current_hovered = internal.hovered_node
        if previous_hovered and (not current_hovered or previous_hovered.control._uid ~= current_hovered.control._uid) then
            make_event('mouseleave', previous_hovered, {
                ctrl = false,
                alt = false,
                shift = environment.shift or false,
                meta = false,
            }, previous_mouse, false)
        end
        if current_hovered and (not previous_hovered or previous_hovered.control._uid ~= current_hovered.control._uid) then
            make_event('mouseenter', current_hovered, {
                ctrl = false,
                alt = false,
                shift = environment.shift or false,
                meta = false,
            }, current_mouse, false)
        end

        if current_focus then
            for i = 1, #environment.key_events do
                local source = environment.key_events[i]
                local properties = {
                    ctrl = source.ctrl or false,
                    alt = source.alt or false,
                    shift = source.shift or false,
                    meta = source.meta or false,
                }
                if source.text then
                    properties.text = source.text
                    make_event('text', current_focus, properties, nil, true)
                elseif source.pressed then
                    properties.keycode = source.keycode2 or source.keycode
                    properties.is_repeat = source['repeat'] or false
                    make_event('keydown', current_focus, properties, nil, true)
                elseif source.pressed == false then
                    properties.keycode = source.keycode2 or source.keycode
                    make_event('keyup', current_focus, properties, nil, true)
                end
            end
        end
    end,

    ---Measures rich text.
    ---@param text UguiRichText? The rich text.
    ---@param plaintext boolean? Whether rich formatting is disabled.
    ---@param font_name string? The font name, or the painter's fallback.
    ---@param font_size number? The font size, or the painter's fallback.
    ---@param icon_size number The icon size.
    ---@return UguiVector2 # The intrinsic size.
    measure_rich_text = function(text, plaintext, font_name, font_size, icon_size)
        if not text then
            return {x = 0, y = 0}
        end

        local style = {family = font_name, size = font_size}
        if plaintext or text:find('[', 1, true) == nil then
            local size = painter.measure_text(text, style)
            return {x = size.w, y = size.h}
        end

        local width, height = 0, 0
        local last_pos = 1
        while true do
            local first, last = text:find(rich_text_icon_pattern, last_pos)
            local text_end = first and first - 1 or #text
            if text_end >= last_pos then
                local size = painter.measure_text(text:sub(last_pos, text_end), style)
                width = width + size.w
                if size.h > height then height = size.h end
            end
            if not first then break end
            width = width + icon_size
            if icon_size > height then height = icon_size end
            last_pos = last + 1
        end
        return {x = width, y = height}
    end,

    ---Computes the segment data of rich text.
    ---@param text UguiRichText The rich text.
    ---@param plaintext boolean? Whether the text is drawn without rich formatting. If nil, false is assumed.
    ---@param font_name string The font name to use for the text.
    ---@param font_size number The font size to use for the text.
    ---@param icon_size number The icon size.
    ---@return { segment_data: { segment: _UguiInternalRichTextSegment, rectangle: UguiRect }[], size: UguiVector2  } # The computed rich text segment data.
    compute_rich_text = function(text, plaintext, font_name, font_size, icon_size)
        if not text then
            return {segment_data = {}, size = {x = 0, y = 0}}
        end
        if text:find('[', 1, true) == nil then plaintext = true end

        if plaintext then
            local size = painter.measure_text(text, {family = font_name, size = font_size})
            return {
                segment_data = {
                    segment = {
                        type = 'text',
                        value = text,
                    },
                    rectangle = {
                        x = 0,
                        y = 0,
                        width = size.w,
                        height = size.h,
                    },
                },
                size = {
                    x = size.w,
                    y = size.h,
                },
            }
        end

        local segment_data = {}
        local x = 0
        local max_height = 0

        local segments = ugui.internal.parse_rich_text(text)

        -- 1. Compute untranslated (relative to {0,0}) and horizontally stacked rectangles for all segments.
        for i = 1, #segments do
            local segment = segments[i]
            local width
            local height

            if segment.type == 'icon' then
                width = icon_size
                height = icon_size
            elseif segment.type == 'text' then
                local size = painter.measure_text(segment.value, {family = font_name, size = font_size})
                width = size.w
                height = size.h
            else
                error(string.format("Unknown segment type '%s' encountered in measure_rich_text.", segment.type))
            end

            segment_data[#segment_data + 1] = {
                segment = segment,
                rectangle = {
                    x = x,
                    y = 0,
                    width = width,
                    height = height,
                },
            }
            x = x + width
            if height > max_height then
                max_height = height
            end
        end

        -- 2. Normalize all segments to the same max height.
        for i = 1, #segment_data do
            segment_data[i].rectangle.height = max_height
        end

        local total_width = x

        return {
            segment_data = segment_data,
            size = {
                x = total_width,
                y = max_height,
            },
        }
    end,

    ---@class _UguiInternalDrawRichTextParams
    ---@field rectangle UguiRect The rich text's bounds.
    ---@field align_x UguiAlignment? The rich text's horizontal alignment inside the rectangle. If nil, the default is assumed.
    ---@field align_y UguiAlignment? The rich text's vertical alignment inside the rectangle. If nil, the default is assumed.
    ---@field text UguiRichText The rich text.
    ---@field color UguiColorSource The rich text's color. If a rich text segment contains a color, it is used instead.
    ---@field plaintext boolean Whether the text is drawn without rich formatting.
    ---@field font_name string The font name to use for the text.
    ---@field font_size number The font size to use for the text.
    ---@field icon_size number The rich-text icon size.
    ---@field wrap boolean? Whether the text wraps at the rectangle's edges. If nil, false is assumed.
    ---@field fit boolean? Whether the rich text is scaled down to fit the rectangle. If nil, false is assumed.
    ---@field clip boolean? Whether the text is clipped to the rectangle. If nil, false is assumed.
    ---@field text_antialiased boolean? Whether the text is anti-aliased. If nil, true is assumed.

    ---Draws rich text with the specified parameters.
    ---@param params _UguiInternalDrawRichTextParams
    draw_rich_text = function(params)
        local rectangle = params.rectangle
        local align_x = params.align_x
        local align_y = params.align_y
        local text = params.text
        local color = params.color
        local plaintext = params.plaintext
        local font_name = params.font_name
        local font_size = params.font_size
        local wrap = params.wrap
        local fit = params.fit
        local clip = params.clip
        local text_antialiased = params.text_antialiased ~= false
        local icon_size = params.icon_size

        align_x = align_x or ugui.alignment.center
        align_y = align_y or ugui.alignment.center

        local clip_painter
        if clip then
            clip_painter = ugui.internal.painter
            clip_painter:save()
            clip_painter:clip(ugui.internal.rect_to_painter_rect(rectangle))
        end

        -- Plain text does not need rich-text parsing, whether forced or inferred from the content.
        if plaintext or text:find('[', 1, true) == nil then
            local p = ugui.internal.painter
            p:begin_path()
            p:text(text, ugui.internal.rect_to_painter_rect(rectangle), {
                family = font_name,
                size = font_size,
                weight = 400,
                slant = 'normal',
                fit = fit or false,
                wrap = wrap and 'word' or 'none',
                align_x = align_x == ugui.alignment.center and 'center' or
                    align_x == ugui.alignment['end'] and 'right' or
                    align_x == ugui.alignment.stretch and 'justify' or 'left',
                align_y = align_y == ugui.alignment.center and 'center' or
                    align_y == ugui.alignment['end'] and 'bottom' or 'top',
                antialiased = text_antialiased,
                overflow = 'visible',
                clip = false,
            })
            p:fill(ugui.internal.color_source_to_painter_color(color))
            if clip_painter then
                clip_painter:restore()
            end
            return
        end

        -- 1. Compute rich text segment data
        local computed = ugui.internal.compute_rich_text(text, plaintext, font_name, font_size, icon_size)
        local segment_data = computed.segment_data
        local total_width = computed.size.x

        if fit and total_width > 0 and computed.size.y > 0 then
            local scale = math.min(1, rectangle.width / total_width, rectangle.height / computed.size.y)
            if scale < 1 then
                font_size = font_size * scale
                total_width = total_width * scale
                for i = 1, #segment_data do
                    local data = segment_data[i]
                    data.rectangle.x = data.rectangle.x * scale
                    data.rectangle.width = data.rectangle.width * scale
                    data.rectangle.height = data.rectangle.height * scale
                end
            end
        end

        -- 2. Translate all segments to match the specified alignments
        if align_x == ugui.alignment.start then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.x = data.rectangle.x + rectangle.x
            end
        elseif align_x == ugui.alignment.center then
            local x_offset = rectangle.x + (rectangle.width - total_width) / 2
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.x = data.rectangle.x + x_offset
            end
        elseif align_x == ugui.alignment['end'] then
            local x_offset = rectangle.x + rectangle.width - total_width
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.x = data.rectangle.x + x_offset
            end
        end

        if align_y == ugui.alignment.start then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.y = data.rectangle.y + rectangle.y
            end
        elseif align_y == ugui.alignment.center then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.y = data.rectangle.y + rectangle.y + rectangle.height / 2 - data.rectangle.height / 2
            end
        elseif align_y == ugui.alignment['end'] then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.y = data.rectangle.y + rectangle.y + rectangle.height - data.rectangle.height
            end
        end

        -- 3. Draw the segments
        for i = 1, #segment_data do
            local data = segment_data[i]
            if data.segment.type == 'icon' then
                ugui.draw_icon(data.rectangle, data.segment.color or color,
                    data.segment.value)
            end
            if data.segment.type == 'text' then
                local p = ugui.internal.painter
                p:begin_path()
                p:text(data.segment.value, {
                    x = data.rectangle.x,
                    y = data.rectangle.y - 1,
                    w = data.rectangle.width + 1,
                    h = data.rectangle.height + 1,
                }, {
                    family = font_name,
                    size = font_size,
                    weight = 400,
                    slant = 'normal',
                    align_x = 'left',
                    align_y = 'top',
                    antialiased = text_antialiased,
                    overflow = 'clip',
                    clip = true,
                })
                p:fill(ugui.internal.color_source_to_painter_color(color))
            end
        end
        if clip_painter then
            clip_painter:restore()
        end
    end,
}


local reserved_control_uids = {
    [ugui.internal.context_menu_uid] = true,
    [ugui.internal.tooltip_uid] = true,
    [ugui.internal.tooltip_label_uid] = true,
}

---@param control UguiControl
ugui.internal.place_tooltip = function(control)
    if control.tooltip and ugui.internal.hovered_node
        and control._uid == ugui.internal.hovered_node.control._uid
        and os.clock() - ugui.internal.hover_start_time >= ugui.tooltip_style.delay then
        local padding = ugui.tooltip_style.padding
        local font_name = ugui.internal.resolve_prop(control, 'font_name')
        local font_size = ugui.internal.resolve_prop(control, 'font_size')
        local plaintext = ugui.internal.resolve_prop(control, 'plaintext')
        local icon_size = ugui.internal.resolve_prop(control, 'icon_size')
        local text_antialiased = ugui.internal.resolve_prop(control, 'text_antialiased')
        local text_width = 0
        local text_height = 0
        local lines = {}
        local text = control.tooltip:gsub('\r\n?', '\n')
        for line in (text .. '\n'):gmatch('(.-)\n') do
            local size = ugui.internal.compute_rich_text(line, plaintext,
                font_name, font_size, icon_size).size
            local height = math.max(size.y, icon_size)
            text_width = math.max(text_width, size.x)
            text_height = text_height + height
            lines[#lines + 1] = {text = line, height = height}
        end
        local window_size = ugui.internal.environment.window_size
        local w = math.min(text_width + padding * 2, window_size.x)
        local h = math.min(text_height + padding * 2, window_size.y)
        local x = ugui.internal.environment.mouse_position.x
        local y = ugui.internal.environment.mouse_position.y + ugui.menu_base.menu_item_height
        if y + h > window_size.y then
            y = y - ugui.menu_base.menu_item_height * 2 - h
        end

        ugui.internal.placing_reserved_uid = true
        ugui.portal({}, function()
            ugui.panel({
                uid = ugui.internal.tooltip_uid,
                x = math.max(0, math.min(x, window_size.x - w)),
                y = math.max(0, math.min(y, window_size.y - h)),
                w = w,
                h = h,
                fill = ugui.menu_base.menu_back_color,
                stroke = ugui.menu_base.menu_border_color,
                text_color = ugui.menu_base.menu_item_text_color,
                text_antialiased = text_antialiased,
                font_name = font_name,
                font_size = font_size,
                plaintext = plaintext,
                icon_size = icon_size,
                z_index = math.huge,
            }, function()
                ugui.label({
                    uid = ugui.internal.tooltip_label_uid,
                    x = padding,
                    y = padding,
                    w = w - padding * 2,
                    h = text_height,
                    text = control.tooltip,
                    plaintext = plaintext,
                    align_x = ugui.alignment.start,
                    draw = function(label)
                        local render_rect = ugui.internal.control_data[label._uid].render_rect
                        local y = render_rect.y
                        for i = 1, #lines do
                            local line = lines[i]
                            ugui.internal.draw_rich_text({
                                rectangle = {
                                    x = render_rect.x,
                                    y = y,
                                    width = render_rect.width,
                                    height = line.height,
                                },
                                align_x = ugui.alignment.start,
                                align_y = ugui.alignment.center,
                                text = line.text,
                                color = ugui.menu_base.menu_item_text_color,
                                plaintext = plaintext,
                                font_name = font_name,
                                font_size = font_size,
                                text_antialiased = text_antialiased,
                                icon_size = icon_size,
                            })
                            y = y + line.height
                        end
                    end,
                })
            end)
        end)
        ugui.internal.placing_reserved_uid = false
    end
end

---@param control UguiControl
---@param control_data UguiControlData
---@param return_value _UguiInternalControlReturnValue
ugui.internal.place_context_menu = function(control, control_data, return_value)
    local context_menu_state = ugui.internal.context_menu_state
    if control._uid ~= ugui.internal.context_menu_uid and context_menu_state
        and context_menu_state.owner_uid == control._uid then
        local items = control.context_menu
        if not control_data.ugui_enabled or type(items) ~= 'table' or #items == 0 then
            ugui.internal.context_menu_state = nil
        else
            ugui.internal.context_menu_owner_seen = true
            ugui.internal.placing_reserved_uid = true
            ---@type any
            local context_menu = {
                uid = ugui.internal.context_menu_uid,
                x = context_menu_state.position.x,
                y = context_menu_state.position.y,
                items = items,
                z_index = math.huge,
            }
            local menu_result
            ugui.portal({}, function()
                menu_result = ugui.menu(context_menu)
            end)
            ugui.internal.placing_reserved_uid = false

            if not context_menu_state.focus_requested then
                context_menu_state.focus_requested = true
                ugui.internal.pending_keyboard_focus_uid = ugui.internal.context_menu_uid
            end
            return_value.meta.context_menu_result = menu_result
            if menu_result.item ~= nil then
                ugui.internal.pending_keyboard_focus_uid = context_menu_state.owner_uid
            end
            if menu_result.item ~= nil or menu_result.dismissed then
                ugui.internal.context_menu_state = nil
            end
        end
    end
end

---Places a control internally.
---@param control UguiControl The control.
---@param control_type string The control's type.
---@param fn fun()? A callback invoked after placement. Controls placed by the callback become children of this control.
---@param initialize_data fun(control: UguiControl, data: UguiControlData)? Initializes control-specific data on first placement.
---@return _UguiInternalControlReturnValue # The control's return value.
ugui.internal.control = function(control, control_type, fn, initialize_data)
    do
        ugui.internal.validate_many({
            {'UguiControl', control},
            {'non-empty string', control_type},
            {'function?', fn},
            {'function?', initialize_data},
        })
        local previous_node = ugui.internal.scene_nodes_by_uid[control._uid]
        if previous_node and previous_node.control == control then
            error('Attempted to show the same control table more than once in a frame; use a separate table for each placement.', 2)
        end
        control._uid = ugui.internal.resolve_uid(control.uid)
        ugui.internal.validate('boolean', ugui.internal.resolve_prop(control, 'text_antialiased'))

        if reserved_control_uids[control._uid] and not ugui.internal.placing_reserved_uid then
            error('UIDs -1, -2, and -3 are reserved for internal controls.', 2)
        end
        local stored_control_type = ugui.internal.control_types[control._uid]
        if stored_control_type then
            if stored_control_type.frame == ugui.internal.frame_index then
                error(string.format(
                    'Attempted to show a control with uid %s, which is already in use! Local identifiers must be unique among siblings.',
                    control._uid))
            elseif stored_control_type.type ~= control_type then
                error(string.format('Attempted to reuse UID %s of %s for %s.', control._uid,
                    stored_control_type.type, control_type))
            end
        end
    end

    control.x = control.x or 0
    control.y = control.y or 0
    control.w = control.w or ugui.auto()
    control.h = control.h or ugui.auto()

    local parent_node = ugui.internal.current_parent or ugui.internal.scene_root
    control.w = ugui._prepare_dimension(control, 'w')
    control.h = ugui._prepare_dimension(control, 'h')
    control.x = ugui._prepare_position(control, 'x')
    control.y = ugui._prepare_position(control, 'y')


    local execution_start = ugui.DEBUG and os.clock()
    local return_value

    local is_new_control = ugui.internal.control_data[control._uid] == nil
    if is_new_control then
        ugui.internal.control_data[control._uid] = {
            signal_change = ugui.signal_change_states.none,
            render_rect = {x = 0, y = 0, width = 0, height = 0},
            ugui_scroll_x = 0,
            ugui_scroll_y = 0,
        }
    end

    local control_data = ugui.internal.control_data[control._uid]
    local parent_enabled<const> = not parent_node.control
        or ugui.internal.control_data[parent_node.control._uid].ugui_enabled
    control_data.ugui_enabled = control.is_enabled ~= false and parent_enabled
    control_data.render_rect = control_data.render_rect or {x = 0, y = 0, width = 0, height = 0}
    control._render_rect = control_data.render_rect
    ugui.internal.prepare_transition(control)
    if is_new_control and initialize_data then
        initialize_data(control, control_data)
    end

    -- Run the control logic once to stabilize the return value for the first state.
    if is_new_control and control.logic then
        control.logic(control, control_data)
    end


    if control.logic then
        control.logic(control, control_data)
    end
    return_value = {
        primary = control_data.primary,
        meta = {
            signal_change = control_data.signal_change,
        },
    }

    if execution_start then
        ugui.internal.record_control_execution_time(control._uid, execution_start)
    end

    ugui.internal.scene_node_order = ugui.internal.scene_node_order + 1
    local scene_node = {
        control = control,
        type = control_type,
        parent = parent_node,
        children = {},
        order = ugui.internal.scene_node_order,

    }
    parent_node.children[#parent_node.children + 1] = scene_node
    ugui.internal.scene_nodes_by_uid[control._uid] = scene_node
    ugui.internal.control_types[control._uid] = {
        type = control_type,
        frame = ugui.internal.frame_index,
    }

    if fn then
        local previous_parent = ugui.internal.current_parent
        ugui.internal.current_parent = scene_node
        fn()
        ugui.internal.current_parent = previous_parent
    end

    -- Keep shorthand inputs intact so padding can be recomputed when a control is reused.
    local p, px, py = control.p, control.px, control.py
    control_data.ugui_padding_left = p or px or control.pl or 0
    control_data.ugui_padding_right = p or px or control.pr or 0
    control_data.ugui_padding_top = p or py or control.pt or 0
    control_data.ugui_padding_bottom = p or py or control.pb or 0

    local function place_overflow_scrollbar(axis, uid_offset)
        local is_horizontal = axis == 'x'
        local has_overflow
        local has_perpendicular_overflow
        if is_horizontal then
            has_overflow = control_data.ugui_scroll_has_x
            has_perpendicular_overflow = control_data.ugui_scroll_has_y
        else
            has_overflow = control_data.ugui_scroll_has_y
            has_perpendicular_overflow = control_data.ugui_scroll_has_x
        end
        local thickness = ugui.scrollbar_base.scrollbar_thickness
        local rectangle = control_data.render_rect
        local content_size = is_horizontal
            and (control_data.ugui_scroll_content_width or rectangle.width)
            or (control_data.ugui_scroll_content_height or rectangle.height)
        local corner_inset = is_horizontal and has_perpendicular_overflow and thickness or 0
        local track_length = math.max(0,
            (is_horizontal and rectangle.width or rectangle.height) - corner_inset)
        local bar_length = has_overflow and track_length or 0
        local bar_thickness = has_overflow and math.min(thickness, is_horizontal and rectangle.height or rectangle.width) or 0
        local value_key = is_horizontal and 'ugui_scroll_x' or 'ugui_scroll_y'
        local lines = math.max(math.ceil(content_size), 1)
        local page_count = math.max(math.floor(track_length), 1)
        local max_line = math.max(lines - page_count, 0)
        local line = has_overflow
            and math.floor(ugui.internal.clamp(control_data[value_key] or 0, 0, 1) * max_line + 0.5)
            or 0
        local bar_line = ugui.scrollbar({
            uid = ugui.internal.child_uid(control, -uid_offset),
            x = is_horizontal and 0 or math.max(0, rectangle.width - bar_thickness),
            y = is_horizontal and math.max(0, rectangle.height - bar_thickness) or 0,
            w = is_horizontal and bar_length or bar_thickness,
            h = is_horizontal and bar_thickness or bar_length,
            line = line,
            lines = lines,
            line_size = 1,
            hittestable = has_overflow == true,
            z_index = math.huge,
            _ugui_scrollbar_owner_uid = control._uid,
            _ugui_scrollbar_axis = axis,
        })
        control_data[value_key] = max_line > 0 and bar_line / max_line or 0
    end

    if control.x_overflow == 'scroll' then
        ugui.internal.with_parent(scene_node, function()
            place_overflow_scrollbar('x', 1)
        end)
    end
    if control.y_overflow == 'scroll' then
        ugui.internal.with_parent(scene_node, function()
            place_overflow_scrollbar('y', 2)
        end)
    end

    ugui.internal.place_tooltip(control)

    ugui.internal.place_context_menu(control, control_data, return_value)

    return return_value
end
