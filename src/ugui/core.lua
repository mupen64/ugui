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
    local minimum = control['min' .. axis]
    local maximum = control['max' .. axis]
    minimum = minimum and resolve_unit(minimum, extent) or 0
    maximum = maximum and resolve_unit(maximum, extent) or math.huge
    minimum = math.max(0, minimum)
    return minimum, math.max(minimum, maximum)
end

local function clamp_dimension(control, axis, size, extent)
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
    local data<const> = ugui.internal.control_data[control.uid]
    if not data or not data.ugui_enabled then
        return ugui.visual_states.disabled
    end

    if ugui.internal.mouse_captured_control == control.uid then
        return ugui.visual_states.active
    end

    if data.ugui_secondary_visual_state then
        return data.ugui_secondary_visual_state
    end

    if ugui.internal.hovered_node and ugui.internal.hovered_node.control.uid == control.uid then
        return ugui.visual_states.hovered
    end

    return ugui.visual_states.normal
end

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

local unconstrained_measure_constraint = {x = math.huge, y = math.huge}

---@param control UguiControl
---@param axis 'w'|'h'
---@param extent number
---@param padding number
---@param intrinsic number
---@param unconstrained boolean? Preserve the raw flex basis before applying min/max.
---@return number
local function arrange_dimension(control, axis, extent, padding, intrinsic, unconstrained)
    local expression = control[axis == 'w' and '_w_expression' or '_h_expression']
    if is_auto_unit(control[axis]) then
        local adjustment = expression and (expression.pixels or 0)
            + (expression.percent or 0) * extent or 0
        local size = intrinsic + adjustment
        return (unconstrained and math.max(0, size) or clamp_dimension(control, axis, size, extent)) + padding
    end
    local size = expression and resolve_unit(expression, extent) or control[axis]
    control[axis] = size
    return (unconstrained and math.max(0, size) or clamp_dimension(control, axis, size, extent)) + padding
end

local function flex_spacing(alignment, free, count)
    if alignment == 'end' then return free, 0 end
    if alignment == 'center' then return free / 2, 0 end
    if free > 0 then
        if alignment == 'space-between' and count > 1 then return 0, free / (count - 1) end
        if alignment == 'space-around' and count > 0 then return free / (2 * count), free / count end
        if alignment == 'space-evenly' then return free / (count + 1), free / (count + 1) end
    elseif alignment == 'space-around' or alignment == 'space-evenly' then
        return free / 2, 0
    end
    return 0, 0
end

