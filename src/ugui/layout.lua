--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local layout_unconstrained_measure_constraint = {x = math.huge, y = math.huge}

---@param control UguiControl
---@param axis 'w'|'h'
---@param extent number
---@param padding number
---@param intrinsic number
---@param unconstrained boolean? Preserve the raw flex basis before applying min/max.
---@return number
local function layout_arrange_dimension(control, axis, extent, padding, intrinsic, unconstrained)
    local expression = control[axis == 'w' and '_w_expression' or '_h_expression']
    if is_auto_unit(control[axis]) then
        local adjustment = expression and expression[1] + expression[2] * extent or 0
        local size = intrinsic + adjustment
        return (unconstrained and math.max(0, size) or clamp_dimension(control, axis, size, extent)) + padding
    end
    local size = expression and resolve_unit(expression, extent) or control[axis]
    control[axis] = size
    return (unconstrained and math.max(0, size) or clamp_dimension(control, axis, size, extent)) + padding
end

local function layout_flex_spacing(alignment, free, count)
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

---@class _UguiInternalFlexItem
---@field package [1] _UguiInternalSceneNode
---@field package [2] number Base size including padding.
---@field package [3] number Content base size.
---@field package [4] number Main size.
---@field package [5] number Cross size.
---@field package [6] number Main margin.
---@field package [7] number Cross margin.
---@field package [8] number Minimum size.
---@field package [9] number Maximum size.
---@field package [10] number Cross padding.
---@field package [11] number Grow factor.
---@field package [12] number Shrink factor.
---@field package [13] boolean Frozen state.
---@field package [14] number Constraint violation.

---@class _UguiInternalFlexLine
---@field package [1] _UguiInternalFlexItem[]
---@field package [2] number Main size.
---@field package [3] number Cross size.

---@type 1, 2, 3, 4, 5
local FI_NODE, FI_BASE, FI_CONTENT_BASE, FI_MAIN, FI_CROSS = 1, 2, 3, 4, 5
---@type 6, 7, 8, 9
local FI_MAIN_MARGIN, FI_CROSS_MARGIN, FI_MINIMUM, FI_MAXIMUM = 6, 7, 8, 9
---@type 10, 11, 12, 13, 14
local FI_CROSS_PADDING, FI_GROW, FI_SHRINK, FI_FROZEN, FI_VIOLATION = 10, 11, 12, 13, 14
---@type 1, 2, 3
local FL_ITEMS, FL_MAIN, FL_CROSS = 1, 2, 3

