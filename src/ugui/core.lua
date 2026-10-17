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
---@field public auto boolean? True for the auto-size unit returned by `ugui.auto()`.
---Public API: don't construct this manually.
---Start with `ugui.px`, `ugui.pct`, or `ugui.auto` and use arithmetic operators to combine them.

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
        auto = left_auto or nil,
    }, unit_mt)
end

unit_mt.__mul = function(left, right)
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
    }, unit_mt)
end

---@param value number|UguiUnit
---@param extent number
---@return number
local function resolve_unit(value, extent)
    if type(value) == 'number' then
        return value
    end
    assert(getmetatable(value) == unit_mt and not is_auto_unit(value),
        'expected a number or resolvable UguiUnit')
    return value.percent * extent + value.pixels
end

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

    local dimension = axis == 'x' and 'w' or 'h'
    local expression_key = axis == 'x' and '_w_expression' or '_h_expression'
    local expression = parent_control[expression_key]
    if is_auto_unit(expression) or is_auto_unit(parent_control[dimension]) then
        return 0, false
    end
    if expression then
        if expression.percent == 0 then
            return resolve_unit(expression, 0), true
        end
        local extent, definite = parent_content_extent(parent_node.parent, axis)
        return resolve_unit(expression, extent), definite
    end

    assert(type(parent_control[dimension]) == 'number',
        'expected parent dimension to be a number')
    return parent_control[dimension], true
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

    if ugui.internal.hovered_node and ugui.internal.hovered_node.control.uid == control.uid then
        return ugui.visual_states.hovered
    end

    return ugui.visual_states.normal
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

    local function assert_core_property(property, expected_type)
        assert(type(core_properties[property]) == expected_type,
            string.format('core_properties.%s must be a %s.', property, expected_type))
    end
    assert_core_property('text_antialiased', 'boolean')
    assert(type(core_properties.text_color) == 'table' or type(core_properties.text_color) == 'string'
        or (type(core_properties.text_color) == 'number' and math.type(core_properties.text_color) == 'integer'),
        'core_properties.text_color must be a color source.')
    assert_core_property('font_size', 'number')
    assert_core_property('font_name', 'string')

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
    ugui.internal.current_parent = ugui.internal.scene_root
    ugui.internal.scene_node_order = 0
end

local unconstrained_measure_constraint = {x = math.huge, y = math.huge}

---@param control UguiControl
---@param axis 'w'|'h'
---@param extent number
---@param padding number
---@param intrinsic number
---@return number
local function arrange_dimension(control, axis, extent, padding, intrinsic)
    local expression = control[axis == 'w' and '_w_expression' or '_h_expression']
    if is_auto_unit(control[axis]) then
        local adjustment = expression and (expression.pixels or 0)
            + (expression.percent or 0) * extent or 0
        return intrinsic + adjustment + padding
    end
    local size = expression and resolve_unit(expression, extent) or control[axis]
    control[axis] = size
    return size + padding
end

local function include_scroll_descendants(descendant, owner_uid, content_right, content_bottom)
    if descendant.control._ugui_scrollbar_owner_uid == owner_uid then
        return content_right, content_bottom
    end
    local child_rect = ugui.internal.control_data[descendant.control.uid].render_rect
    content_right = math.max(content_right, child_rect.x + child_rect.width)
    content_bottom = math.max(content_bottom, child_rect.y + child_rect.height)
    for i = 1, #descendant.children do
        content_right, content_bottom = include_scroll_descendants(descendant.children[i], owner_uid,
            content_right, content_bottom)
    end
    return content_right, content_bottom
end

local function update_scroll_metrics(node)
    local control = node.control
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect
    local content_right = rectangle.x + rectangle.width
    local content_bottom = rectangle.y + rectangle.height

    for i = 1, #node.children do
        content_right, content_bottom = include_scroll_descendants(node.children[i], control.uid,
            content_right, content_bottom)
    end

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

    _sort_scene_children(ugui.internal.scene_root)

    local section_start = ugui.DEBUG and os.clock()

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

        local parent_width, definite_width = 0, true
        local parent_height, definite_height = 0, true
        if width_percent ~= 0 or x_expression then
            parent_width, definite_width = parent_content_extent(node.parent, 'x')
        end
        if height_percent ~= 0 or y_expression then
            parent_height, definite_height = parent_content_extent(node.parent, 'y')
        end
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
            local stack = control.stack
            local stack_gap = control.stack_gap or 0
            local stack_extent = 0
            for i = 1, #node.children do
                local child = node.children[i].control
                local child_rect = ugui.internal.control_data[child.uid].render_rect
                if stack and i > 1 then
                    stack_extent = stack_extent + stack_gap
                end
                if stack == 'h' then
                    stack_extent = stack_extent + child.x + child_rect.width
                elseif stack == 'v' then
                    stack_extent = stack_extent + child.y + child_rect.height
                end
                if auto_width then
                    content_width = stack == 'h' and math.max(content_width, stack_extent)
                        or math.max(content_width, child.x + child_rect.width)
                end
                if auto_height then
                    content_height = stack == 'v' and math.max(content_height, stack_extent)
                        or math.max(content_height, child.y + child_rect.height)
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

        rect.width = rect.width + data.ugui_padding_left + data.ugui_padding_right
        rect.height = rect.height + data.ugui_padding_top + data.ugui_padding_bottom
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

        rect.width = arrange_dimension(control, 'w', parent_width,
            data.ugui_padding_left + data.ugui_padding_right, data.intrinsic_size.x)
        rect.height = arrange_dimension(control, 'h', parent_height,
            data.ugui_padding_top + data.ugui_padding_bottom, data.intrinsic_size.y)

        local x_expression = control._x_expression
        local y_expression = control._y_expression
        if x_expression then
            control.x = resolve_unit(x_expression, parent_width)
        end
        if y_expression then
            control.y = resolve_unit(y_expression, parent_height)
        end
        local x, y = control.x, control.y
        if parent_control and parent_control.stack then
            local offset = node.parent.stack_offset or 0
            if parent_control.stack == 'h' then
                x = offset + x
                node.parent.stack_offset = x + rect.width + (parent_control.stack_gap or 0)
            else
                y = offset + y
                node.parent.stack_offset = y + rect.height + (parent_control.stack_gap or 0)
            end
        end
        rect.x = x + parent_render_rect.x + pl
        rect.y = y + parent_render_rect.y + pt
        node.stack_offset = 0
    end)
    if section_start then
        ugui.internal.record_debug_end_frame_time('Arrange', os.clock() - section_start)
        section_start = os.clock()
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
        elseif size == 'fill' then
            image_width = rectangle.width
            image_height = rectangle.height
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
            if control.background_align_x == ugui.alignment.center then
                origin_x = origin_x + (rectangle.width - image_width) / 2
            elseif control.background_align_x == ugui.alignment['end'] then
                origin_x = origin_x + rectangle.width - image_width
            end
            if control.background_align_y == ugui.alignment.center then
                origin_y = origin_y + (rectangle.height - image_height) / 2
            elseif control.background_align_y == ugui.alignment['end'] then
                origin_y = origin_y + rectangle.height - image_height
            end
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