-- Resolve flexible lengths with freezing
local function flex_lengths(line, available, gap)
    local used = gap * math.max(0, #line.items - 1)
    for _, item in ipairs(line.items) do used = used + item.main_margin + item.main end
    local growing = used < available
    local initial_free = available - gap * math.max(0, #line.items - 1)
    for _, item in ipairs(line.items) do
        local factor = growing and item.grow or item.shrink
        item.frozen = factor == 0 or (growing and item.base > item.main)
            or (not growing and item.base < item.main)
        initial_free = initial_free - item.main_margin - (item.frozen and item.main or item.base)
    end
    for _ = 1, #line.items + 1 do
        local free = available - gap * math.max(0, #line.items - 1)
        local weight, factors = 0, 0
        for _, item in ipairs(line.items) do
            free = free - item.main_margin - (item.frozen and item.main or item.base)
            if not item.frozen then
                factors = factors + (growing and item.grow or item.shrink)
                weight = weight + (growing and item.grow or item.shrink * item.content_base)
            end
        end
        if weight == 0 then break end
        if factors < 1 and math.abs(initial_free * factors) < math.abs(free) then
            free = initial_free * factors
        end
        local violation = 0
        for _, item in ipairs(line.items) do
            if not item.frozen then
                local factor = growing and item.grow or item.shrink * item.content_base
                local target = item.base + free * factor / weight
                item.main = math.max(item.minimum, math.min(item.maximum, target))
                item.violation = item.main - target
                violation = violation + item.violation
            end
        end
        if math.abs(violation) < 0.000001 then break end
        for _, item in ipairs(line.items) do
            if not item.frozen and ((violation > 0 and item.violation > 0)
                    or (violation < 0 and item.violation < 0)) then
                item.frozen = true
            end
        end
    end
end

local function intrinsic_extent(node, axis)
    local extent, definite = parent_content_extent(node, axis)
    if definite then return extent end
    local parent_extent = parent_content_extent(node.parent, axis)
    local _, maximum = dimension_bounds(node.control, axis == 'x' and 'w' or 'h', parent_extent)
    return maximum < math.huge and maximum or nil
end

local intrinsic_flex_cache
local layout_flex

local function compute_flex_layout(node, width, height, intrinsic)
    local layout = node.control.layout
    local direction = layout._direction or 'row'
    local row = direction == 'row' or direction == 'row-reverse'
    local reverse = direction == 'row-reverse' or direction == 'column-reverse'
    local wrap = layout._wrap or 'nowrap'
    local main_axis, cross_axis = row and 'w' or 'h', row and 'h' or 'w'
    local main_extent, cross_extent
    if row then
        main_extent, cross_extent = width, height
    else
        main_extent, cross_extent = height, width
    end
    local gap = math.max(0, resolve_unit(layout._gap or 0, main_extent or 0))
    local cross_gap = math.max(0, resolve_unit(layout._cross_gap or layout._gap or 0, cross_extent or 0))
    local lines = {{items = {}, main = 0, cross = 0}}
    local line = lines[1]
    for _, child_node in ipairs(node.children) do
        local child = child_node.control
        local data = ugui.internal.control_data[child.uid]
        local child_layout = child.layout or {}
        local horizontal_padding = data.ugui_padding_left + data.ugui_padding_right
        local vertical_padding = data.ugui_padding_top + data.ugui_padding_bottom
        local main_padding = row and horizontal_padding or vertical_padding
        local cross_padding = row and vertical_padding or horizontal_padding
        local main_margin = row and (child.x or 0) or (child.y or 0)
        local cross_margin = row and (child.y or 0) or (child.x or 0)
        local align = child_layout._align_self or 'auto'
        if align == 'auto' then align = layout._align_items or 'stretch' end
        if child.layout and not child.measure and cross_extent and wrap == 'nowrap'
            and align == 'stretch' and is_auto_unit(child[cross_axis]) then
            local stretched = clamp_dimension(child, cross_axis, cross_extent - cross_padding, cross_extent)
            local cw, ch = intrinsic_extent(child_node, 'x'), intrinsic_extent(child_node, 'y')
            if row then ch = stretched else cw = stretched end
            local iw, ih = layout_flex(child_node, cw, ch, true)
            if row then data.intrinsic_size.x = iw else data.intrinsic_size.y = ih end
        end
        local w = arrange_dimension(child, 'w', width or 0, horizontal_padding, data.intrinsic_size.x, row)
        local h = arrange_dimension(child, 'h', height or 0, vertical_padding, data.intrinsic_size.y, not row)
        if intrinsic then
            local we, he = child._w_expression, child._h_expression
            if width == nil and we and (we.percent or 0) ~= 0 then
                w = clamp_dimension(child, 'w', data.intrinsic_size.x + (we.pixels or 0), 0)
                    + horizontal_padding
            end
            if height == nil and he and (he.percent or 0) ~= 0 then
                h = clamp_dimension(child, 'h', data.intrinsic_size.y + (he.pixels or 0), 0)
                    + vertical_padding
            end
        end
        local base = row and w or h
        local basis = child_layout._basis
        if basis and not is_auto_unit(basis) then
            if main_extent or type(basis) == 'number' or (basis.percent or 0) == 0 then
                base = math.max(0, resolve_unit(basis, main_extent or 0)) + main_padding
            end
        end
        local minimum, maximum = dimension_bounds(child, main_axis, main_extent or 0)
        minimum, maximum = minimum + main_padding, maximum + main_padding
        local main = math.max(minimum, math.min(maximum, base))
        local cross = row and h or w
        if wrap ~= 'nowrap' and main_extent and #line.items > 0
            and line.main + gap + main_margin + main > main_extent then
            line = {items = {}, main = 0, cross = 0}
            lines[#lines + 1] = line
        end
        if #line.items > 0 then line.main = line.main + gap end
        local item = {
            node = child_node,
            base = base,
            content_base = math.max(0, base - main_padding),
            main = main,
            cross = cross,
            main_margin = main_margin,
            cross_margin = cross_margin,
            minimum = minimum,
            maximum = maximum,
            cross_padding = cross_padding,
            grow = child_layout._grow or 0,
            shrink = child_layout._shrink or 1,
        }
        line.items[#line.items + 1] = item
        line.main = line.main + main_margin + main
        line.cross = math.max(line.cross, cross_margin + cross)
    end
    local natural_main, natural_cross = 0, cross_gap * math.max(0, #lines - 1)
    for _, current in ipairs(lines) do
        natural_main = math.max(natural_main, current.main)
        natural_cross = natural_cross + current.cross
    end
    for _, current in ipairs(lines) do
        if main_extent then flex_lengths(current, main_extent, gap) end
        current.main = gap * math.max(0, #current.items - 1)
        current.cross = 0
        for _, item in ipairs(current.items) do
            current.main = current.main + item.main_margin + item.main
            local child = item.node.control
            local child_data = ugui.internal.control_data[child.uid]
            if child.layout and is_auto_unit(child[cross_axis]) and not child.measure then
                local child_main_padding = row
                    and (child_data.ugui_padding_left + child_data.ugui_padding_right)
                    or (child_data.ugui_padding_top + child_data.ugui_padding_bottom)
                local cw, ch = intrinsic_extent(item.node, 'x'), intrinsic_extent(item.node, 'y')
                if row then
                    cw = math.max(0, item.main - child_main_padding)
                else
                    ch = math.max(0, item.main - child_main_padding)
                end
                local iw, ih = layout_flex(item.node, cw, ch, true)
                if row then
                    child_data.intrinsic_size.y = ih
                else
                    child_data.intrinsic_size.x = iw
                end
                item.cross = arrange_dimension(child, cross_axis, cross_extent or 0,
                    item.cross_padding, row and ih or iw)
            end
            current.cross = math.max(current.cross, item.cross_margin + item.cross)
        end
    end
    natural_cross = cross_gap * math.max(0, #lines - 1)
    for _, current in ipairs(lines) do natural_cross = natural_cross + current.cross end
    if intrinsic then
        return row and natural_main or natural_cross, row and natural_cross or natural_main
    end
    local content_align = layout._align_content or 'stretch'
    local cross_free = cross_extent - natural_cross
    if wrap == 'nowrap' then
        lines[1].cross = cross_extent
        cross_free = 0
    elseif content_align == 'stretch' and cross_free > 0 then
        for _, current in ipairs(lines) do current.cross = current.cross + cross_free / #lines end
        cross_free = 0
    end
    local cross_position, cross_spacing = flex_spacing(content_align, cross_free, #lines)
    for _, current in ipairs(lines) do
        local main_position, main_spacing = flex_spacing(layout._justify_content or 'start',
            main_extent - current.main, #current.items)
        for _, item in ipairs(current.items) do
            local child = item.node.control
            local align = child.layout and child.layout._align_self or 'auto'
            if align == 'auto' then align = layout._align_items or 'stretch' end
            if align == 'stretch' and is_auto_unit(child[cross_axis]) then
                item.cross = clamp_dimension(child, cross_axis,
                        current.cross - item.cross_margin - item.cross_padding, cross_extent)
                    + item.cross_padding
            end
            local cross_offset = flex_spacing(align,
                current.cross - item.cross - item.cross_margin, 1)
            local main_position_with_margin = main_position + item.main_margin
            local main = reverse and main_extent - main_position_with_margin - item.main or main_position_with_margin
            local cross = cross_position + cross_offset + item.cross_margin
            if wrap == 'wrap-reverse' then cross = cross_extent - cross - item.cross end
            item.node.flex_rect = {
                x = row and main or cross,
                y = row and cross or main,
                width = row and item.main or item.cross,
                height = row and item.cross or item.main,
            }
            main_position = main_position + item.main_margin + item.main + gap + main_spacing
        end
        cross_position = cross_position + current.cross + cross_gap + cross_spacing
    end
    return row and natural_main or natural_cross, row and natural_cross or natural_main
end

layout_flex = function(node, width, height, intrinsic)
    if not intrinsic or not intrinsic_flex_cache then
        return compute_flex_layout(node, width, height, intrinsic)
    end
    local entries = intrinsic_flex_cache[node]
    if entries then
        for i = 1, #entries do
            local entry = entries[i]
            if entry.width == width and entry.height == height then
                return entry.x, entry.y
            end
        end
    else
        entries = {}
        intrinsic_flex_cache[node] = entries
    end
    local x, y = compute_flex_layout(node, width, height, true)
    entries[#entries + 1] = {width = width, height = height, x = x, y = y}
    return x, y
end

local function include_scroll_descendants(node)
    local control = node.control
    local rectangle = ugui.internal.control_data[control.uid].render_rect
    local subtree_right = rectangle.x + rectangle.width
    local subtree_bottom = rectangle.y + rectangle.height
    local content_right, content_bottom = -math.huge, -math.huge
    for i = 1, #node.children do
        local child = node.children[i]
        local right, bottom = include_scroll_descendants(child)
        if child.control._ugui_scrollbar_owner_uid ~= control.uid then
            content_right = math.max(content_right, right)
            content_bottom = math.max(content_bottom, bottom)
        end
        subtree_right = math.max(subtree_right, right)
        subtree_bottom = math.max(subtree_bottom, bottom)
    end
    node.scroll_content_right = content_right
    node.scroll_content_bottom = content_bottom
    return subtree_right, subtree_bottom
end

local function update_scroll_metrics(node)
    local control = node.control
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect
    local content_right = rectangle.x + rectangle.width
    local content_bottom = rectangle.y + rectangle.height

    -- Cached before any scrollbar rectangles are updated. Retain content sizes
    -- even on disabled axes, without scanning descendants for either axis.
    content_right = math.max(content_right, node.scroll_content_right)
    content_bottom = math.max(content_bottom, node.scroll_content_bottom)

    if data.desired_size then
        content_right = math.max(content_right, rectangle.x + data.desired_size.x)
        content_bottom = math.max(content_bottom, rectangle.y + data.desired_size.y)
    end

    local content_width = math.max(rectangle.width, content_right - rectangle.x)
    local content_height = math.max(rectangle.height, content_bottom - rectangle.y)
    local scroll_x_enabled = control.x_overflow == 'scroll'
    local scroll_y_enabled = control.y_overflow == 'scroll'
    local thickness = ugui.scrollbar_base.scrollbar_thickness
    local has_x_overflow = scroll_x_enabled and content_width > rectangle.width
    local has_y_overflow = scroll_y_enabled and content_height > rectangle.height
    local scrollbar_corner_padding = has_x_overflow and has_y_overflow and thickness or 0
    local scrollable_width = content_width + scrollbar_corner_padding
    local scrollable_height = content_height + scrollbar_corner_padding
    data.ugui_scroll_content_width = scrollable_width
    data.ugui_scroll_content_height = scrollable_height
    data.ugui_scroll_range_x = scroll_x_enabled and math.max(0, scrollable_width - rectangle.width) or 0
    data.ugui_scroll_range_y = scroll_y_enabled and math.max(0, scrollable_height - rectangle.height) or 0
    data.ugui_scroll_has_x = has_x_overflow
    data.ugui_scroll_has_y = has_y_overflow
    data.ugui_scroll_x = data.ugui_scroll_has_x
        and ugui.internal.clamp(data.ugui_scroll_x or 0, 0, 1) or 0
    data.ugui_scroll_y = data.ugui_scroll_has_y
        and ugui.internal.clamp(data.ugui_scroll_y or 0, 0, 1) or 0

    for i = 1, #node.children do
        local child = node.children[i]
        local child_control = child.control
        if child_control._ugui_scrollbar_owner_uid ~= control.uid then
            goto continue
        end

        local horizontal = child_control._ugui_scrollbar_axis == 'x'
        local has_overflow
        local perpendicular_overflow
        if horizontal then
            has_overflow = data.ugui_scroll_has_x
            perpendicular_overflow = data.ugui_scroll_has_y
        else
            has_overflow = data.ugui_scroll_has_y
            perpendicular_overflow = data.ugui_scroll_has_x
        end
        local child_data = ugui.internal.control_data[child_control.uid]
        local corner_inset = horizontal and perpendicular_overflow and thickness or 0
        local bar_length = has_overflow and math.max(0,
            (horizontal and rectangle.width or rectangle.height) - corner_inset) or 0
        local bar_thickness = has_overflow and math.min(thickness,
            horizontal and rectangle.height or rectangle.width) or 0
        local value = horizontal and data.ugui_scroll_x or data.ugui_scroll_y
        local content_size = horizontal and scrollable_width or scrollable_height
        local ratio = content_size > 0 and math.min(1, bar_length / content_size) or 1

        child_control.x = horizontal and 0 or math.max(0, rectangle.width - bar_thickness)
        child_control.y = horizontal and math.max(0, rectangle.height - bar_thickness) or 0
        child_control.w = horizontal and bar_length or bar_thickness
        child_control.h = horizontal and bar_thickness or bar_length
        child_control.value = value
        child_control.ratio = ratio
        child_control.hittestable = has_overflow == true
        child_data.render_rect.x = rectangle.x + child_control.x
        child_data.render_rect.y = rectangle.y + child_control.y
        child_data.render_rect.width = child_control.w
        child_data.render_rect.height = child_control.h
        child_data.value = value
        child_data.primary = value
        ::continue::
    end

    for i = 1, #node.children do
        update_scroll_metrics(node.children[i])
    end
end

local function apply_scroll_offsets(node, offset_x, offset_y)
    local control = node.control
    local data = ugui.internal.control_data[control.uid]
    data.render_rect.x = data.render_rect.x - offset_x
    data.render_rect.y = data.render_rect.y - offset_y

    local own_offset_x = control.x_overflow == 'scroll'
        and (data.ugui_scroll_range_x or 0) * (data.ugui_scroll_x or 0) or 0
    local own_offset_y = control.y_overflow == 'scroll'
        and (data.ugui_scroll_range_y or 0) * (data.ugui_scroll_y or 0) or 0
    local child_offset_x = offset_x + own_offset_x
    local child_offset_y = offset_y + own_offset_y
    for i = 1, #node.children do
        local child = node.children[i]
        if child.control._ugui_scrollbar_owner_uid == control.uid then
            apply_scroll_offsets(child, offset_x, offset_y)
            goto continue
        end

        apply_scroll_offsets(child, child_offset_x, child_offset_y)
        ::continue::
    end
end

local function _sort_control_cmp(a, b)
    local a_z_index = a.control.z_index or 0
    local b_z_index = b.control.z_index or 0
    if a_z_index == b_z_index then
        return a.order < b.order
    end
    return a_z_index < b_z_index
end

local function _sort_scene_children(node)
    local children = node.children
    for i = 2, #children do
        if _sort_control_cmp(children[i], children[i - 1]) then
            table.sort(children, _sort_control_cmp)
            break
        end
    end
    for i = 1, #children do
        _sort_scene_children(children[i])
    end
end

--- Ends the current frame.
function ugui.end_frame()
    if not ugui.internal.frame_in_progress then
        error(
            "Tried to call end_frame() while a frame wasn't already in progress. Start a frame with begin_frame() before ending an in-progress one.")
    end

    if ugui.DEBUG then
        ugui.internal.add_debug_overlay_controls()
    end

    local section_start = ugui.DEBUG and os.clock()

    content_extent_cache = {}
    intrinsic_flex_cache = {}
    -- Measure
    ugui.internal.foreach_scene_node(function(node)
        local measure_start = ugui.DEBUG and os.clock()
        local control = node.control
        local data = ugui.internal.control_data[control.uid]
        local rect = data.render_rect

        local width_expression = control._w_expression
        local height_expression = control._h_expression
        local x_expression = control._x_expression
        local y_expression = control._y_expression
        local width_percent = width_expression and (width_expression.percent or 0) or 0
        local height_percent = height_expression and (height_expression.percent or 0) or 0

        local parent_width, definite_width = parent_content_extent(node.parent, 'x')
        local parent_height, definite_height = parent_content_extent(node.parent, 'y')
        if width_expression and not is_auto_unit(width_expression) then
            local extent = width_percent == 0 and 0 or parent_width
            control.w = resolve_unit(width_expression, extent)
        end
        if height_expression and not is_auto_unit(height_expression) then
            local extent = height_percent == 0 and 0 or parent_height
            control.h = resolve_unit(height_expression, extent)
        end

        -- Reused controls may still have last frame's arranged percentage positions.
        if x_expression then
            control.x = resolve_unit(x_expression, parent_width)
        end
        if y_expression then
            control.y = resolve_unit(y_expression, parent_height)
        end
        local desired_size
        if control.measure then
            desired_size = control.measure(control, unconstrained_measure_constraint)
        end
        data.desired_size = desired_size

        -- Percentages under indefinite parents contribute intrinsic content during measurement.
        local intrinsic_width = width_percent ~= 0 and not definite_width
        local intrinsic_height = height_percent ~= 0 and not definite_height
        local auto_width = is_auto_unit(control.w) or intrinsic_width
        local auto_height = is_auto_unit(control.h) or intrinsic_height
        local content_width, content_height = 0, 0
        if desired_size then
            content_width = desired_size.x
            content_height = desired_size.y
        elseif auto_width or auto_height then
            if control.layout then
                local available_width = intrinsic_extent(node, 'x')
                local available_height = intrinsic_extent(node, 'y')
                content_width, content_height = layout_flex(node, available_width, available_height, true)
            else
                for i = 1, #node.children do
                    local child = node.children[i].control
                    local child_rect = ugui.internal.control_data[child.uid].render_rect
                    if auto_width then content_width = math.max(content_width, child.x + child_rect.width) end
                    if auto_height then content_height = math.max(content_height, child.y + child_rect.height) end
                end
            end
        end

        data.intrinsic_size = {x = content_width, y = content_height}

        if auto_width then
            local adjustment = 0
            if width_expression and (is_auto_unit(width_expression) or intrinsic_width) then
                local pixels = width_expression.pixels or 0
                local extent = width_percent == 0 and 0 or parent_width
                adjustment = pixels + width_percent * extent
            end
            rect.width = content_width + adjustment
        else
            rect.width = control.w
        end
        if auto_height then
            local adjustment = 0
            if height_expression and (is_auto_unit(height_expression) or intrinsic_height) then
                local pixels = height_expression.pixels or 0
                local extent = height_percent == 0 and 0 or parent_height
                adjustment = pixels + height_percent * extent
            end
            rect.height = content_height + adjustment
        else
            rect.height = control.h
        end

        rect.width = clamp_dimension(control, 'w', rect.width, parent_width)
            + data.ugui_padding_left + data.ugui_padding_right
        rect.height = clamp_dimension(control, 'h', rect.height, parent_height)
            + data.ugui_padding_top + data.ugui_padding_bottom
        if measure_start then
            ugui.internal.record_control_measure_time(control.uid, measure_start)
        end
    end, true)
    if section_start then
        ugui.internal.record_debug_end_frame_time('Measure', os.clock() - section_start)
        section_start = os.clock()
    end

    local window_rect = {
        x = 0,
        y = 0,
        width = ugui.internal.environment.window_size.x,
        height = ugui.internal.environment.window_size.y,
    }
    ugui.internal.foreach_scene_node(function(node)
        local control = node.control
        local data = ugui.internal.control_data[control.uid]
        local rect = data.render_rect
        local parent_control = node.parent and node.parent.control
        local pl, pr, pt, pb = 0, 0, 0, 0
        local parent_render_rect = window_rect
        if parent_control then
            local parent_data = ugui.internal.control_data[parent_control.uid]
            parent_render_rect = parent_data.render_rect
            pl, pr = parent_data.ugui_padding_left, parent_data.ugui_padding_right
            pt, pb = parent_data.ugui_padding_top, parent_data.ugui_padding_bottom
        end
        local parent_width = parent_render_rect.width - pl - pr
        local parent_height = parent_render_rect.height - pt - pb

        if not parent_control or not parent_control.layout then node.flex_rect = nil end
        if node.flex_rect then
            rect.width = node.flex_rect.width
            rect.height = node.flex_rect.height
        else
            rect.width = arrange_dimension(control, 'w', parent_width,
                data.ugui_padding_left + data.ugui_padding_right, data.intrinsic_size.x)
            rect.height = arrange_dimension(control, 'h', parent_height,
                data.ugui_padding_top + data.ugui_padding_bottom, data.intrinsic_size.y)
        end

        local x_expression = control._x_expression
        local y_expression = control._y_expression
        local x, y = control.x, control.y
        if x_expression then
            x = resolve_unit(x_expression, parent_width, rect.width)
        end
        if y_expression then
            y = resolve_unit(y_expression, parent_height, rect.height)
        end
        if node.flex_rect then
            x = node.flex_rect.x
            y = node.flex_rect.y
        end
        rect.x = x + parent_render_rect.x + pl
        rect.y = y + parent_render_rect.y + pt
        if control.layout then
            layout_flex(node, math.max(0, rect.width - data.ugui_padding_left - data.ugui_padding_right),
                math.max(0, rect.height - data.ugui_padding_top - data.ugui_padding_bottom), false)
        end
    end)
    if section_start then
        ugui.internal.record_debug_end_frame_time('Arrange', os.clock() - section_start)
        section_start = os.clock()
    end

    content_extent_cache = nil
    intrinsic_flex_cache = nil
    _sort_scene_children(ugui.internal.scene_root)

    -- Snapshot arranged bounds before the top-down metrics pass mutates bars.
    for i = 1, #ugui.internal.scene_root.children do
        include_scroll_descendants(ugui.internal.scene_root.children[i])
    end
    for i = 1, #ugui.internal.scene_root.children do
        update_scroll_metrics(ugui.internal.scene_root.children[i])
    end

    for i = 1, #ugui.internal.scene_root.children do
        apply_scroll_offsets(ugui.internal.scene_root.children[i], 0, 0)
    end
    if section_start then
        ugui.internal.record_debug_end_frame_time('Scroll layout', os.clock() - section_start)
    end

    -- 1. Input processing pass
    section_start = ugui.DEBUG and os.clock()
    ugui.internal.do_input_processing()
    ugui.internal.dispatch_input_events()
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
    local function draw_control_stroke(control)
        if not control.stroke then return end
        begin_control_rectangle_path(control)
        current_painter:stroke(
            ugui.internal.color_source_to_painter_color(control.stroke),
            control.stroke_style
        )
    end

    ---@param node SceneNode
    ---@param parent_opacity number
    local function draw_scene_node(node, parent_opacity)
        local base_control = node.control
        local control = ugui.internal.resolve_control_visual_props(base_control)
        node.control = control

        local draw_start = ugui.DEBUG and os.clock()

        local opacity = math.min(parent_opacity, control.opacity or 1)

        current_painter:save()
        local rotate_angle = control.rotate_z or 0
        if rotate_angle ~= 0 then
            local rotate_data = ugui.internal.control_data[control.uid]
            local rotate_rect = rotate_data.render_rect
            local center_x = rotate_rect.x + rotate_rect.width / 2
            local center_y = rotate_rect.y + rotate_rect.height / 2
            current_painter:translate(center_x, center_y)
            current_painter:rotate(rotate_angle)
            current_painter:translate(-center_x, -center_y)
        end
        current_painter:save()
        current_painter:set_alpha(opacity)
        draw_control_background(control)
        if control.draw then
            local data = ugui.internal.control_data[control.uid]
            control.draw(control, data)
        end
        draw_control_stroke(control)
        current_painter:restore()

        if draw_start then
            ugui.internal.record_control_draw_time(control.uid, draw_start)
        end

        local clip_x = control.x_overflow == 'clip' or control.x_overflow == 'scroll'
        local clip_y = control.y_overflow == 'clip' or control.y_overflow == 'scroll'
        if clip_x or clip_y then
            current_painter:save()
            local data = ugui.internal.control_data[control.uid]
            local rectangle = assert(data.render_rect)
            local window_size = ugui.internal.environment.window_size or {x = 1000000, y = 1000000}
            local unbounded_extent = math.max(window_size.x, window_size.y)
            if unbounded_extent == math.maxinteger then
                unbounded_extent = 1000000
            else
                unbounded_extent = math.min(unbounded_extent, 10000000)
            end
            current_painter:clip(ugui.internal.rect_to_painter_rect({
                x = clip_x and rectangle.x or rectangle.x + rectangle.width / 2 - unbounded_extent,
                y = clip_y and rectangle.y or rectangle.y + rectangle.height / 2 - unbounded_extent,
                width = clip_x and rectangle.width or unbounded_extent * 2,
                height = clip_y and rectangle.height or unbounded_extent * 2,
            }))
        end

        local children = node.children
        for i = 1, #children do
            draw_scene_node(children[i], opacity)
        end

        if clip_x or clip_y then
            current_painter:restore()
        end
        current_painter:restore()
        node.control = base_control
    end

    local scene_nodes = ugui.internal.scene_root.children
    local debug_draw_time = 0
    local debug_uids = ugui.DEBUG and ugui.internal.debug_overlay_control_uids
    for i = 1, #scene_nodes do
        local node = scene_nodes[i]
        local uid = node.control.uid
        local is_debug = debug_uids and (uid == debug_uids.panel
            or uid == debug_uids.keyboard_marker or uid == debug_uids.mouse_marker)
        if is_debug then
            local start = os.clock()
            ugui.internal.pause_debug_profile(true)
            draw_scene_node(node, 1)
            ugui.internal.pause_debug_profile(false)
            debug_draw_time = debug_draw_time + os.clock() - start
        else
            draw_scene_node(node, 1)
        end
    end
    if section_start then
        ugui.internal.record_debug_end_frame_time('Rendering', os.clock() - section_start - debug_draw_time)
        ugui.internal.record_debug_end_frame_time('Debug overlay', debug_draw_time)
    end
    ugui.internal.finish_debug_profile()

    current_painter:restore()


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