-- Resolve flexible lengths with freezing
---@param line _UguiInternalFlexLine
local function layout_flex_lengths(line, available, gap)
    local used = line[FL_MAIN]
    if used == available then return end
    local growing = used < available
    local initial_free = available - gap * math.max(0, #line[FL_ITEMS] - 1)
    local weight, factors, active = 0, 0, 0
    for _, item in ipairs(line[FL_ITEMS]) do
        local factor = growing and item[FI_GROW] or item[FI_SHRINK]
        item[FI_FROZEN] = factor == 0 or (growing and item[FI_BASE] > item[FI_MAIN])
            or (not growing and item[FI_BASE] < item[FI_MAIN])
        initial_free = initial_free - item[FI_MAIN_MARGIN] - (item[FI_FROZEN] and item[FI_MAIN] or item[FI_BASE])
        if not item[FI_FROZEN] then
            factors = factors + factor
            weight = weight + (growing and factor or factor * item[FI_CONTENT_BASE])
            active = active + 1
        end
    end
    local remaining_free = initial_free
    for _ = 1, #line[FL_ITEMS] + 1 do
        if active == 0 or weight == 0 then break end
        local free = remaining_free
        if factors < 1 and math.abs(initial_free * factors) < math.abs(free) then
            free = initial_free * factors
        end
        local violation = 0
        for _, item in ipairs(line[FL_ITEMS]) do
            if not item[FI_FROZEN] then
                local factor = growing and item[FI_GROW] or item[FI_SHRINK] * item[FI_CONTENT_BASE]
                local target = item[FI_BASE] + free * factor / weight
                item[FI_MAIN] = math.max(item[FI_MINIMUM], math.min(item[FI_MAXIMUM], target))
                item[FI_VIOLATION] = item[FI_MAIN] - target
                violation = violation + item[FI_VIOLATION]
            end
        end
        if math.abs(violation) < 0.000001 then break end
        remaining_free = available - gap * math.max(0, #line[FL_ITEMS] - 1)
        weight, factors, active = 0, 0, 0
        for _, item in ipairs(line[FL_ITEMS]) do
            if not item[FI_FROZEN] and ((violation > 0 and item[FI_VIOLATION] > 0)
                    or (violation < 0 and item[FI_VIOLATION] < 0)) then
                item[FI_FROZEN] = true
            end
            remaining_free = remaining_free - item[FI_MAIN_MARGIN] - (item[FI_FROZEN] and item[FI_MAIN] or item[FI_BASE])
            if not item[FI_FROZEN] then
                local factor = growing and item[FI_GROW] or item[FI_SHRINK]
                factors = factors + factor
                weight = weight + (growing and factor or factor * item[FI_CONTENT_BASE])
                active = active + 1
            end
        end
    end
end

local function layout_intrinsic_extent(node, axis)
    local extent, definite = parent_content_extent(node, axis)
    if definite then return extent end
    local parent_extent = parent_content_extent(node.parent, axis)
    local _, maximum = dimension_bounds(node.control, axis == 'x' and 'w' or 'h', parent_extent)
    return maximum < math.huge and maximum or nil
end

local layout_intrinsic_flex_cache
local layout_flex

local function layout_compute_flex_layout(node, width, height, intrinsic)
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
    local reflow = not intrinsic
    if intrinsic then
        for _, child_node in ipairs(node.children) do
            local child = child_node.control
            if child.layout and not child.measure and is_auto_unit(child[cross_axis]) then
                reflow = true
                break
            end
        end
    end
    local gap = math.max(0, resolve_unit(layout._gap or 0, main_extent or 0))
    local cross_gap = math.max(0, resolve_unit(layout._cross_gap or layout._gap or 0, cross_extent or 0))
    ---@type _UguiInternalFlexLine[]
    local lines = {{{}, 0, 0}}
    ---@type _UguiInternalFlexLine
    local line = lines[1]
    local line_count = 0
    for _, child_node in ipairs(node.children) do
        local child = child_node.control
        if child._ugui_scrollbar_owner_uid == node.control._uid then goto continue end
        local data = ugui.internal.control_data[child._uid]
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
            local cw, ch = layout_intrinsic_extent(child_node, 'x'), layout_intrinsic_extent(child_node, 'y')
            if row then ch = stretched else cw = stretched end
            local iw, ih = layout_flex(child_node, cw, ch, true)
            if row then data.intrinsic_size.x = iw else data.intrinsic_size.y = ih end
        end
        local w = layout_arrange_dimension(child, 'w', width or 0, horizontal_padding, data.intrinsic_size.x, row)
        local h = layout_arrange_dimension(child, 'h', height or 0, vertical_padding, data.intrinsic_size.y, not row)
        if intrinsic then
            local we, he = child._w_expression, child._h_expression
            if width == nil and we and we[2] ~= 0 then
                w = clamp_dimension(child, 'w', data.intrinsic_size.x + we[1], 0)
                    + horizontal_padding
            end
            if height == nil and he and he[2] ~= 0 then
                h = clamp_dimension(child, 'h', data.intrinsic_size.y + he[1], 0)
                    + vertical_padding
            end
        end
        local base = row and w or h
        local basis = child_layout._basis
        if basis and not is_auto_unit(basis) then
            if main_extent or type(basis) == 'number' or basis[2] == 0 then
                base = math.max(0, resolve_unit(basis, main_extent or 0)) + main_padding
            end
        end
        local minimum, maximum = dimension_bounds(child, main_axis, main_extent or 0)
        minimum, maximum = minimum + main_padding, maximum + main_padding
        local main = math.max(minimum, math.min(maximum, base))
        local cross = row and h or w
        if wrap ~= 'nowrap' and main_extent and line_count > 0
            and line[FL_MAIN] + gap + main_margin + main > main_extent then
            line = {{}, 0, 0}
            lines[#lines + 1] = line
            line_count = 0
        end
        if line_count > 0 then line[FL_MAIN] = line[FL_MAIN] + gap end
        line_count = line_count + 1
        if reflow then
            ---@type _UguiInternalFlexItem
            local item = {
                child_node,
                base,
                math.max(0, base - main_padding),
                main,
                cross,
                main_margin,
                cross_margin,
                minimum,
                maximum,
                cross_padding,
                child_layout._grow or 0,
                child_layout._shrink or 1,
                false,
                0,
            }
            line[FL_ITEMS][#line[FL_ITEMS] + 1] = item
        end
        line[FL_MAIN] = line[FL_MAIN] + main_margin + main
        line[FL_CROSS] = math.max(line[FL_CROSS], cross_margin + cross)
        ::continue::
    end
    local natural_main, natural_cross = 0, cross_gap * math.max(0, #lines - 1)
    for _, current in ipairs(lines) do
        natural_main = math.max(natural_main, current[FL_MAIN])
        natural_cross = natural_cross + current[FL_CROSS]
    end
    if not reflow then
        return row and natural_main or natural_cross, row and natural_cross or natural_main
    end
    for _, current in ipairs(lines) do
        if main_extent then layout_flex_lengths(current, main_extent, gap) end
        current[FL_MAIN] = gap * math.max(0, #current[FL_ITEMS] - 1)
        current[FL_CROSS] = 0
        for _, item in ipairs(current[FL_ITEMS]) do
            current[FL_MAIN] = current[FL_MAIN] + item[FI_MAIN_MARGIN] + item[FI_MAIN]
            local child = item[FI_NODE].control
            local child_data = ugui.internal.control_data[child._uid]
            if child.layout and is_auto_unit(child[cross_axis]) and not child.measure then
                local child_main_padding = row
                    and (child_data.ugui_padding_left + child_data.ugui_padding_right)
                    or (child_data.ugui_padding_top + child_data.ugui_padding_bottom)
                local cw, ch = layout_intrinsic_extent(item[FI_NODE], 'x'), layout_intrinsic_extent(item[FI_NODE], 'y')
                if row then
                    cw = math.max(0, item[FI_MAIN] - child_main_padding)
                else
                    ch = math.max(0, item[FI_MAIN] - child_main_padding)
                end
                local iw, ih = layout_flex(item[FI_NODE], cw, ch, true)
                if row then
                    child_data.intrinsic_size.y = ih
                else
                    child_data.intrinsic_size.x = iw
                end
                item[FI_CROSS] = layout_arrange_dimension(child, cross_axis, cross_extent or 0,
                    item[FI_CROSS_PADDING], row and ih or iw)
            end
            current[FL_CROSS] = math.max(current[FL_CROSS], item[FI_CROSS_MARGIN] + item[FI_CROSS])
        end
    end
    natural_cross = cross_gap * math.max(0, #lines - 1)
    for _, current in ipairs(lines) do natural_cross = natural_cross + current[FL_CROSS] end
    if intrinsic then
        return row and natural_main or natural_cross, row and natural_cross or natural_main
    end
    local content_align = layout._align_content or 'stretch'
    local cross_free = cross_extent - natural_cross
    if wrap == 'nowrap' then
        lines[1][FL_CROSS] = cross_extent
        cross_free = 0
    elseif content_align == 'stretch' and cross_free > 0 then
        for _, current in ipairs(lines) do current[FL_CROSS] = current[FL_CROSS] + cross_free / #lines end
        cross_free = 0
    end
    local cross_position, cross_spacing = layout_flex_spacing(content_align, cross_free, #lines)
    for _, current in ipairs(lines) do
        local main_position, main_spacing = layout_flex_spacing(layout._justify_content or 'start',
            main_extent - current[FL_MAIN], #current[FL_ITEMS])
        for _, item in ipairs(current[FL_ITEMS]) do
            local child = item[FI_NODE].control
            local align = child.layout and child.layout._align_self or 'auto'
            if align == 'auto' then align = layout._align_items or 'stretch' end
            if align == 'stretch' and is_auto_unit(child[cross_axis]) then
                item[FI_CROSS] = clamp_dimension(child, cross_axis,
                        current[FL_CROSS] - item[FI_CROSS_MARGIN] - item[FI_CROSS_PADDING], cross_extent)
                    + item[FI_CROSS_PADDING]
            end
            local cross_offset = layout_flex_spacing(align,
                current[FL_CROSS] - item[FI_CROSS] - item[FI_CROSS_MARGIN], 1)
            local main_position_with_margin = main_position + item[FI_MAIN_MARGIN]
            local main = reverse and main_extent - main_position_with_margin - item[FI_MAIN] or main_position_with_margin
            local cross = cross_position + cross_offset + item[FI_CROSS_MARGIN]
            if wrap == 'wrap-reverse' then cross = cross_extent - cross - item[FI_CROSS] end
            item[FI_NODE].flex_rect = {
                x = row and main or cross,
                y = row and cross or main,
                width = row and item[FI_MAIN] or item[FI_CROSS],
                height = row and item[FI_CROSS] or item[FI_MAIN],
            }
            main_position = main_position + item[FI_MAIN_MARGIN] + item[FI_MAIN] + gap + main_spacing
        end
        cross_position = cross_position + current[FL_CROSS] + cross_gap + cross_spacing
    end
    return row and natural_main or natural_cross, row and natural_cross or natural_main
end

layout_flex = function(node, width, height, intrinsic)
    if #node.children == 0 then return 0, 0 end
    if not intrinsic or not layout_intrinsic_flex_cache then
        return layout_compute_flex_layout(node, width, height, intrinsic)
    end
    local entries = layout_intrinsic_flex_cache[node]
    if entries then
        for i = 1, #entries do
            local entry = entries[i]
            if entry[1] == width and entry[2] == height then
                return entry[3], entry[4]
            end
        end
    else
        entries = {}
        layout_intrinsic_flex_cache[node] = entries
    end
    local x, y = layout_compute_flex_layout(node, width, height, true)
    entries[#entries + 1] = {width, height, x, y}
    return x, y
end

local function layout_sort_control_cmp(a, b)
    local a_z_index = a.control.z_index or 0
    local b_z_index = b.control.z_index or 0
    if a_z_index == b_z_index then
        return a.order < b.order
    end
    return a_z_index < b_z_index
end

local function layout_sort_scene_children(node)
    local children = node.children
    for i = 2, #children do
        if layout_sort_control_cmp(children[i], children[i - 1]) then
            table.sort(children, layout_sort_control_cmp)
            break
        end
    end
end

local function layout_include_scroll_descendants(node)
    layout_sort_scene_children(node)
    local control = node.control
    local rectangle = ugui.internal.control_data[control._uid].render_rect
    local subtree_right = rectangle.x + rectangle.width
    local subtree_bottom = rectangle.y + rectangle.height
    local content_right, content_bottom = -math.huge, -math.huge
    for i = 1, #node.children do
        local child = node.children[i]
        local right, bottom = layout_include_scroll_descendants(child)
        if child.control._ugui_scrollbar_owner_uid ~= control._uid then
            content_right = math.max(content_right, right)
            content_bottom = math.max(content_bottom, bottom)
        end
        subtree_right = math.max(subtree_right, right)
        subtree_bottom = math.max(subtree_bottom, bottom)
    end
    node.scroll_content_right = content_right
    node.scroll_content_bottom = content_bottom
    if control.x_overflow == 'clip' or control.x_overflow == 'scroll' then
        subtree_right = rectangle.x + rectangle.width
    end
    if control.y_overflow == 'clip' or control.y_overflow == 'scroll' then
        subtree_bottom = rectangle.y + rectangle.height
    end
    return subtree_right, subtree_bottom
end

local function layout_update_scroll_metrics(node, offset_x, offset_y)
    offset_x, offset_y = offset_x or 0, offset_y or 0
    local control = node.control
    local data = ugui.internal.control_data[control._uid]
    local rectangle = data.render_rect
    local desired = data.desired_size
    local content_width = math.max(0, node.scroll_content_right - rectangle.x,
        desired and desired.x or -math.huge)
    local content_height = math.max(0, node.scroll_content_bottom - rectangle.y,
        desired and desired.y or -math.huge)
    local scroll_x_enabled = control.x_overflow == 'scroll'
    local scroll_y_enabled = control.y_overflow == 'scroll'
    local thickness = ugui.scrollbar_base.scrollbar_thickness
    local has_x_overflow, has_y_overflow = false, false
    local viewport_width, viewport_height = rectangle.width, rectangle.height
    for _ = 1, 3 do
        has_x_overflow = scroll_x_enabled and content_width > viewport_width
        has_y_overflow = scroll_y_enabled and content_height > viewport_height
        viewport_width = math.max(0, rectangle.width - (has_y_overflow and thickness or 0))
        viewport_height = math.max(0, rectangle.height - (has_x_overflow and thickness or 0))
    end
    node.overflow_viewport = {width = viewport_width, height = viewport_height}
    local scrollable_width = content_width
    local scrollable_height = content_height
    data.ugui_scroll_content_width = scrollable_width
    data.ugui_scroll_content_height = scrollable_height
    data.ugui_scroll_range_x = scroll_x_enabled and math.max(0, scrollable_width - viewport_width) or 0
    data.ugui_scroll_range_y = scroll_y_enabled and math.max(0, scrollable_height - viewport_height) or 0
    data.ugui_scroll_has_x = has_x_overflow
    data.ugui_scroll_has_y = has_y_overflow
    data.ugui_scroll_x = data.ugui_scroll_has_x
        and ugui.internal.clamp(data.ugui_scroll_x or 0, 0, 1) or 0
    data.ugui_scroll_y = data.ugui_scroll_has_y
        and ugui.internal.clamp(data.ugui_scroll_y or 0, 0, 1) or 0

    for i = 1, #node.children do
        local child = node.children[i]
        local child_control = child.control
        if child_control._ugui_scrollbar_owner_uid ~= control._uid then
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
        local child_data = ugui.internal.control_data[child_control._uid]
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
        local lines = math.max(1, math.ceil(content_size))
        local page_count = math.max(1, math.floor(bar_length))
        local max_line = math.max(0, lines - page_count)
        child_control.lines = lines
        child_control.line_size = 1
        child_control.line = math.floor(value * max_line + 0.5)
        child_data.line = child_control.line
        child_data.value = value
        child_data.primary = child_data.line
        ::continue::
    end

    if offset_x ~= 0 then rectangle.x = rectangle.x - offset_x end
    if offset_y ~= 0 then rectangle.y = rectangle.y - offset_y end
    local own_offset_x = data.ugui_scroll_range_x * data.ugui_scroll_x
    local own_offset_y = data.ugui_scroll_range_y * data.ugui_scroll_y
    node.scroll_x, node.scroll_y = own_offset_x, own_offset_y
    local child_offset_x = offset_x + own_offset_x
    local child_offset_y = offset_y + own_offset_y
    for i = 1, #node.children do
        local child = node.children[i]
        if child.control._ugui_scrollbar_owner_uid == control._uid then
            layout_update_scroll_metrics(child, offset_x, offset_y)
            goto continue
        end

        layout_update_scroll_metrics(child, child_offset_x, child_offset_y)
        ::continue::
    end
end

local function layout_dimension_depends_on_parent(expression, minimum, maximum)
    return (expression and expression[2] ~= 0)
        or type(minimum) == 'table' or type(maximum) == 'table'
end

layout_scene = function()
    local section_start = ugui.DEBUG and os.clock()

    content_extent_cache = {}
    layout_intrinsic_flex_cache = {}
    -- Measure
    ugui.internal.foreach_scene_node(function(node)
        local measure_start = ugui.DEBUG and os.clock()
        local control = node.control
        local data = ugui.internal.control_data[control._uid]
        local rect = data.render_rect

        local width_expression = control._w_expression
        local height_expression = control._h_expression
        local x_expression = control._x_expression
        local y_expression = control._y_expression
        local width_percent = width_expression and width_expression[2] or 0
        local height_percent = height_expression and height_expression[2] or 0

        local parent_width, definite_width = 0, false
        local parent_height, definite_height = 0, false
        if layout_dimension_depends_on_parent(width_expression, control.minw, control.maxw)
            or (x_expression and x_expression[2] ~= 0) then
            parent_width, definite_width = parent_content_extent(node.parent, 'x')
        end
        if layout_dimension_depends_on_parent(height_expression, control.minh, control.maxh)
            or (y_expression and y_expression[2] ~= 0) then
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
            desired_size = control.measure(control, layout_unconstrained_measure_constraint)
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
                local available_width = layout_intrinsic_extent(node, 'x')
                local available_height = layout_intrinsic_extent(node, 'y')
                content_width, content_height = layout_flex(node, available_width, available_height, true)
            else
                for i = 1, #node.children do
                    local child = node.children[i].control
                    if child._ugui_scrollbar_owner_uid ~= control._uid then
                        local child_rect = ugui.internal.control_data[child._uid].render_rect
                        if auto_width then content_width = math.max(content_width, child.x + child_rect.width) end
                        if auto_height then content_height = math.max(content_height, child.y + child_rect.height) end
                    end
                end
            end
        end

        data.intrinsic_size = {x = content_width, y = content_height}

        if auto_width then
            local adjustment = 0
            if width_expression and (is_auto_unit(width_expression) or intrinsic_width) then
                local pixels = width_expression[1]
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
                local pixels = height_expression[1]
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
            ugui.internal.record_control_measure_time(control._uid, measure_start)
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
        local data = ugui.internal.control_data[control._uid]
        local rect = data.render_rect
        local parent_control = node.parent and node.parent.control
        local pl, pr, pt, pb = 0, 0, 0, 0
        local parent_render_rect = window_rect
        if parent_control then
            local parent_data = ugui.internal.control_data[parent_control._uid]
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
            if layout_dimension_depends_on_parent(control._w_expression, control.minw, control.maxw) then
                rect.width = layout_arrange_dimension(control, 'w', parent_width,
                    data.ugui_padding_left + data.ugui_padding_right, data.intrinsic_size.x)
            end
            if layout_dimension_depends_on_parent(control._h_expression, control.minh, control.maxh) then
                rect.height = layout_arrange_dimension(control, 'h', parent_height,
                    data.ugui_padding_top + data.ugui_padding_bottom, data.intrinsic_size.y)
            end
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
        if control.layout and #node.children > 0 then
            layout_flex(node, math.max(0, rect.width - data.ugui_padding_left - data.ugui_padding_right),
                math.max(0, rect.height - data.ugui_padding_top - data.ugui_padding_bottom), false)
        end
    end)
    if section_start then
        ugui.internal.record_debug_end_frame_time('Arrange', os.clock() - section_start)
        section_start = os.clock()
    end

    content_extent_cache = nil
    layout_intrinsic_flex_cache = nil
    layout_sort_scene_children(ugui.internal.scene_root)

    for i = 1, #ugui.internal.scene_root.children do
        layout_include_scroll_descendants(ugui.internal.scene_root.children[i])
    end
    for i = 1, #ugui.internal.scene_root.children do
        layout_update_scroll_metrics(ugui.internal.scene_root.children[i])
    end

    ugui.internal.foreach_scene_node(function(node)
        local control = node.control
        local rect = ugui.internal.control_data[control._uid].render_rect
        -- Geometry mirrors are only for the retained-transition snapshot protocol.
        control._render_rect = rect
        local parent_control = node.parent and node.parent.control
        local parent_rect = parent_control and ugui.internal.control_data[parent_control._uid].render_rect
        local fixed = parent_control and control._ugui_scrollbar_owner_uid == parent_control._uid
        -- Store unscrolled local geometry so retained exits follow later scroll changes.
        local scroll_x = not fixed and (node.parent.scroll_x or 0) or 0
        local scroll_y = not fixed and (node.parent.scroll_y or 0) or 0
        control.rectangle = {
            x = rect.x - (parent_rect and parent_rect.x or 0) + scroll_x,
            y = rect.y - (parent_rect and parent_rect.y or 0) + scroll_y,
            width = rect.width,
            height = rect.height,
        }
    end)
    if section_start then
        ugui.internal.record_debug_end_frame_time('Scroll layout', os.clock() - section_start)
    end
end

sort_scene = function()
    layout_sort_scene_children(ugui.internal.scene_root)
    ugui.internal.foreach_scene_node(layout_sort_scene_children)
end
