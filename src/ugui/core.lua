--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--


---@alias UID number
---Local numeric identifier, unique among siblings and stable across frames.
---Negative local IDs are reserved for library-owned controls.

---@alias ResolvedUID number|string
---Internal hierarchical identity. Root numeric IDs remain numeric; descendants use scoped strings.

---@class Environment
---@field public mouse_position { x: number, y: number } The mouse position.
---@field public key_events KeyEventArgs[] The key events that happened since the last frame.
---@field public mouse_events MouseEventArgs[] The mouse events that happened since the last frame.
---@field public time number? Monotonic elapsed time in seconds for transitions; defaults to os.clock().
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
---    [icon:arrow_right:#2D6CDF] Go Forward
---    Hello World!

---@alias RichTextSegment { type: ["text"|"icon"], value: string, color: string? }
---Represents a computed segment from a rich text string.


---@class Meta
---@field public signal_change SignalChangeState The change state of the control's primary signal.
---@field public context_menu_result MenuResult? The result of this control's context menu, when it is dismissed or an item is selected.
---Additional information about a placed control.

---@alias ControlReturnValue { primary: any, meta: Meta }


---@enum VisualState
---The possible visual states of a control.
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

---@class UguiUnit
---@field public pixels number? Pixel component of a numeric unit.
---@field public percent number? Parent-size fraction of a numeric unit.
---@field public align number? Alignment fraction of the remaining parent space on a position axis.
---@field public auto boolean? True for the auto-size unit returned by `ugui.auto()`.
---Public API: don't construct this manually.
---Start with `ugui.px`, `ugui.pct`, `ugui.align`, or `ugui.auto` and use arithmetic operators to combine them.

local unit_mt = {}
unit_mt.__index = unit_mt

local auto_size = setmetatable({auto = true}, unit_mt)

---@param value any
---@return boolean
local function is_auto_unit(value)
    return type(value) == 'table' and getmetatable(value) == unit_mt and value.auto == true
end

---Returns a unit that automatically sizes a control from its contents.
---@return UguiUnit
function ugui.auto()
    return auto_size
end

---Creates a pixel unit.
---@param value number
---@return UguiUnit
function ugui.px(value)
    assert(type(value) == 'number', 'expected pixel unit to be a number')
    return setmetatable({pixels = value, percent = 0}, unit_mt)
end

---Creates a fractional unit relative to the parent size.
---@param value number The fraction of the parent size in range [0, 1]
---@return UguiUnit
function ugui.pct(value)
    assert(type(value) == 'number', 'expected percentage unit to be a number')
    return setmetatable({pixels = 0, percent = value}, unit_mt)
end

---Creates a position unit aligned within the remaining space of the parent.
---@param value number Alignment fraction in range [0, 1].
---@return UguiUnit
function ugui.align(value)
    assert(type(value) == 'number', 'expected alignment unit to be a number')
    return setmetatable({pixels = 0, percent = 0, align = value}, unit_mt)
end

---@param value number|UguiUnit
---@return UguiUnit
local function coerce_unit(value)
    if type(value) == 'number' then
        return ugui.px(value)
    end
    assert(getmetatable(value) == unit_mt, 'expected a number or UguiUnit')
    return value
end

---@param value number|UguiUnit
---@return UguiUnit
local function core_as_unit(value)
    value = coerce_unit(value)
    assert(not is_auto_unit(value), 'auto units cannot be scaled')
    return value
end

unit_mt.__add = function(left, right)
    left = coerce_unit(left)
    right = coerce_unit(right)
    local left_auto = is_auto_unit(left)
    local right_auto = is_auto_unit(right)
    assert(not (left_auto and right_auto), 'cannot add two auto units')
    return setmetatable({
        pixels = (left.pixels or 0) + (right.pixels or 0),
        percent = (left.percent or 0) + (right.percent or 0),
        align = (left.align or 0) + (right.align or 0),
        auto = left_auto or right_auto or nil,
    }, unit_mt)
end

unit_mt.__sub = function(left, right)
    left = coerce_unit(left)
    right = coerce_unit(right)
    local left_auto = is_auto_unit(left)
    assert(not is_auto_unit(right), 'cannot subtract an auto unit')
    return setmetatable({
        pixels = (left.pixels or 0) - (right.pixels or 0),
        percent = (left.percent or 0) - (right.percent or 0),
        align = (left.align or 0) - (right.align or 0),
        auto = left_auto or nil,
    }, unit_mt)
end

unit_mt.__mul = function(left, right)
    if type(left) ~= 'number' and type(right) ~= 'number' then
        left = core_as_unit(left)
        right = core_as_unit(right)
        assert(left.align == nil and right.align == nil,
            'alignment units can only be multiplied by a number')
        if left.percent ~= 0 and left.pixels == 0 and right.pixels ~= 0 and right.percent == 0 then
            return ugui.px(left.percent * right.pixels)
        end
        if right.percent ~= 0 and right.pixels == 0 and left.pixels ~= 0 and left.percent == 0 then
            return ugui.px(right.percent * left.pixels)
        end
        error('unit multiplication requires a numeric scalar or percentage times pixels')
    end

    local value, scalar
    if type(left) == 'number' then
        value, scalar = core_as_unit(right), left
    else
        value, scalar = core_as_unit(left), right
    end
    assert(type(scalar) == 'number', 'unit multiplication requires a numeric scalar')
    return setmetatable({
        pixels = value.pixels * scalar,
        percent = value.percent * scalar,
        align = (value.align or 0) * scalar,
    }, unit_mt)
end

unit_mt.__div = function(left, right)
    assert(type(left) ~= 'number' and type(right) == 'number',
        'unit division requires a numeric divisor')
    assert(right ~= 0, 'unit divisor must not be zero')
    left = core_as_unit(left)
    return setmetatable({
        pixels = left.pixels / right,
        percent = left.percent / right,
        align = (left.align or 0) / right,
    }, unit_mt)
end

---@param value number|UguiUnit
---@param extent number
---@param control_extent number?
---@return number
local function resolve_unit(value, extent, control_extent)
    if type(value) == 'number' then
        return value
    end
    assert(getmetatable(value) == unit_mt and not is_auto_unit(value),
        'expected a number or resolvable UguiUnit')
    return value.percent * extent + value.pixels
        + (control_extent and (value.align or 0) * (extent - control_extent) or 0)
end

local function dimension_bounds(control, axis, extent)
    local minimum = control[axis == 'w' and 'minw' or 'minh']
    local maximum = control[axis == 'w' and 'maxw' or 'maxh']
    minimum = minimum and resolve_unit(minimum, extent) or 0
    maximum = maximum and resolve_unit(maximum, extent) or math.huge
    minimum = math.max(0, minimum)
    return minimum, math.max(minimum, maximum)
end

local function clamp_dimension(control, axis, size, extent)
    if axis == 'w' then
        if not control.minw and not control.maxw then return math.max(0, size) end
    else
        if not control.minh and not control.maxh then return math.max(0, size) end
    end
    local minimum, maximum = dimension_bounds(control, axis, extent)
    return math.max(minimum, math.min(maximum, size))
end

local content_extent_cache

---@param parent_node (SceneNode|SceneRoot)?
---@param axis 'x'|'y'
---@return number extent
---@return boolean definite Whether the extent is independent of intrinsic measurement.
local function parent_content_extent(parent_node, axis)
    local parent_control = parent_node and parent_node.control
    if not parent_control then
        local dimension = axis == 'x' and 'x' or 'y'
        return ugui.internal.environment.window_size[dimension], true
    end

    local cached = content_extent_cache and content_extent_cache[parent_node]
    if cached and cached[axis] then
        return cached[axis][1], cached[axis][2]
    end
    local dimension = axis == 'x' and 'w' or 'h'
    local expression_key = axis == 'x' and '_w_expression' or '_h_expression'
    local expression = parent_control[expression_key]
    if is_auto_unit(expression) or is_auto_unit(parent_control[dimension]) then
        if content_extent_cache then
            cached = cached or {}
            content_extent_cache[parent_node] = cached
            cached[axis] = {0, false}
        end
        return 0, false
    end
    local extent, definite = parent_content_extent(parent_node and parent_node.parent, axis)
    local size = expression and resolve_unit(expression, extent) or parent_control[dimension]
    assert(type(size) == 'number', 'expected parent dimension to be a number')
    local result = clamp_dimension(parent_control, dimension, size, extent)
    local result_definite = not expression or (expression.percent or 0) == 0 or definite
    if content_extent_cache then
        cached = cached or {}
        content_extent_cache[parent_node] = cached
        cached[axis] = {result, result_definite}
    end
    return result, result_definite
end

---@param control UguiControl
---@param axis 'x'|'y'
---@return number
function ugui._prepare_position(control, axis)
    local expression_key = axis == 'x' and '_x_expression' or '_y_expression'
    local value = control[axis]
    local expression = getmetatable(value) == unit_mt and value or control[expression_key]
    if not expression then
        return value
    end

    control[expression_key] = expression
    local extent = expression.percent == 0 and 0 or parent_content_extent(ugui.internal.current_parent, axis)
    return resolve_unit(expression, extent)
end

---@param control UguiControl
---@param axis 'w'|'h'
---@return number|UguiUnit
function ugui._prepare_dimension(control, axis)
    local expression_key = axis == 'w' and '_w_expression' or '_h_expression'
    local value = control[axis]
    if is_auto_unit(value) then
        local expression = value == auto_size and control[expression_key] or value
        control[expression_key] = is_auto_unit(expression) and expression ~= auto_size and expression or nil
        return auto_size
    end

    local expression = getmetatable(value) == unit_mt and value or control[expression_key]
    if not expression then
        control[expression_key] = nil
        return value
    end

    control[expression_key] = expression
    local position_axis = axis == 'w' and 'x' or 'y'
    local extent = expression.percent == 0 and 0
        or parent_content_extent(ugui.internal.current_parent, position_axis)
    return resolve_unit(expression, extent)
end

---Gets the basic visual state of a control.
---@param control UguiControl The control.
---@return VisualState # The control's visual state.
function ugui.get_visual_state(control)
    local uid = control._uid or ugui.internal.resolve_uid(control.uid)
    local data<const> = ugui.internal.control_data[uid]
    if not data then
        return ugui.visual_states.disabled
    end

    local visual_state = ugui.visual_states.normal
    if control.override_visual_state then
        local params = {control = control, data = data, visual_state = visual_state}
        control.override_visual_state(params)
        visual_state = params.visual_state
    end

    if not data.ugui_enabled then
        return ugui.visual_states.disabled
    end

    if ugui.internal.mouse_captured_control == uid then
        return ugui.visual_states.active
    end


    if ugui.internal.hovered_node and ugui.internal.hovered_node.control._uid == uid then
        return ugui.visual_states.hovered
    end

    return visual_state
end

ugui.overflow = {visible = 'visible', clip = 'clip', scroll = 'scroll'}

---Draws an icon with the specified parameters.
---@param rectangle UguiRect The icon's bounds.
---@param color UguiColorSource? The icon's fill color.
---@param key string The icon's identifier.
function ugui.draw_icon(rectangle, color, key)
    if not color then
        ugui.internal.painter:begin_path()
        ugui.internal.painter:rect(ugui.internal.rect_to_painter_rect(rectangle))
        ugui.internal.painter:fill({r = 1, g = 0, b = 0, a = 1})
        return
    end

    local p = ugui.internal.painter
    local painter_color = ugui.internal.color_source_to_painter_color(color)
    local center_x = rectangle.x + rectangle.width / 2
    local center_y = rectangle.y + rectangle.height / 2
    local arrow_extent = math.min(rectangle.width, rectangle.height) * 0.27
    local half_width = arrow_extent
    local half_height = arrow_extent
    local point_extent = arrow_extent * 0.75
    local icon_extent = math.min(rectangle.width, rectangle.height)
    local icon_line_width = math.max(1, icon_extent * 0.1)

    local function stroke_lines(lines)
        p:begin_path()
        for i = 1, #lines do
            local line = lines[i]
            p:line(line[1], line[2], line[3], line[4])
        end
        p:stroke(painter_color, {width = icon_line_width})
    end

    local function draw_diagonal_arrow(direction_x, direction_y)
        local direction_length = math.sqrt(2)
        local unit_x = direction_x / direction_length
        local unit_y = direction_y / direction_length
        local tip_distance = icon_extent * 0.36
        local head_length = icon_extent * 0.28
        local head_half_width = head_length
        local tip_x = center_x + unit_x * tip_distance
        local tip_y = center_y + unit_y * tip_distance
        local base_x = tip_x - unit_x * head_length
        local base_y = tip_y - unit_y * head_length
        local perpendicular_x = -unit_y
        local perpendicular_y = unit_x

        local corner_1_x = base_x + perpendicular_x * head_half_width
        local corner_1_y = base_y + perpendicular_y * head_half_width
        local corner_2_x = base_x - perpendicular_x * head_half_width
        local corner_2_y = base_y - perpendicular_y * head_half_width
        local min_x = math.min(tip_x, corner_1_x, corner_2_x)
        local max_x = math.max(tip_x, corner_1_x, corner_2_x)
        local min_y = math.min(tip_y, corner_1_y, corner_2_y)
        local max_y = math.max(tip_y, corner_1_y, corner_2_y)
        local shift_x = center_x - (min_x + max_x) / 2
        local shift_y = center_y - (min_y + max_y) / 2

        p:begin_path()
        p:move_to(tip_x + shift_x, tip_y + shift_y)
        p:line_to(corner_1_x + shift_x, corner_1_y + shift_y)
        p:line_to(corner_2_x + shift_x, corner_2_y + shift_y)
        p:close_path()
        p:fill(painter_color)
    end

    if key == 'arrow_left' then
        p:begin_path()
        p:move_to(center_x - point_extent, center_y)
        p:line_to(center_x + point_extent, center_y - half_height)
        p:line_to(center_x + point_extent, center_y + half_height)
        p:close_path()
        p:fill(painter_color)
    elseif key == 'arrow_right' then
        p:begin_path()
        p:move_to(center_x + point_extent, center_y)
        p:line_to(center_x - point_extent, center_y - half_height)
        p:line_to(center_x - point_extent, center_y + half_height)
        p:close_path()
        p:fill(painter_color)
    elseif key == 'arrow_up' then
        p:begin_path()
        p:move_to(center_x, center_y - point_extent)
        p:line_to(center_x + half_width, center_y + point_extent)
        p:line_to(center_x - half_width, center_y + point_extent)
        p:close_path()
        p:fill(painter_color)
    elseif key == 'arrow_down' then
        p:begin_path()
        p:move_to(center_x, center_y + point_extent)
        p:line_to(center_x + half_width, center_y - point_extent)
        p:line_to(center_x - half_width, center_y - point_extent)
        p:close_path()
        p:fill(painter_color)
    elseif key == 'checkmark' then
        local check_extent = math.min(rectangle.width, rectangle.height) * 0.4
        p:begin_path()
        p:move_to(center_x - check_extent, center_y - check_extent * 0.05)
        p:line_to(center_x - check_extent * 0.25, center_y + check_extent * 0.65)
        p:line_to(center_x + check_extent, center_y - check_extent * 0.65)
        p:stroke(painter_color, {width = math.max(1, check_extent * 0.18)})
    elseif key == 'hgrip' or key == 'vgrip' then
        local grip_extent = icon_extent * 0.3
        local grip_spacing = icon_extent * 0.18
        local lines = {}
        for i = -1, 1 do
            local offset = i * grip_spacing
            if key == 'hgrip' then
                lines[#lines + 1] = {
                    center_x + offset, center_y - grip_extent,
                    center_x + offset, center_y + grip_extent,
                }
            else
                lines[#lines + 1] = {
                    center_x - grip_extent, center_y + offset,
                    center_x + grip_extent, center_y + offset,
                }
            end
        end
        stroke_lines(lines)
    elseif key == 'diagonal_grip_top_left' then
        draw_diagonal_arrow(-1, -1)
    elseif key == 'diagonal_grip_top_right' then
        draw_diagonal_arrow(1, -1)
    elseif key == 'diagonal_grip_bottom_left' then
        draw_diagonal_arrow(-1, 1)
    elseif key == 'diagonal_grip_bottom_right' then
        draw_diagonal_arrow(1, 1)
    elseif key == 'minimize' then
        local extent = icon_extent * 0.32
        stroke_lines({{center_x - extent, center_y, center_x + extent, center_y}})
    elseif key == 'maximize' then
        local size = icon_extent * 0.62
        p:begin_path()
        p:rect({x = center_x - size / 2, y = center_y - size / 2, w = size, h = size})
        p:stroke(painter_color, {width = icon_line_width})
    elseif key == 'close' then
        local extent = icon_extent * 0.3
        stroke_lines({
            {center_x - extent, center_y - extent, center_x + extent, center_y + extent},
            {center_x + extent, center_y - extent, center_x - extent, center_y + extent},
        })
    else
        -- Unknown icon, probably a good idea to nag the user
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color('#FF0000'))
    end
