--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class SceneNode
---@field public control UguiControl
---@field public type string
---@field public parent SceneNode|SceneRoot
---@field public children SceneNode[]
---@field public sorted_children SceneNode[]?
---@field public order integer
---@field public is_enabled boolean The control's effective enabled state, including its ancestors.

---@class SceneRoot
---@field public children SceneNode[]
---@field public sorted_children SceneNode[]?

---@class ControlState
---@field public type string The type last used with this UID.
---@field public frame integer The most recent frame in which this UID was placed.

local unpack_values = table.unpack or unpack
local function pack_values(...)
    return {n = select('#', ...), ...}
end

ugui.internal = {
    ---@type SceneRoot
    scene_root = {children = {}},

    ---The user-owned root control providing inherited properties to scene-root controls.
    root_control = nil,

    ---@type table<UID, SceneNode>
    ---Current scene nodes indexed by their control UID.
    scene_nodes_by_uid = {},

    ---@type (SceneNode|SceneRoot)?
    current_parent = nil,

    ---@type integer
    scene_node_order = 0,

    ---@type Painter
    painter = nil,

    ---@type table<UID, ControlState>
    control_types = {},

    ---@type integer
    frame_index = 0,

    ---@type table<UID, any>
    ---Map of control UIDs to their data.
    control_data = {},

    ---@type { owner_uid: UID, items: MenuItem[], position: UguiVector2, opened_frame: integer }?
    ---The single currently open control context menu.
    context_menu_state = nil,

    ---Whether the current context-menu owner has been placed in this frame.
    context_menu_owner_seen = false,

    placing_reserved_uid = false,

    context_menu_uid = -1,
    tooltip_uid = -2,
    tooltip_label_uid = -3,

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

    ---@type { t: number, sections: table<string, number> }[]
    ---Recent end_frame section durations used by the debug overlay.
    debug_end_frame_times = {},

    ---@type table<string, number>
    ---Current end_frame section durations, in seconds.
    debug_end_frame_sample = {},

    ---@type table<string, number>
    ---Smoothed one-second rolling averages of end_frame section durations, in seconds.
    average_debug_end_frame_times = {},

    ---@type { t: number, controls: table<UID, { execution_time: number, draw_time: number }> }[]
    ---Recent control timing samples used by the debug overlay.
    debug_control_time_samples = {},

    ---@type table<UID, { execution_time: number, draw_time: number }>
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

    ---@type PainterImage?
    ---A full-brightness 256x256 color wheel, shared by all controls.
    colorpicker_circle_image = nil,

    ---Runs a callback with a temporary scene parent, then restores the previous parent.
    ---@param parent SceneNode|SceneRoot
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
        return {
            primary = nil,
            meta = {
                signal_change = ugui.signal_change_states.none,
            },
        }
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

    ---Checks whether the specified point lies inside the control's bounds, considering special cases such as the enabled state, hittest-free and offscreen regions.
    ---@param point UguiVector2 A point.
    ---@param control UguiControl A control.
    ---@return boolean # Whether the point lies inside the control.
    is_point_inside_control = function(point, control)
        if not control._enabled then
            return false
        end
        local node = ugui.internal.find_node(control.uid)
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
    ---@param style table? The textbox style.
    ---@return integer The caret index.
    get_caret_index = function(text, scroll_offset, relative_x, style)
        local font_size = ugui.standard_styler.params.font_size
        local font_name = ugui.standard_styler.params.font_name
        local first_visible_index = math.max(1, scroll_offset)
        local visible_text = text:sub(first_visible_index)
        local hit = painter.hittest_text_position(
            visible_text,
            relative_x - (style or ugui.textbox_style).padding.x,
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


    ---Does core input processing work, such as control capture/hover/click state management.
    do_input_processing = function()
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
            if ugui.internal.hovered_control == nil and effective_hittestable then
                if ugui.internal.hittest_node(ugui.internal.environment.mouse_position, entry) then
                    ugui.internal.hovered_control = control.uid

                    if ugui.internal.hovered_control ~= prev_hovered_control then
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
                if target and target_node.is_enabled and type(target.context_menu) == 'table'
                    and #target.context_menu > 0 and target.uid ~= ugui.internal.context_menu_uid then
                    ugui.internal.context_menu_state = {
                        owner_uid = target.uid,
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
        for i = 1, #ugui.internal.environment.mouse_events do
            local mouse_event = ugui.internal.environment.mouse_events[i]
            local target
            if mouse_event.double_click or mouse_event.triple_click then
                ugui.internal.foreach_scene_node(function(entry)
                    local effective_hittestable = entry.control.hittestable ~= false
                    if effective_hittestable and
                        ugui.internal.hittest_node({x = mouse_event.x, y = mouse_event.y}, entry) then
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

        ugui.internal.mouse_captured_control = mouse_captured_control and mouse_captured_control.control.uid or nil
        ugui.internal.keyboard_captured_control = keyboard_captured_control and keyboard_captured_control.control.uid or
            nil
        ugui.internal.clicked_control = clicked_control and clicked_control.uid or nil
        ugui.internal.doubleclicked_control = doubleclicked_control and doubleclicked_control.uid or nil
        ugui.internal.tripleclicked_control = tripleclicked_control and tripleclicked_control.uid or nil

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
---@return ControlReturnValue # The control's return value.
local control_impl = function(control, control_type, fn, initialize_data)
    ugui.internal.assert(control_type ~= '', 'empty control_type is no longer allowed')
    if (control.uid == ugui.internal.context_menu_uid or control.uid == ugui.internal.tooltip_uid
            or control.uid == ugui.internal.tooltip_label_uid)
        and not ugui.internal.placing_reserved_uid then
        error('UIDs -1, -2, and -3 are reserved for internal controls.', 2)
    end

    local parent_node = ugui.internal.current_parent or ugui.internal.scene_root

    -- Compute inherited props
    control.text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    control.text_color = ugui.internal.get_inherited_prop_value(control, 'text_color')
    control.font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    control.font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    control.text_wrap = ugui.internal.get_inherited_prop_value(control, 'text_wrap')
    control.font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    control.icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
    control.plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    control.text_align_x = ugui.internal.get_inherited_prop_value(control, 'text_align_x')
    control.text_align_y = ugui.internal.get_inherited_prop_value(control, 'text_align_y')

    local enabled = control.is_enabled ~= false
    ugui.internal.walk_up(parent_node, function(parent)
        if parent.control and parent.control.is_enabled == false then
            enabled = false
            return true
        end
    end)
    control._enabled = enabled

    ugui.internal.assert(type(control.text_antialiased) == 'boolean', 'expected text_antialiased to be boolean')
    local get_return_value = control.get_return_value or ugui.internal.default_get_return_value

    local execution_start = ugui.DEBUG and os.clock()
    local return_value
    ugui.internal.normalize_control_geometry(control)
    local render_rect = ugui.internal.compute_render_rect(control)
    control._render_rect = render_rect

    local is_new_control = ugui.internal.control_data[control.uid] == nil
    if is_new_control then
        ugui.internal.control_data[control.uid] = {
            signal_change = ugui.signal_change_states.none,
        }
    end

    local control_data = ugui.internal.control_data[control.uid]
    if is_new_control and initialize_data then
        initialize_data(control, control_data)
    end

    -- Run the control callback once to stabilize the return value for the first state.
    if is_new_control then
        return_value = get_return_value(control, control_data)
    end

    local stored_control_type = ugui.internal.control_types[control.uid]
    if stored_control_type then
        if stored_control_type.frame == ugui.internal.frame_index then
            error(string.format(
                'Attempted to show a control with uid %d, which is already in use! Note that some controls reserve more than one uid slot after them.',
                control.uid))
        elseif stored_control_type.type ~= control_type then
            error(string.format('Attempted to reuse UID %d of %s for %s.', control.uid,
                stored_control_type.type, control_type))
        end
    end

    -- Run the control callback immediately so callers receive an up-to-date value instead of the previous frame's result.
    return_value = get_return_value(control, control_data)

    if execution_start then
        ugui.internal.record_control_execution_time(control.uid, execution_start)
    end

    ugui.internal.scene_node_order = ugui.internal.scene_node_order + 1
    local scene_node = {
        control = control,
        type = control_type,
        parent = parent_node,
        children = {},
        order = ugui.internal.scene_node_order,
        is_enabled = control.is_enabled ~= false
            and (parent_node == ugui.internal.scene_root or parent_node.is_enabled ~= false),
    }
    parent_node.children[#parent_node.children + 1] = scene_node
    parent_node.sorted_children = nil
    ugui.internal.scene_nodes_by_uid[control.uid] = scene_node
    ugui.internal.control_types[control.uid] = {
        type = control_type,
        frame = ugui.internal.frame_index,
    }

    if fn then
        local previous_parent = ugui.internal.current_parent
        ugui.internal.current_parent = scene_node
        local ok, error_message = pcall(fn)
        ugui.internal.current_parent = previous_parent
        if not ok then
            error(error_message, 0)
        end
    end

    if control.tooltip and control.uid == ugui.internal.hovered_control
        and os.clock() - ugui.internal.hover_start_time >= ugui.tooltip_style.delay then
        local padding = ugui.tooltip_style.padding
        local font_name = control.font_name or ugui.standard_styler.params.font_name
        local font_size = control.font_size or ugui.standard_styler.params.font_size
        local text_width = 0
        local text_height = 0
        local lines = {}
        local text = control.tooltip:gsub('\r\n?', '\n')
        for line in (text .. '\n'):gmatch('(.-)\n') do
            local size = ugui.standard_styler.compute_rich_text(line, control.plaintext,
                font_name, font_size, control.icon_size).size
            local height = math.max(size.y, control.icon_size)
            text_width = math.max(text_width, size.x)
            text_height = text_height + height
            lines[#lines + 1] = {text = line, height = height}
        end
        local window_size = ugui.internal.environment.window_size
        local w = math.min(text_width + padding * 2, window_size.x)
        local h = math.min(text_height + padding * 2, window_size.y)
        local x = ugui.internal.environment.mouse_position.x
        local y = ugui.internal.environment.mouse_position.y + ugui.menu_style.item_height
        if y + h > window_size.y then
            y = y - ugui.menu_style.item_height * 2 - h
        end

        local previous_parent = ugui.internal.current_parent
        ugui.internal.current_parent = ugui.internal.scene_root
        ugui.internal.placing_reserved_uid = true
        ugui.panel({
            uid = ugui.internal.tooltip_uid,
            x = math.max(0, math.min(x, window_size.x - w)),
            y = math.max(0, math.min(y, window_size.y - h)),
            w = w,
            h = h,
            fill = ugui.menu_style.back[ugui.visual_states.normal],
            stroke = ugui.menu_style.border[ugui.visual_states.normal],
            text_color = ugui.menu_style.item_text[ugui.visual_states.normal],
            text_antialiased = control.text_antialiased,
            icon_size = control.icon_size,
            z_index = math.huge,
        }, function()
            ugui.label({
                uid = ugui.internal.tooltip_label_uid,
                x = padding,
                y = padding,
                w = w - padding * 2,
                h = text_height,
                text = control.tooltip,
                plaintext = control.plaintext,
                align_x = ugui.alignment.start,
                draw = function(label)
                    local y = label._render_rect.y
                    for i = 1, #lines do
                        local line = lines[i]
                        ugui.standard_styler.draw_rich_text({
                            rectangle = {
                                x = label._render_rect.x,
                                y = y,
                                width = label._render_rect.width,
                                height = line.height,
                            },
                            align_x = ugui.alignment.start,
                            align_y = ugui.alignment.center,
                            text = line.text,
                            color = label.text_color,
                            plaintext = label.plaintext,
                            font_name = label.font_name,
                            font_size = label.font_size,
                            text_antialiased = label.text_antialiased,
                            icon_size = label.icon_size,
                        })
                        y = y + line.height
                    end
                end,
            })
        end)
        ugui.internal.placing_reserved_uid = false
        ugui.internal.current_parent = previous_parent
    end

    local context_menu_state = ugui.internal.context_menu_state
    if control.uid ~= ugui.internal.context_menu_uid and context_menu_state
        and context_menu_state.owner_uid == control.uid then
        local items = control.context_menu
        if not control._enabled or type(items) ~= 'table' or #items == 0 then
            ugui.internal.context_menu_state = nil
        else
            ugui.internal.context_menu_owner_seen = true
            local previous_parent = ugui.internal.current_parent
            ugui.internal.current_parent = ugui.internal.scene_root
            ugui.internal.placing_reserved_uid = true
            local ok, menu_result = pcall(ugui.menu, {
                uid = ugui.internal.context_menu_uid,
                x = context_menu_state.position.x,
                y = context_menu_state.position.y,
                items = items,
                z_index = math.huge,
            })
            ugui.internal.placing_reserved_uid = false
            ugui.internal.current_parent = previous_parent
            if not ok then
                error(menu_result, 0)
            end

            return_value.meta.context_menu_result = menu_result
            if menu_result.item ~= nil or menu_result.dismissed then
                ugui.internal.context_menu_state = nil
            end
        end
    end

    return return_value
end

ugui.internal.control = control_impl
