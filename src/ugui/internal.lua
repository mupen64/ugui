--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class SceneNode
---@field public control Control
---@field public type string
---@field public parent SceneNode|SceneRoot
---@field public children SceneNode[]
---@field public order integer
---@field public is_enabled boolean The control's effective enabled state, including its ancestors.

---@class SceneRoot
---@field public children SceneNode[]

---@class ControlState
---@field public type string The type last used with this UID.
---@field public frame integer The most recent frame in which this UID was placed.

ugui.internal = {
    ---@type SceneRoot
    scene_root = {children = {}},

    ---@type (SceneNode|SceneRoot)?
    current_parent = nil,

    ---@type integer
    scene_node_order = 0,

    ---@type Painter
    painter = nil,

    ---@type table<UID, ControlState>
    control_types = {},

    ---@type SceneNode[]
    pending_added = {},

    ---@type integer
    frame_index = 0,

    ---@type table<UID, any>
    ---Map of control UIDs to their data.
    control_data = {},

    ---@type table<UID, number>
    ---Execution time, in seconds, accumulated for each control during the current frame.
    control_execution_times = {},

    ---@type table<UID, number>
    ---Draw time, in seconds, accumulated for each control during the current frame.
    control_draw_times = {},


    ---@type Environment
    ---The environment for the current frame.
    environment = nil,

    ---@type Environment
    ---The environment for the previous frame.
    previous_environment = nil,

    ---@type UguiVector2
    -- The position of the mouse the last time the primary button was pressed.
    mouse_down_position = {x = 0, y = 0},

    ---@type UID?
    ---The control that was clicked this frame.
    clicked_control = nil,

    ---@type UID?
    ---The control that was double-clicked this frame.
    doubleclicked_control = nil,

    ---@type UID?
    ---The control that was triple-clicked this frame.
    tripleclicked_control = nil,

    ---@type UID?
    ---The control that is being hovered over.
    hovered_control = nil,

    ---@type UID?
    ---The control that is currently capturing mouse inputs.
    mouse_captured_control = nil,

    ---@type UID?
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

    ---@type table<string, integer>
    ---Cache of nineslice drawings. Only used after calling `ugui.apply_nineslice`.
    nineslice_draw_cache = {},

    ---@type table<string, PainterImage>
    image_cache = {},


    ---Dispatches events related to controls in the scene.
    dispatch_events = function()
        local pending_added = ugui.internal.pending_added
        ugui.internal.pending_added = {}

        for _, value in ipairs(pending_added) do
            local registry_entry = ugui.registry[value.type]
            if registry_entry.added then
                registry_entry.added(value.control, ugui.internal.control_data[value.control.uid])
            end
        end
    end,


    ---@return boolean # Whether LMB was just pressed.
    is_mouse_just_down = function()
        local value = ugui.internal.environment.is_primary_down and
            not ugui.internal.previous_environment.is_primary_down
        return value and true or false
    end,

    ---@return boolean # Whether LMB was just released.
    is_mouse_just_up = function()
        local value = not ugui.internal.environment.is_primary_down and
            ugui.internal.previous_environment.is_primary_down
        return value and true or false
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
    ---@param control Control A control.
    ---@return boolean # Whether the control is effectively enabled.
    is_control_enabled = function(control)
        if control.is_enabled == false then
            return false
        end

        local node = ugui.internal.find_node(control.uid)
        if node then
            return node.is_enabled ~= false
        end

        local parent = ugui.internal.current_parent
        return parent == nil or parent == ugui.internal.scene_root or parent.is_enabled ~= false
    end,

    ---Checks whether the specified point lies inside the control's bounds, considering special cases such as the enabled state, hittest-free and offscreen regions.
    ---@param point UguiVector2 A point.
    ---@param control Control A control.
    ---@return boolean # Whether the point lies inside the control.
    is_point_inside_control = function(point, control)
        if not ugui.internal.is_control_enabled(control) then
            return false
        end
        local node = ugui.internal.find_node(control.uid)
        if node then
            if not ugui.internal.is_point_inside_scene_node(point, node) then
                return false
            end
        elseif not ugui.internal.point_in_rect(point, ugui.internal.get_render_rect(control)) then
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
    ---@param control Control The control.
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
    ---@param signal_change_state SignalChangeState The control's current signal change state.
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

        -- Find hovered control
        ugui.internal.foreach_scene_node(function(node)
            if node.control.uid == ugui.internal.hovered_control then
                ugui.internal.with_render_rect(node.control, function()
                    ugui.standard_styler.draw_tooltip(node.control, {
                        x = ugui.internal.environment.mouse_position.x,
                        y = ugui.internal.environment.mouse_position.y,
                    })
                end)
                return false
            end
        end)
    end,

    ---Parses rich text into content segments.
    ---@param text RichText The rich text to parse.
    ---@return RichTextSegment[] # The content segments.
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

    ---Computes the effective value of a control property, respecting instance-level
    ---overrides, registry-level defaults, and a fallback default.
    ---@param control Control
    ---@param registry_entry ControlRegistryEntry
    ---@param prop_name string
    ---@param get_default fun(): any
    ---@return any
    compute_prop = function(control, registry_entry, prop_name, get_default)
        if control[prop_name] ~= nil then
            return control[prop_name]
        elseif registry_entry[prop_name] ~= nil then
            return registry_entry[prop_name](control)
        end
        return get_default()
    end,

    ---Does core input processing work, such as control capture/hover/click state management.
    do_input_processing = function()
        ---@type Control?
        local clicked_control = nil
        ---@type Control?
        local doubleclicked_control = nil
        ---@type Control?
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

        ugui.internal.foreach_scene_node(function(entry)
            local control = entry.control
            local registry_entry = ugui.registry[entry.type]

            local effective_hittestable = ugui.internal.compute_prop(control, registry_entry, 'hittestable', function() return true end)

            -- Determine the clicked control if we haven't already
            if clicked_control == nil and effective_hittestable then
                if ugui.internal.is_mouse_just_down() then
                    if ugui.internal.is_point_inside_scene_node(ugui.internal.mouse_down_position, entry) then
                        clicked_control = control
                        keyboard_captured_control = entry
                        mouse_captured_control = entry
                    end
                end
            end

            -- Determine the hovered control if we haven't already
            if ugui.internal.hovered_control == nil and effective_hittestable then
                if ugui.internal.is_point_inside_scene_node(ugui.internal.environment.mouse_position, entry) then
                    ugui.internal.hovered_control = control.uid

                    if ugui.internal.hovered_control ~= prev_hovered_control then
                        ugui.internal.hover_start_time = os.clock()
                    end
                end
            end
        end, true)

        -- Clear the mouse captured control if we released the mouse
        if not ugui.internal.environment.is_primary_down then
            mouse_captured_control = nil
        end

        -- If we have a captured control, the hovered control must be locked to that as well.
        if mouse_captured_control ~= nil then
            ugui.internal.hovered_control = mouse_captured_control.control.uid
        end

        -- If the clicked control is disabled, we clear it now at the end of input processing, effectively "swallowing" the click.
        if clicked_control then
            local clicked_node = ugui.internal.find_node(clicked_control.uid)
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
        for _, mouse_event in ipairs(ugui.internal.environment.mouse_events) do
            local target
            if mouse_event.double_click or mouse_event.triple_click then
                ugui.internal.foreach_scene_node(function(entry)
                    local effective_hittestable = ugui.internal.compute_prop(
                        entry.control,
                        ugui.registry[entry.type],
                        'hittestable',
                        function() return true end
                    )
                    if effective_hittestable and
                        ugui.internal.is_point_inside_scene_node({x = mouse_event.x, y = mouse_event.y}, entry) then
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
        ugui.internal.foreach_scene_node(function(node)
            local control = node.control
            if control.uid == ugui.internal.hovered_control
                and not node.is_enabled then
                ugui.internal.hovered_control = nil
            end
        end)

        -- Clear mouse captured control if it's disabled
        if mouse_captured_control and not mouse_captured_control.is_enabled then
            mouse_captured_control = nil
        end

        -- Clear keyboard captured control if it's disabled
        if keyboard_captured_control and not keyboard_captured_control.is_enabled then
            keyboard_captured_control = nil
        end

        ugui.internal.mouse_captured_control = mouse_captured_control and mouse_captured_control.control.uid or nil
        ugui.internal.keyboard_captured_control = keyboard_captured_control and keyboard_captured_control.control.uid or
            nil
        ugui.internal.clicked_control = clicked_control and clicked_control.uid or nil
        ugui.internal.doubleclicked_control = doubleclicked_control and doubleclicked_control.uid or nil
        ugui.internal.tripleclicked_control = tripleclicked_control and tripleclicked_control.uid or nil
    end,
}

---Places a control internally.
---@param control Control The control.
---@param type string The control's type. If the type is `""`, no control will be placed, but the control data entry will be initialized.
---@param fn fun()? A callback invoked after placement. Controls placed by the callback become children of this control.
---@return ControlReturnValue? # The control's return value, or `nil` if the type is `""`.
local control_impl = function(control, type, fn)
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
    local parent_node = ugui.internal.current_parent or ugui.internal.scene_root
    local scene_node = {
        control = control,
        type = type,
        parent = parent_node,
        children = {},
        order = ugui.internal.scene_node_order,
        is_enabled = control.is_enabled ~= false
            and (parent_node == ugui.internal.scene_root or parent_node.is_enabled ~= false),
    }
    parent_node.children[#parent_node.children + 1] = scene_node
    ugui.internal.control_types[control.uid] = {
        type = type,
        frame = ugui.internal.frame_index,
    }

    if (not stored_control_type or stored_control_type.frame ~= ugui.internal.frame_index - 1) and registry_entry.added then
        ugui.internal.pending_added[#ugui.internal.pending_added + 1] = scene_node
    end

    if fn then
        local previous_parent = ugui.internal.current_parent
        ugui.internal.current_parent = scene_node
        local ok, error_message = pcall(fn)
        ugui.internal.current_parent = previous_parent
        if not ok then
            revert_styler_mixin()
            error(error_message, 0)
        end
    end

    revert_styler_mixin()

    return return_value
end

ugui.internal.control = control_impl