end

---Begins a new frame.
---@param environment Environment The environment for the current frame.
---@param core_properties UguiCoreProperties The frame's inherited property defaults. Must provide certain properties.
function ugui.begin_frame(environment, core_properties)
    if ugui.internal.frame_in_progress then
        error(
            'Tried to call begin_frame() while a frame is already in progress. End the previous frame with end_frame() before starting a new one.')
    end
    if type(core_properties) ~= 'table' then
        error('begin_frame() requires a core properties table as its second argument.', 2)
    end

    ugui.internal.validate('Environment', environment)
    ugui.internal.validate('UguiCoreProperties', core_properties)

    ugui.internal.core_properties = core_properties
    ugui.internal.painter = painter.current()

    ugui.internal.start_debug_profile()
    local scale = ugui.internal.update_debug_scale(environment)
    if type(scale) ~= 'number' or scale <= 0 or scale ~= scale or scale == math.huge then
        error('The GUI scale must be a finite number greater than zero.')
    end

    local transition_time = environment.time or os.clock()
    if type(transition_time) ~= 'number' or transition_time ~= transition_time or math.abs(transition_time) == math.huge then
        error('The transition time must be a finite number.')
    end
    ugui.internal.transition_time = transition_time

    ugui.internal.frame_in_progress = true
    ugui.internal.frame_index = ugui.internal.frame_index + 1
    ugui.internal.context_menu_owner_seen = false
    ugui.internal.frame_start_time = os.clock()
    if ugui.DEBUG then
        ugui.internal.control_execution_times = {}
        ugui.internal.control_draw_times = {}
        ugui.internal.control_measure_times = {}
    end

    if not environment.window_size then
        -- Assume unbounded window size if user is too lazy to provide one
        environment.window_size = {x = math.maxinteger, y = math.maxinteger}
    end

    local scroll_delta = {x = 0, y = 0}
    for i = 1, #environment.mouse_events do
        local e = environment.mouse_events[i]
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

