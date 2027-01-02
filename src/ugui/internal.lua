--
-- Copyright (c) 2027, Mupen64 Organization (https://mupen64.com)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class _UguiInternalSceneNode
---@field public control UguiControl
---@field public type string
---@field public parent _UguiInternalSceneNode|_UguiInternalSceneRoot
---@field public children _UguiInternalSceneNode[]
---@field public sorted_children _UguiInternalSceneNode[]?
---@field public order integer
---@field public is_enabled boolean The control's effective enabled state, including its ancestors.
---@field public exiting boolean? Whether this is a non-interactive retained exit visual.
---@field public visual_state UguiVisualState? The last live visual state, preserved for retained exit visuals.
---@field public transition_shell boolean? Whether only this node's geometry and clipping remain for descendant exits.
---@field public scroll_x number? Horizontal content offset in pixels.
---@field public scroll_y number? Vertical content offset in pixels.
---@field public overflow_range_x number? Horizontal scroll range in pixels.
---@field public overflow_range_y number? Vertical scroll range in pixels.
---@field public overflow_wheel_y_consumed boolean? Whether this node used the current frame's vertical wheel input.
---@field public overflow_viewport {width: number, height: number}? Content viewport excluding scrollbars.
---@field public transform_generation integer? Input pass generation of the cached world transform.
---@field public world_sx number?
---@field public world_sy number?
---@field public world_tx number?
---@field public world_ty number?

---@class _UguiInternalSceneRoot
---@field public children _UguiInternalSceneNode[]
---@field public sorted_children _UguiInternalSceneNode[]?

---@class _UguiInternalControlState
---@field public type string The type last used with this resolved UguiUID.
---@field public frame integer The most recent frame in which this resolved UguiUID was placed.

---@type _UguiInternalSceneNode[]
local scene_node_pool = {}

local unpack_values = table.unpack or unpack
local function pack_values(...)
    return {n = select('#', ...), ...}
end

ugui.internal = {
    ---@type _UguiInternalSceneRoot
    scene_root = {children = {}},

    ---@type table<UguiResolvedUID, _UguiInternalSceneNode>
    ---Current scene nodes indexed by their control's resolved UguiUID.
    scene_nodes_by_uid = {},

    ---@type (_UguiInternalSceneNode|_UguiInternalSceneRoot)?
    current_parent = nil,

    ---@type integer
    scene_node_order = 0,

    ---Releases live scene nodes after transition snapshots have been saved.
    release_scene_nodes = function()
        for i = 1, ugui.internal.scene_node_order do
            local node = scene_node_pool[i]
            local children = node.children
            for j = #children, 1, -1 do
                children[j] = nil
            end
            node.control, node.parent, node.sorted_children = nil, nil, nil
            if node.overflow_viewport then
                node.overflow_viewport = nil
                node.overflow_range_x, node.overflow_range_y = nil, nil
                node.overflow_wheel_y_consumed = nil
            end
        end
    end,

    ---@type Painter
    painter = nil,

    ---@type table<UguiResolvedUID, _UguiInternalControlState>
    control_types = {},

    ---@type integer
    frame_index = 0,

    ---@type table<UguiResolvedUID, any>
    ---Map of control UIDs to their data.
    control_data = {},

    ---@type { owner_uid: UguiResolvedUID, items: UguiMenuItem[], position: UguiVector2, opened_frame: integer }?
    ---The single currently open control context menu.
    context_menu_state = nil,

    ---Whether the current context-menu owner has been placed in this frame.
    context_menu_owner_seen = false,

    ---Whether the internal control with UguiUID -1 is being placed for a context menu.
    context_menu_placing = false,

    ---Reserved UguiUID for the global context menu control.
    context_menu_uid = -1,

    ---@type table<UguiResolvedUID, number>
    ---Execution time, in seconds, accumulated for each control during the current frame.
    control_execution_times = {},

    ---@type table<UguiResolvedUID, number>
    ---Draw time, in seconds, accumulated for each control during the current frame.
    control_draw_times = {},


    ---Whether the primary mouse button is held, maintained from mouse events.
    is_primary_down = false,

    ---@type UguiEnvironment
    ---The environment for the current frame.
    environment = nil,

    ---@type UguiEnvironment
    ---The environment for the previous frame.
    previous_environment = nil,

    ---@type UguiVector2
    -- The position of the mouse the last time the primary button was pressed.
    mouse_down_position = {x = 0, y = 0},

    ---@type UguiResolvedUID?
    ---The control that was clicked this frame.
    clicked_control = nil,

    ---@type UguiResolvedUID?
    ---The control that was double-clicked this frame.
    doubleclicked_control = nil,

    ---@type UguiResolvedUID?
    ---The control that was triple-clicked this frame.
    tripleclicked_control = nil,

    ---@type UguiResolvedUID?
    ---The control that is being hovered over.
    hovered_control = nil,

    ---@type UguiResolvedUID?
    wheel_hovered_control = nil,

    ---@type UguiResolvedUID?
    ---The control that is currently capturing mouse inputs.
    mouse_captured_control = nil,

    ---@type UguiResolvedUID?
    ---The control that is currently capturing keyboard inputs. Synonymous to a "focused" control.
    keyboard_captured_control = nil,

    ---@type number
    ---The most recent time at which `hovered_control` changed, as returned by `os.clock`.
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

    ---@type { t: number, controls: table<UguiResolvedUID, { execution_time: number, draw_time: number }> }[]
    ---Recent control timing samples used by the debug overlay.
    debug_control_time_samples = {},

    ---@type table<UguiResolvedUID, { execution_time: number, draw_time: number }>
    ---Smoothed one-second rolling averages of per-control timings, in seconds.
    average_debug_control_times = {},

    ---The timestamp of the most recent debug timing smoothing update.
    debug_timing_average_updated_at = nil,

    ---The section selected in the debug timing pie, or nil for the Internals overview.
    debug_timing_view = nil,

    ---Whether debug control timing charts aggregate controls by type instead of UguiUID.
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

    ---@type PainterImage?
    ---A full-brightness 256x256 color wheel, shared by all controls.
    colorpicker_circle_image = nil,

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

    default_get_return_value = function()
        return nil, {signal_change = ugui.signal_change_states.none}
    end,

    ---@param event MouseEventArgs
    ---@return boolean
    is_primary_press = function(event)
        return event.button == 0 and (event.pressed == true
            or (event.pressed == nil and (event.double_click == true or event.triple_click == true)))
    end,

    ---@return boolean # Whether LMB was just pressed.
    is_mouse_just_down = function()
        for _, event in ipairs(ugui.internal.environment.mouse_events) do
            if ugui.internal.is_primary_press(event) then
                return true
            end
        end
        return false
    end,

    ---@return boolean # Whether LMB was just released.
    is_mouse_just_up = function()
        for _, event in ipairs(ugui.internal.environment.mouse_events) do
            if event.button == 0 and event.pressed == false then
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

    ---Checks whether the control is enabled, including its enabled ancestors.
    ---@param control UguiControl A control.
    ---@return boolean # Whether the control is effectively enabled.
    is_control_enabled = function(control)
        if control.is_enabled == false then
            return false
        end

        local node = ugui.internal.find_node(control._uid)
        if node then
            return node.is_enabled ~= false
        end

        local parent = ugui.internal.current_parent
        return parent == nil or parent == ugui.internal.scene_root or parent.is_enabled ~= false
    end,

    ---Checks whether the specified point lies inside the control's bounds, considering special cases such as the enabled state, hittest-free and offscreen regions.
    ---@param point UguiVector2 A point.
    ---@param control UguiControl A control.
    ---@return boolean # Whether the point lies inside the control.
    is_point_inside_control = function(point, control)
        if not ugui.internal.is_control_enabled(control) then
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

    ---Gets the caret index for the specified relative x position in a textbox.
    ---Considers font_size and font_name, as provided by the styler.
    ---@param text string The textbox's text.
    ---@param scroll_offset integer The 1-based scroll offset.
    ---@param relative_x number The x position relative to the textbox's left edge.
    ---@return integer The caret index.
    get_caret_index = function(text, scroll_offset, relative_x)
        local font_size = ugui.standard_styler.params.font_size
        local font_name = ugui.standard_styler.params.font_name
        local first_visible_index = math.max(1, scroll_offset)
        local visible_text = text:sub(first_visible_index)
        local hit = painter.hittest_text_position(
            visible_text,
            relative_x - ugui.standard_styler.params.textbox.padding.x,
            0,
            {
                family = font_name,
                size = font_size,
            },
            {
                wrap = 'none',
                clip = false,
            }
        )
        return hit.index + first_visible_index - 1
    end,

    ---Applies a control's styler mixin if it has one.
    ---@param control UguiControl The control.
    ---@return function # A function which reverts the styler mixin application when called.
    apply_styler_mixin = function(control)
        if not control.styler_mixin then
            return function() end
        end

        -- If there's a styler mixin, we merge it into the control's rendering params.
        local rollback = ugui.internal.deep_merge(control.styler_mixin, ugui.standard_styler.params)

        -- Revert the styler mixin.
        return function()
            rollback()
        end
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

        ugui.internal.assert(false, string.format('Got unexpected signal change state %s and changing %s combination',
            tostring(signal_change_state), tostring(signal_changing)))
    end,

    ---Shows the tooltip for the currently hovered control.
    tooltip = function()
        if ugui.internal.hovered_control == nil then
            return
        end
        if (os.clock() - ugui.internal.hover_start_time) < ugui.standard_styler.params.tooltip.delay then
            return
        end

        local hovered_node = ugui.internal.find_node(ugui.internal.hovered_control)
        if hovered_node then
            ugui.standard_styler.draw_tooltip(hovered_node.control, {
                x = ugui.internal.environment.mouse_position.x,
                y = ugui.internal.environment.mouse_position.y,
            })
        end
    end,

    ---Parses rich text into content segments.
    ---@param text UguiRichText The rich text to parse.
    ---@return UguiRichTextSegment[] # The content segments.
    parse_rich_text = function(text)
        local segments = {}
        local pattern = '(.-)%[icon:([^%]:]+)(:?)([^%]]*)%]'
        local text_length = #text

        local last_pos = 1
        for before_text, icon_name, color_prefix, color in text:gmatch(pattern) do
            if before_text ~= '' then
                segments[#segments + 1] = {type = 'text', value = before_text}
            end
            color = color or ''
            local color_length = #color
            ---@type any
            local resolved_color = color
            if color:find('.') then
                -- The color is a path in standard_styler.params
                local result = ugui.standard_styler.params
                for key in color:gmatch('([^%.]+)') do
                    result = result and result[key]
                end
                resolved_color = result
            end
            segments[#segments + 1] = {type = 'icon', value = icon_name, color = resolved_color ~= '' and resolved_color or nil}
            color_prefix = color_prefix or ''
            last_pos = last_pos + #before_text + 7 + #icon_name + #color_prefix + color_length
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
        ugui.internal.begin_input_transform_cache()

        ---@type UguiControl?
        local clicked_control = nil
        ---@type UguiControl?
        local doubleclicked_control = nil
        ---@type UguiControl?
        local tripleclicked_control = nil

        local mouse_captured_control = ugui.internal.find_node(ugui.internal.mouse_captured_control)
        local keyboard_captured_control = ugui.internal.find_node(ugui.internal.keyboard_captured_control)

        if mouse_captured_control and not mouse_captured_control.is_enabled then
            mouse_captured_control = nil
        end
        if keyboard_captured_control and not keyboard_captured_control.is_enabled then
            keyboard_captured_control = nil
        end

        local prev_hovered_control = ugui.internal.hovered_control
        ugui.internal.hovered_control = nil
        ugui.internal.wheel_hovered_control = nil

        local mouse_just_down = ugui.internal.is_mouse_just_down()

        ugui.internal.foreach_scene_node(function(entry)
            local control = entry.control
            -- Whether the mouse is over this node. Nil until something needs to know, then shared by the checks below.
            local under_mouse
            local effective_hittestable = control.hittestable ~= false

            local wheel_hittestable = effective_hittestable
                or (entry.overflow_range_x or 0) > 0 or (entry.overflow_range_y or 0) > 0
            if ugui.internal.wheel_hovered_control == nil and wheel_hittestable then
                under_mouse = ugui.internal.hittest_node(ugui.internal.environment.mouse_position, entry, true)
                if under_mouse then
                    ugui.internal.wheel_hovered_control = control._uid
                end
            end

            -- Determine the clicked control if we haven't already
            if clicked_control == nil and effective_hittestable then
                if mouse_just_down then
                    if ugui.internal.hittest_node(ugui.internal.mouse_down_position, entry, true) then
                        clicked_control = control
                        keyboard_captured_control = entry
                        mouse_captured_control = entry
                    end
                end
            end

            -- Determine the hovered control if we haven't already
            if ugui.internal.hovered_control == nil and effective_hittestable then
                if under_mouse == nil then
                    under_mouse = ugui.internal.hittest_node(ugui.internal.environment.mouse_position, entry, true)
                end
                if under_mouse then
                    ugui.internal.hovered_control = control._uid

                    if ugui.internal.hovered_control ~= prev_hovered_control then
                        ugui.internal.hover_start_time = os.clock()
                    end
                end
            end

            -- Stop once there is nothing left to find.
            if ugui.internal.hovered_control ~= nil and ugui.internal.wheel_hovered_control ~= nil
                and (clicked_control ~= nil or not mouse_just_down) then
                return false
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
                    if entry.control.hittestable ~= false and ugui.internal.hittest_node(point, entry, true) then
                        target_node = entry
                        return false
                    end
                end, true)

                local target = target_node and target_node.control
                if target and target_node.is_enabled and type(target.context_menu) == 'table'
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
        if not ugui.internal.is_primary_down then
            mouse_captured_control = nil
        end

        -- If we have a captured control, the hovered control must be locked to that as well.
        if mouse_captured_control ~= nil then
            ugui.internal.hovered_control = mouse_captured_control.control._uid
            ugui.internal.wheel_hovered_control = mouse_captured_control.control._uid
        end

        -- If the clicked control is disabled, we clear it now at the end of input processing, effectively "swallowing" the click.
        if clicked_control then
            local clicked_node = ugui.internal.find_node(clicked_control._uid)
            if clicked_node and not clicked_node.is_enabled then
                clicked_control = nil
            end
        end

        -- If we click outside of any control, we reset mouse and keyboard capture.
        if ugui.internal.is_mouse_just_down() and clicked_control == nil then
            mouse_captured_control = nil
            keyboard_captured_control = nil
        end

        -- Resolve double- and triple-click events against the topmost hit-testable control.
        for i = 1, #ugui.internal.environment.mouse_events do
            local mouse_event = ugui.internal.environment.mouse_events[i]
            local target
            if mouse_event.double_click or mouse_event.triple_click then
                ugui.internal.foreach_scene_node(function(entry)
                    local effective_hittestable = entry.control.hittestable ~= false
                    if effective_hittestable and
                        ugui.internal.hittest_node({x = mouse_event.x, y = mouse_event.y}, entry, true) then
                        if entry.is_enabled then
                            target = entry.control
                        end
                        return false
                    end
                end, true)
            end
            if mouse_event.double_click and target then
                doubleclicked_control = target
            end
            if mouse_event.triple_click and target then
                tripleclicked_control = target
            end
        end

        -- Clear hovered control if it's disabled
        local hovered_node = ugui.internal.find_node(ugui.internal.hovered_control)
        if hovered_node and not hovered_node.is_enabled then
            ugui.internal.hovered_control = nil
        end

        -- Clear mouse captured control if it's disabled
        if mouse_captured_control and not mouse_captured_control.is_enabled then
            mouse_captured_control = nil
        end

        -- Clear keyboard captured control if it's disabled
        if keyboard_captured_control and not keyboard_captured_control.is_enabled then
            keyboard_captured_control = nil
        end

        ugui.internal.mouse_captured_control = mouse_captured_control and mouse_captured_control.control._uid or nil
        ugui.internal.keyboard_captured_control = keyboard_captured_control and keyboard_captured_control.control._uid or
            nil
        ugui.internal.clicked_control = clicked_control and clicked_control._uid or nil
        ugui.internal.doubleclicked_control = doubleclicked_control and doubleclicked_control._uid or nil
        ugui.internal.tripleclicked_control = tripleclicked_control and tripleclicked_control._uid or nil

        local context_menu_state = ugui.internal.context_menu_state
        if context_menu_state and context_menu_state.opened_frame < ugui.internal.frame_index
            and not ugui.internal.context_menu_owner_seen then
            ugui.internal.context_menu_state = nil
        end
    end,
}

---Places a control internally.
---@param control UguiControl The control.
---@param control_type string The control's type.
---@param fn fun()? A callback invoked after placement. Controls placed by the callback become children of this control.
---@param initialize_data fun(control: UguiControl, data: any)? Initializes control-specific data on first placement.
---@return any primary The control's primary value.
---@return UguiMeta meta Placement metadata.
local control_impl = function(control, control_type, fn, initialize_data)
    ugui.internal.assert(control_type ~= '', 'empty control_type is no longer allowed')
    local previous_node = ugui.internal.scene_nodes_by_uid[control._uid]
    if previous_node and previous_node.control == control then
        error('Attempted to show the same control table more than once in a frame; use a separate table for each placement.', 2)
    end
    control._uid = ugui.internal.resolve_uid(control.uid)
    if control._uid == ugui.internal.context_menu_uid and not ugui.internal.context_menu_placing then
        error('UguiUID -1 is reserved for the global context menu.', 2)
    end

    local get_return_value = control.get_return_value

    local execution_start = ugui.DEBUG and os.clock()
    control._render_rect = ugui.internal.compute_render_rect(control)
    ugui.internal.prepare_transition(control)
    local revert_styler_mixin = control.styler_mixin and ugui.internal.apply_styler_mixin(control)

    local control_data = ugui.internal.control_data[control._uid]
    local is_new_control = control_data == nil
    if is_new_control then
        control_data = {
            signal_change = ugui.signal_change_states.none,
        }
        ugui.internal.control_data[control._uid] = control_data
        if initialize_data then
            initialize_data(control, control_data)
        end
    end

    if control_type == 'listbox' then
        control_data.ugui_overflow_layout = ugui.internal.measure_overflow(control, control_type)
    end

    -- Run the control callback once to stabilize the return value for the first state.
    if is_new_control and get_return_value then
        get_return_value(control, control_data)
    end

    local stored_control_type = ugui.internal.control_types[control._uid]
    if stored_control_type then
        if stored_control_type.frame == ugui.internal.frame_index then
            error(string.format(
                'Attempted to show a control with uid %s, which is already in use at this hierarchy level!',
                control._uid))
        elseif stored_control_type.type ~= control_type then
            error(string.format('Attempted to reuse UguiUID %s of %s for %s.', control._uid,
                stored_control_type.type, control_type))
        end
    end

    -- Run the control callback immediately so callers receive an up-to-date value instead of the previous frame's result.
    local primary, meta = (get_return_value or ugui.internal.default_get_return_value)(control, control_data)

    if execution_start then
        ugui.internal.record_control_execution_time(control._uid, execution_start)
    end

    local parent_node = ugui.internal.current_parent or ugui.internal.scene_root
    local x_mode, y_mode = ugui.internal.get_overflow_modes(control, control_type)
    local scroll_x = x_mode == ugui.overflow.scroll and (control_data.overflow_scroll_x or 0) or 0
    local scroll_y = y_mode == ugui.overflow.scroll and (control_data.overflow_scroll_y or 0) or 0
    local is_enabled = control.is_enabled ~= false
        and (parent_node == ugui.internal.scene_root or parent_node.is_enabled ~= false)

    local order = ugui.internal.scene_node_order + 1
    local scene_node = scene_node_pool[order]
    if not scene_node then
        scene_node = {order = order, children = {}}
        scene_node_pool[order] = scene_node
    end
    scene_node.control = control
    scene_node.type = control_type
    scene_node.parent = parent_node
    scene_node.scroll_x = scroll_x
    scene_node.scroll_y = scroll_y
    scene_node.is_enabled = is_enabled

    ugui.internal.scene_node_order = order
    parent_node.children[#parent_node.children + 1] = scene_node
    parent_node.sorted_children = nil
    ugui.internal.scene_nodes_by_uid[control._uid] = scene_node
    if stored_control_type then
        stored_control_type.frame = ugui.internal.frame_index
    else
        ugui.internal.control_types[control._uid] = {type = control_type, frame = ugui.internal.frame_index}
    end

    if fn then
        local previous_parent = ugui.internal.current_parent
        ugui.internal.current_parent = scene_node
        local ok, error_message = pcall(fn)
        ugui.internal.current_parent = previous_parent
        if not ok then
            if revert_styler_mixin then
                revert_styler_mixin()
            end
            error(error_message, 0)
        end

        -- The callback can change the parent's overflow modes.
        x_mode, y_mode = ugui.internal.get_overflow_modes(control, control_type)
    end

    if x_mode == ugui.overflow.scroll or y_mode == ugui.overflow.scroll then
        ugui.internal.layout_overflow(scene_node, x_mode, y_mode)
    end

    local context_menu_state = ugui.internal.context_menu_state
    if control._uid ~= ugui.internal.context_menu_uid and context_menu_state
        and context_menu_state.owner_uid == control._uid then
        local items = control.context_menu
        if not ugui.internal.is_control_enabled(control) or type(items) ~= 'table' or #items == 0 then
            ugui.internal.context_menu_state = nil
        else
            ugui.internal.context_menu_owner_seen = true
            local previous_parent = ugui.internal.current_parent
            ugui.internal.current_parent = ugui.internal.scene_root
            ugui.internal.context_menu_placing = true
            local ok, menu_result = pcall(ugui.menu, {
                uid = ugui.internal.context_menu_uid,
                rectangle = {
                    x = context_menu_state.position.x,
                    y = context_menu_state.position.y,
                },
                items = items,
                z_index = math.huge,
            })
            ugui.internal.context_menu_placing = false
            ugui.internal.current_parent = previous_parent
            if not ok then
                if revert_styler_mixin then
                    revert_styler_mixin()
                end
                error(menu_result, 0)
            end

            meta.context_menu_result = menu_result
            if menu_result.item ~= nil or menu_result.dismissed then
                ugui.internal.context_menu_state = nil
            end
        end
    end

    if revert_styler_mixin then
        revert_styler_mixin()
    end

    return primary, meta
end

ugui.internal.control = control_impl