local layout_scene
local sort_scene

--- Ends the current frame.
function ugui.end_frame()
    if not ugui.internal.frame_in_progress then
        error(
            "Tried to call end_frame() while a frame wasn't already in progress. Start a frame with begin_frame() before ending an in-progress one.")
    end

    if ugui.DEBUG then
        ugui.internal.add_debug_overlay_controls()
    end

    layout_scene()
    ugui.internal.finish_transitions()
    sort_scene()

    local section_start = ugui.DEBUG and os.clock()
    ugui.internal.do_input_processing()
    ugui.internal.dispatch_input_events()
    if section_start then
        ugui.internal.record_debug_end_frame_time('Input processing', os.clock() - section_start)
    end

    render_scene()
    ugui.internal.save_transition_scene()

    ugui.internal.scene_root.children = {}
    ugui.internal.scene_nodes_by_uid = {}
    ugui.internal.current_parent = nil
    ugui.internal.core_properties = nil
    ugui.internal.last_control_rectangle = nil

    local frame_end_time = os.clock()
    ugui.internal.delta_time = frame_end_time - ugui.internal.frame_start_time
    if ugui.DEBUG then
        ugui.internal.update_debug_frame_time(frame_end_time)
    end
    ugui.internal.painter = nil
    ugui.internal.frame_in_progress = false
    ugui.internal.run_next_frame_callbacks()
end

---Allows placing controls under a specific parent control, or the scene root when uid is omitted.
---@param params { uid: UID? }
---@param fn fun()
function ugui.portal(params, fn)
    local parent = ugui.internal.scene_root
    if params.uid ~= nil then
        parent = ugui.internal.find_node(params.uid)
        if not parent then
            error(string.format('Portal parent UID %s has not been placed in the current frame.', tostring(params.uid)), 2)
        end
    end
    local previous_parent = ugui.internal.current_parent
    ugui.internal.current_parent = parent
    fn()
    ugui.internal.current_parent = previous_parent
end
