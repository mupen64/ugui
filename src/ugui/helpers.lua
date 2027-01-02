--
-- Copyright (c) 2027, Mupen64 Organization (https://mupen64.com)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---Reads a color source's RGBA float channels without allocating.
---@param source UguiColorSource The color source.
---@return number r
---@return number g
---@return number b
---@return number a
ugui.internal.color_source_channels = function(source)
    if math.type(source) == 'integer' then
        return ((source >> 24) & 0xFF) / 255.0,
            ((source >> 16) & 0xFF) / 255.0,
            ((source >> 8) & 0xFF) / 255.0,
            (source & 0xFF) / 255.0
    end

    if type(source) == 'string' then
        local r = tonumber(source:sub(2, 3), 16)
        local g = tonumber(source:sub(4, 5), 16)
        local b = tonumber(source:sub(6, 7), 16)
        local a = tonumber(source:sub(8, 9), 16)
        return (r or 0) / 255.0,
            (g or 0) / 255.0,
            (b or 0) / 255.0,
            (a or 255) / 255.0
    end

    if source[1] or source[2] or source[3] or source[4] then
        if math.type(source[1]) == 'float' or math.type(source[2]) == 'float' or math.type(source[3]) == 'float' then
            return source[1] or 0.0,
                source[2] or 0.0,
                source[3] or 0.0,
                source[4] or 1.0
        end

        return (source[1] or 0) / 255.0,
            (source[2] or 0) / 255.0,
            (source[3] or 0) / 255.0,
            (source[4] or 255) / 255.0
    end

    if math.type(source.r) == 'float' or math.type(source.g) == 'float' or math.type(source.b) == 'float' then
        return source.r or 0.0,
            source.g or 0.0,
            source.b or 0.0,
            source.a or 1.0
    end

    if math.type(source.r) == 'integer' or math.type(source.g) == 'integer' or math.type(source.b) == 'integer' then
        return (source.r or 0) / 255.0,
            (source.g or 0) / 255.0,
            (source.b or 0) / 255.0,
            (source.a or 255) / 255.0
    end

    if type(source) == 'table' then
        return 0.0, 0.0, 0.0, 1.0
    end

    error('Invalid color source: ' .. tostring(source), 2)
end

---Converts a color source to an RGBA float color.
---@param source UguiColorSource The color source.
---@return UguiRGBAF # The converted color.
ugui.color_source_to_rgbaf = function(source)
    local r, g, b, a = ugui.internal.color_source_channels(source)
    return {r = r, g = g, b = b, a = a}
end

---Converts a `UguiColorSource` to an `UguiRGBA8`.
---@param source UguiColorSource The color source.
---@return UguiRGBA8 color
ugui.color_source_to_rgba8 = function(source)
    local color = ugui.color_source_to_rgbaf(source)
    return {
        r = math.tointeger(math.floor(color.r * 255.0 + 0.5)),
        g = math.tointeger(math.floor(color.g * 255.0 + 0.5)),
        b = math.tointeger(math.floor(color.b * 255.0 + 0.5)),
        a = math.tointeger(math.floor(color.a * 255.0 + 0.5)),
    }
end

---Inverts the RGB channels of a color source while preserving its alpha.
---@param source UguiColorSource The color source.
---@return UguiRGBAF # The inverted color.
ugui.invert_color = function(source)
    local color = ugui.color_source_to_rgbaf(source)
    return {
        r = 1.0 - color.r,
        g = 1.0 - color.g,
        b = 1.0 - color.b,
        a = color.a,
    }
end

---Converts a color source to the painter API's color table type.
---@param source ColorSource The color source.
---@return PainterColorTable # The converted color.
ugui.internal.color_source_to_painter_color = function(source)
    local r, g, b, a = ugui.internal.color_source_channels(source)
    return {r = r, g = g, b = b, a = a}
end

-- Painters read their arguments by the time the path is drawn, so the drawing code can hand them the same tables every
-- time instead of allocating. Each is only valid until the next call of the same function.
local scratch_color = {r = 0, g = 0, b = 0, a = 0}
local scratch_rect = {x = 0, y = 0, w = 0, h = 0}
local scratch_text_style = {family = '', size = 0}

---Like `color_source_to_painter_color`, but returns a shared table. Only for handing straight to a painter.
---@param source UguiColorSource The color source.
---@return PainterColorTable # The converted color.
ugui.internal.scratch_painter_color = function(source)
    scratch_color.r, scratch_color.g, scratch_color.b, scratch_color.a = ugui.internal.color_source_channels(source)
    return scratch_color
end

---Returns a shared painter rectangle. Only for handing straight to a painter.
---@return PainterRect rect
ugui.internal.scratch_painter_xywh = function(x, y, w, h)
    scratch_rect.x, scratch_rect.y, scratch_rect.w, scratch_rect.h = x, y, w, h
    return scratch_rect
end

---Like `rect_to_painter_rect`, but returns a shared table. Only for handing straight to a painter.
---@param rect UguiRect The rectangle.
---@param inflate number? The amount to inflate the rectangle by, as in `inflate_rect`.
---@return PainterRect rect
ugui.internal.scratch_painter_rect = function(rect, inflate)
    inflate = inflate or 0
    return ugui.internal.scratch_painter_xywh(rect.x - inflate, rect.y - inflate,
        rect.width + inflate * 2, rect.height + inflate * 2)
end

---Returns a shared text style for measuring and hit-testing text.
---@param family string The font family.
---@param size number The font size.
---@return { family: string, size: number } style
ugui.internal.scratch_font_style = function(family, size)
    scratch_text_style.family, scratch_text_style.size = family, size
    return scratch_text_style
end

---Converts an RGBA float color to the painter API's color table type.
---@param color UguiRGBAF
---@return PainterColorTable
ugui.internal.rgbaf_to_painter_color = function(color)
    return {
        r = color.r,
        g = color.g,
        b = color.b,
        a = color.a,
    }
end

---Converts an RGBA float color to HSV components.
---@param color UguiRGBAF
---@return number hue
---@return number saturation
---@return number value
ugui.internal.rgbaf_to_hsv = function(color)
    local max_channel = math.max(color.r, color.g, color.b)
    local min_channel = math.min(color.r, color.g, color.b)
    local delta = max_channel - min_channel
    local hue = 0

    if delta > 0 then
        if max_channel == color.r then
            hue = ((color.g - color.b) / delta) % 6
        elseif max_channel == color.g then
            hue = (color.b - color.r) / delta + 2
        else
            hue = (color.r - color.g) / delta + 4
        end
        hue = hue / 6
    end

    local saturation = max_channel == 0 and 0 or delta / max_channel
    return hue, saturation, max_channel
end

---Converts HSV components to an RGBA float color without alpha.
---@param hue number
---@param saturation number
---@param value number
---@return UguiRGBAF
ugui.internal.hsv_to_rgbaf = function(hue, saturation, value)
    local sector = (hue % 1) * 6
    local chroma = value * saturation
    local secondary = chroma * (1 - math.abs(sector % 2 - 1))
    local offset = value - chroma
    local r, g, b

    if sector < 1 then
        r, g, b = chroma, secondary, 0
    elseif sector < 2 then
        r, g, b = secondary, chroma, 0
    elseif sector < 3 then
        r, g, b = 0, chroma, secondary
    elseif sector < 4 then
        r, g, b = 0, secondary, chroma
    elseif sector < 5 then
        r, g, b = secondary, 0, chroma
    else
        r, g, b = chroma, 0, secondary
    end

    return {r = r + offset, g = g + offset, b = b + offset}
end

---Copies an RGBA float color and defaults its alpha to 1.
---@param color UguiRGBAF
---@return UguiRGBAF
ugui.internal.copy_color = function(color)
    return {
        r = color.r,
        g = color.g,
        b = color.b,
        a = color.a or 1,
    }
end

---Inflates a rectangle around its center by the specified amount.
---@param rectangle UguiRect The rectangle.
---@param amount number The amount to inflate the rectangle by.
---@return UguiRect rectangle
ugui.internal.inflate_rect = function(rectangle, amount)
    return {
        x = rectangle.x - amount,
        y = rectangle.y - amount,
        width = rectangle.width + amount * 2,
        height = rectangle.height + amount * 2,
    }
end

local function coordinates_in_rect(x, y, rect)
    return x >= rect.x and x <= rect.x + rect.width
        and y >= rect.y and y <= rect.y + rect.height
end

---@param point UguiVector2
---@param rect UguiRect
---@return boolean inside
ugui.internal.point_in_rect = function(point, rect)
    return coordinates_in_rect(point.x, point.y, rect)
end

---@param point UguiVector2
---@param circle UguiRect
---@return boolean inside
ugui.internal.point_in_circle = function(point, circle)
    local radius = circle.width / 2
    local dx = point.x - (circle.x + radius)
    local dy = point.y - (circle.y + radius)
    return dx * dx + dy * dy <= radius * radius
end

---Asserts that the specified condition is true, printing the stacktrace if it's false.
---@param condition boolean
---@param message string
ugui.internal.assert = function(condition, message)
    if condition then
        return
    end
    print(debug.traceback())
    assert(condition, message)
end

---Returns the sign of a number.
---@param value number
---@return -1|0|1
ugui.internal.sign = function(value)
    if value > 0 then
        return 1
    elseif value < 0 then
        return -1
    else
        return 0
    end
end

---Deeply clones a table.
---@param obj table The table to clone.
---@param seen table? Internal. Pass nil as a caller.
---@return table A cloned instance of the table.
ugui.internal.deep_clone = function(obj, seen)
    if type(obj) ~= 'table' then return obj end
    if seen and seen[obj] then return seen[obj] end
    local s = seen or {}
    local res = setmetatable({}, getmetatable(obj))
    s[obj] = res
    for k, v in pairs(obj) do
        res[ugui.internal.deep_clone(k, s)] = ugui.internal.deep_clone(
            v, s)
    end
    return res
end

---Merges two tables deeply, mutating the second table with the first table's values, giving precedence to the first table's values.
---@param a table The override table, whose values take precedence.
---@param b table The source and target table, mutated in-place.
---@return function A function that rolls back all changes made to b.
ugui.internal.deep_merge = function(a, b)
    local rollback_ops = {}

    local function merge(t1, t2)
        for key, value in pairs(t1) do
            if type(value) == 'table' and type(t2[key]) == 'table' then
                merge(value, t2[key])
            else
                local prev = t2[key]
                t2[key] = value
                local t2_ref = t2
                local k = key
                rollback_ops[#rollback_ops + 1] = function()
                    t2_ref[k] = prev
                end
            end
        end
    end

    merge(a, b)

    return function()
        for i = #rollback_ops, 1, -1 do
            rollback_ops[i]()
        end
    end
end


---Removes a range of characters from a string.
---@param string string The string to remove characters from.
---@param start_index integer The index of the first character to remove.
---@param end_index integer The index of the last character to remove.
---@return string # A new string with the characters removed.
ugui.internal.remove_range = function(string, start_index, end_index)
    if start_index > end_index then
        start_index, end_index = end_index, start_index
    end
    return string.sub(string, 1, start_index - 1) .. string.sub(string, end_index)
end

---Removes the character at the specified index from a string.
---@param string string The string to remove the character from.
---@param index integer The index of the character to remove.
---@return string # A new string with the character removed.
ugui.internal.remove_at = function(string, index)
    if index == 0 then
        return string
    end
    return string:sub(1, index - 1) .. string:sub(index + 1, string:len())
end

---Inserts a string into another string at the specified index.
---@param string string The original string to insert the other string into.
---@param string2 string The other string.
---@param index integer The index into the first string to begin inserting the second string at.
---@return string # A new string with the other string inserted.
ugui.internal.insert_at = function(string, string2, index)
    index = math.max(1, math.min(index, #string + 1))
    return string:sub(1, index - 1) .. string2 .. string:sub(index)
end

---Gets the digit at a specific index in a number with a specific padded length.
---@param value integer The number.
---@param length integer The number's padded length (number of digits).
---@param index integer The index to get digit from.
---@return integer # The digit at the specified index.
ugui.internal.get_digit = function(value, length, index)
    return math.floor(value / math.pow(10, length - index)) % 10
end

---Sets the digit at a specific index in a number with a specific padded length.
---@param value integer The number.
---@param length integer The number's padded length (number of digits).
---@param digit_value integer The new digit value.
---@param index integer The index to get digit from.
---@return integer # The new number.
ugui.internal.set_digit = function(value, length, digit_value, index)
    local old_digit_value = ugui.internal.get_digit(value, length, index)
    local new_value = value + (digit_value - old_digit_value) * math.pow(10, length - index)
    local max = math.pow(10, length)
    return (new_value + max) % max
end

---Sets a range of digits in a padded number.
---@param value integer The number.
---@param length integer The number's padded length.
---@param digits string The digits to insert.
---@param index integer The starting index (1 = leftmost).
---@return integer
ugui.internal.set_digit_range = function(value, length, digits, index)
    local count = #digits
    local digits_value = tonumber(digits)

    local insert_pow = math.pow(10, length - index - count + 1)
    local range_pow = math.pow(10, count)

    -- extract existing digits in that range
    local old_range = math.floor(value / insert_pow) % range_pow

    -- replace them
    local new_value = value + (digits_value - old_range) * insert_pow

    local max = math.pow(10, length)
    return (new_value + max) % max
end

---Remaps a value from one range to another.
---@param value number The value.
---@param from1 number The lower bound of the first range.
---@param to1 number The upper bound of the first range.
---@param from2 number The lower bound of the second range.
---@param to2 number The upper bound of the second range.
---@return number # The new remapped value.
ugui.internal.remap = function(value, from1, to1, from2, to2)
    return (value - from1) / (to1 - from1) * (to2 - from2) + from2
end

---Returns scene children in stable z-index order without reordering the placement array.
---@param node _UguiInternalSceneNode|_UguiInternalSceneRoot
---@return _UguiInternalSceneNode[]
ugui.internal.get_sorted_scene_children = function(node)
    if not node.sorted_children then
        local children = node.children
        local sorted = true
        for i = 2, #children do
            local previous = children[i - 1]
            local current = children[i]
            local previous_z_index = previous.control.z_index or 0
            local current_z_index = current.control.z_index or 0
            if current_z_index < previous_z_index
                or (current_z_index == previous_z_index and current.order < previous.order) then
                sorted = false
                break
            end
        end

        if sorted then
            node.sorted_children = children
        else
            local sorted_children = {}
            for i = 1, #children do
                sorted_children[i] = children[i]
            end
            table.sort(sorted_children, function(a, b)
                local a_z_index = a.control.z_index or 0
                local b_z_index = b.control.z_index or 0
                if a_z_index == b_z_index then
                    return a.order < b.order
                end
                return a_z_index < b_z_index
            end)
            node.sorted_children = sorted_children
        end
    end
    return node.sorted_children
end

---Traverses a scene tree depth-first.
---@param node _UguiInternalSceneNode
---@param callback fun(node: _UguiInternalSceneNode): boolean? Return false to stop traversal early.
---@param reverse boolean? Traverse in reverse draw order.
---@return boolean completed Whether the traversal completed without being stopped.
ugui.internal.foreach_node = function(node, callback, reverse)
    local children = ugui.internal.get_sorted_scene_children(node)
    if reverse then
        for i = #children, 1, -1 do
            if not ugui.internal.foreach_node(children[i], callback, reverse) then
                return false
            end
        end
        return callback(node) ~= false
    end

    if callback(node) == false then
        return false
    end
    for i = 1, #children do
        if not ugui.internal.foreach_node(children[i], callback, false) then
            return false
        end
    end
    return true
end

---Traverses all nodes in the current scene, excluding the virtual root.
---@param callback fun(node: _UguiInternalSceneNode): boolean? Return false to stop traversal early.
---@param reverse boolean? Traverse in reverse draw order.
---@return boolean completed Whether the traversal completed without being stopped.
ugui.internal.foreach_scene_node = function(callback, reverse)
    local children = ugui.internal.get_sorted_scene_children(ugui.internal.scene_root)
    if reverse then
        for i = #children, 1, -1 do
            if not ugui.internal.foreach_node(children[i], callback, true) then
                return false
            end
        end
    else
        for i = 1, #children do
            if not ugui.internal.foreach_node(children[i], callback, false) then
                return false
            end
        end
    end
    return true
end

local function uid_segment(uid)
    if type(uid) == 'string' then
        return uid
    end
    local integer = math.tointeger(uid)
    return integer and string.format('%d', integer) or string.format('%.17g', uid)
end

---Resolves a local UguiUID against the current scene parent. Strings are private, already-resolved IDs.
---@param uid UguiUID|UguiResolvedUID
---@return UguiResolvedUID
ugui.internal.resolve_uid = function(uid)
    if type(uid) == 'string' then
        return uid
    end
    ugui.internal.assert(type(uid) == 'number' and uid == uid and math.abs(uid) ~= math.huge,
        'expected uid to be a finite number')
    local parent = ugui.internal.current_parent
    if not parent or parent == ugui.internal.scene_root then
        return uid
    end
    return uid_segment(parent.control._uid) .. '/' .. uid_segment(uid)
end

---Resolves an owned local ID independently of the child's scene parent.
---@param control UguiControl
---@param slot integer
---@return UguiResolvedUID
ugui.internal.child_uid = function(control, slot)
    local node = ugui.internal.scene_nodes_by_uid[control._uid]
    local uid = node and node.control == control and control._uid or ugui.internal.resolve_uid(control.uid)
    return uid_segment(uid) .. '/' .. uid_segment(slot)
end

---Tests ownership even for private controls reparented to the scene root, such as popups.
---@param control UguiControl
---@param uid UguiResolvedUID?
---@return boolean
ugui.internal.is_owned_uid = function(control, uid)
    if uid == nil then
        return false
    end
    local prefix = uid_segment(control._uid) .. '/-'
    return uid == control._uid or uid_segment(uid):sub(1, #prefix) == prefix
end

---Finds a scene node by the resolved UguiUID of its control.
---@param uid UguiResolvedUID?
---@return _UguiInternalSceneNode?
ugui.internal.find_node = function(uid)
    if uid == nil then
        return nil
    end
    return ugui.internal.scene_nodes_by_uid[uid]
end

ugui.internal.get_overflow_modes = function(control, control_type)
    local x_mode, y_mode = control.x_overflow, control.y_overflow
    if control_type == 'listbox' then
        x_mode = x_mode or ugui.overflow.scroll
        y_mode = y_mode or ugui.overflow.scroll
    end
    return x_mode, y_mode
end

---@param control UguiListBox
---@return UguiRect
ugui.internal.get_listbox_viewport = function(control)
    local rect = control._render_rect
    local layout = ugui.internal.control_data[control._uid].ugui_overflow_layout
    return {x = rect.x, y = rect.y, width = layout.viewport_width, height = layout.viewport_height}
end

---Returns the intersecting rows and the vertical scroll offset in pixels.
ugui.internal.get_listbox_visible_items = function(item_count, viewport_height, scroll_y)
    if item_count == 0 or viewport_height <= 0 then return 1, 0, 0 end
    local item_height = ugui.standard_styler.params.listbox_item.height
    if item_height <= 0 then return 1, 0, 0 end
    local scroll_offset = (scroll_y or 0) * math.max(0, item_count * item_height - viewport_height)
    local first = math.floor(scroll_offset / item_height) + 1
    local last = math.min(item_count, math.ceil((scroll_offset + viewport_height) / item_height))
    return first, last, scroll_offset
end

local function compose_control_transform(control, sx, sy, tx, ty)
    local rect = control._render_rect
    local cx = rect.x + (control.cx or rect.width / 2)
    local cy = rect.y + (control.cy or rect.height / 2)
    local local_sx, local_sy = control.sx or 1, control.sy or 1
    tx = tx + sx * ((control._t_tx or control.tx or 0) + cx * (1 - local_sx))
    ty = ty + sy * ((control._t_ty or control.ty or 0) + cy * (1 - local_sy))
    return sx * local_sx, sy * local_sy, tx, ty
end

local input_transform_generation = 0

ugui.internal.begin_input_transform_cache = function()
    input_transform_generation = input_transform_generation + 1
end

local function get_node_transform(node, cache_transform)
    if not node or node == ugui.internal.scene_root then
        return 1, 1, 0, 0
    end
    if cache_transform and node.transform_generation == input_transform_generation then
        return node.world_sx, node.world_sy, node.world_tx, node.world_ty
    end
    local parent = node.parent
    if parent == ugui.internal.scene_root and (not cache_transform or #node.children == 0) then
        return compose_control_transform(node.control, 1, 1, 0, 0)
    end
    local sx, sy, tx, ty = compose_control_transform(node.control, get_node_transform(parent, cache_transform))
    if cache_transform then
        node.world_sx, node.world_sy, node.world_tx, node.world_ty = sx, sy, tx, ty
        node.transform_generation = input_transform_generation
    end
    return sx, sy, tx, ty
end

local function untransform_coordinates(point, sx, sy, tx, ty)
    if sx == 0 or sy == 0 then
        return nil
    end
    if sx == 1 and sy == 1 and tx == 0 and ty == 0 then
        return point.x, point.y
    end
    return (point.x - tx) / sx, (point.y - ty) / sy
end

---Returns the per-axis clipping bounds for a child, or nil when both axes are visible.
---@param node _UguiInternalSceneNode
---@param child _UguiInternalSceneNode
---@param cache_transform boolean?
---@return number? x
---@return number? y
---@return number? width
---@return number? height
ugui.internal.get_child_clip_bounds = function(node, child, cache_transform)
    local control = node.control
    local x_mode, y_mode = ugui.internal.get_overflow_modes(control, node.type)
    local clip_x = x_mode and x_mode ~= ugui.overflow.visible
    local clip_y = y_mode and y_mode ~= ugui.overflow.visible
    if not clip_x and not clip_y then
        return nil
    end
    local rect = control._render_rect
    local viewport = node.overflow_viewport or rect
    local scrollbar = child.control._overflow_scrollbar
    local sx, sy, tx, ty = get_node_transform(node, cache_transform)
    if sx == 0 or sy == 0 then
        return 0, 0, 0, 0
    end
    local x, y = rect.x, rect.y
    local width, height = viewport.width, viewport.height
    if scrollbar then
        width, height = rect.width, rect.height
    end
    local window = ugui.internal.environment.window_size
    if not clip_x then
        local start, finish = -tx / sx, (window.x - tx) / sx
        x, width = math.min(start, finish), math.abs(finish - start)
    end
    if not clip_y then
        local start, finish = -ty / sy, (window.y - ty) / sy
        y, height = math.min(start, finish), math.abs(finish - start)
    end
    return x, y, width, height
end

---Like `get_child_clip_bounds`, as a rectangle.
---@param node _UguiInternalSceneNode
---@param child _UguiInternalSceneNode
---@param cache_transform boolean?
---@return UguiRect?
ugui.internal.get_child_clip_rect = function(node, child, cache_transform)
    local x, y, width, height = ugui.internal.get_child_clip_bounds(node, child, cache_transform)
    if x then
        return {x = x, y = y, width = width, height = height}
    end
end

---Measures unscrolled child bounds, including descendants that are visible outside their parent.
local function child_content_bounds(node)
    local width, height = 0, 0
    for i = 1, #node.children do
        local child = node.children[i]
        local control = child.control
        if not control._overflow_scrollbar then
            local child_width, child_height = child_content_bounds(child)
            local rect = control.rectangle
            local x_mode, y_mode = ugui.internal.get_overflow_modes(control, child.type)
            if x_mode and x_mode ~= ugui.overflow.visible then
                child_width = rect.width
            end
            if y_mode and y_mode ~= ugui.overflow.visible then
                child_height = rect.height
            end
            width = math.max(width, rect.x + math.max(rect.width, child_width))
            height = math.max(height, rect.y + math.max(rect.height, child_height))
        end
    end
    return width, height
end

---Measures content and resolves the mutually dependent scrollbar sizes.
ugui.internal.measure_overflow = function(control, control_type, node)
    local rect = control.rectangle
    local size = control.measure and control.measure(control, {x = rect.width, y = rect.height})
    local width, height = 0, 0
    if size then
        width, height = size.x, size.y
    elseif node then
        width, height = child_content_bounds(node)
    end
    local x_mode, y_mode = ugui.internal.get_overflow_modes(control, control_type)
    local scroll_x = x_mode == ugui.overflow.scroll
    local scroll_y = y_mode == ugui.overflow.scroll
    local thickness = ugui.standard_styler.params.scrollbar.thickness
    local measure_visible_width = control_type == 'listbox' and scroll_x
        and control.measure == ugui.internal.measure_listbox and #control.items > 0
    local data = measure_visible_width and ugui.internal.control_data[control._uid]
    local previous = data and data.ugui_overflow_layout
    local reserved_height = previous and previous.show_x and not previous.overlay_x and thickness or 0
    local content_viewport_height = math.max(0, rect.height - reserved_height)
    local show_x, show_y = false, false
    local viewport_width, viewport_height = rect.width, content_viewport_height
    -- A scrollbar can cause overflow on the other axis, so resolve both together.
    for _ = 1, 3 do
        show_x = scroll_x and width > viewport_width
        show_y = scroll_y and height > viewport_height
        viewport_width = math.max(0, rect.width - (show_y and thickness or 0))
        viewport_height = math.max(0, content_viewport_height - (show_x and thickness or 0))
    end
    return {
        width = width,
        height = height,
        viewport_width = viewport_width,
        viewport_height = viewport_height,
        show_x = show_x,
        show_y = show_y,
        measure_visible_width = measure_visible_width,
        short_scroll_y = previous and previous.overlay_x and not previous.show_y and previous.short_scroll_y,
        uses_child_sizes = size == nil,
    }
end

---Finalizes a control's viewport and places its reserved scrollbar children.
---@param node _UguiInternalSceneNode
ugui.internal.layout_overflow = function(node, x_mode, y_mode)
    local control = node.control
    local data = ugui.internal.control_data[control._uid]
    local layout = node.type == 'listbox' and data.ugui_overflow_layout
    if not layout or layout.uses_child_sizes then
        layout = ugui.internal.measure_overflow(control, node.type, node)
    end
    if node.type == 'listbox' then
        data.ugui_overflow_layout = layout
    end
    local width, height = layout.width, layout.height
    local viewport_width, viewport_height = layout.viewport_width, layout.viewport_height
    local show_x, show_y = layout.show_x, layout.show_y
    local rect = control.rectangle
    local thickness = ugui.standard_styler.params.scrollbar.thickness
    local horizontal_bar_y = viewport_height
    node.overflow_viewport = {width = viewport_width, height = viewport_height}
    local range_x = math.max(0, width - viewport_width)
    local range_y = math.max(0, height - viewport_height)
    data.ugui_scroll_y = show_y and ugui.internal.clamp(data.ugui_scroll_y or 0, 0, 1) or 0

    node.overflow_range_y = show_y and range_y or 0
    -- Route each wheel axis to the nearest ancestor that can scroll that axis.
    local hovered_uid = ugui.internal.wheel_hovered_control
    local hovered = ugui.internal.find_node(hovered_uid)
    if hovered_uid == ugui.internal.child_uid(control, -1)
        or hovered_uid == ugui.internal.child_uid(control, -2) then
        -- These reserved children have not been placed yet this frame.
        hovered = node
    end
    local delta = ugui.internal.environment._scroll_delta
    local dx, dy = delta.x, delta.y
    local wheel_x = 0

    if ugui.internal.environment.shift then
        dx, dy = dy, dx
    end
    while hovered and hovered ~= ugui.internal.scene_root do
        if hovered == node then
            local captured = ugui.internal.mouse_captured_control
            if node.is_enabled and (captured == nil or captured == control._uid)
                and ((node.type == 'listbox' and captured == control._uid)
                    or ugui.internal.hittest_node(ugui.internal.environment.mouse_position, node)) then
                wheel_x = dx
                if show_y and range_y > 0 then
                    local step = node.type == 'listbox' and 1 / math.max(1, #control.items) or 30 / range_y
                    local previous_scroll_y = data.ugui_scroll_y
                    data.ugui_scroll_y = ugui.internal.clamp(previous_scroll_y - dy * step, 0, 1)
                    node.overflow_wheel_y_consumed = data.ugui_scroll_y ~= previous_scroll_y
                end
            end
            break
        end
        if (hovered.overflow_range_x or 0) > 0 then
            dx = 0
        end
        if hovered.overflow_wheel_y_consumed then
            dy = 0
        end
        hovered = hovered.parent
    end

    local function layout_horizontal_scrollbar()
        node.overflow_range_x = show_x and range_x or 0
        if show_x then
            data.ugui_scroll_x = ugui.internal.clamp((data.ugui_scroll_x or 0) - wheel_x * 30 / range_x, 0, 1)
        else
            data.ugui_scroll_x = 0
        end
        if show_x and viewport_width > 0 then
            data.ugui_scroll_x = ugui.scrollbar({
                uid = -1,
                _overflow_scrollbar = true,
                _overflow_axis = 'x',
                opacity = control.opacity,
                z_index = math.huge,
                rectangle = {x = 0, y = horizontal_bar_y, width = viewport_width, height = math.min(thickness, rect.height)},
                value = data.ugui_scroll_x,
                ratio = viewport_width / width,
            })
        end
    end

    local function layout_vertical_scrollbar()
        if show_y and viewport_height > 0 then
            data.ugui_scroll_y = ugui.scrollbar({
                uid = -2,
                _overflow_scrollbar = true,
                _overflow_axis = 'y',
                opacity = control.opacity,
                z_index = math.huge,
                rectangle = {x = viewport_width, y = 0, width = math.min(thickness, rect.width), height = rect.height},
                value = data.ugui_scroll_y,
                ratio = viewport_height / height,
            })
            return ugui.internal.find_node(ugui.internal.child_uid(control, -2))
        end
    end

    ugui.internal.with_parent(node, function()
        if not layout.measure_visible_width then
            layout_horizontal_scrollbar()
            layout_vertical_scrollbar()
            return
        end

        -- Apply input using the previous scrollbar geometry before measuring this frame's rows.
        local scroll_y = y_mode == ugui.overflow.scroll
        local vertical_bar = layout_vertical_scrollbar()
        local short_height = math.max(0, rect.height - thickness)
        local short_y = scroll_y and height > short_height
        local short_width = math.max(0, rect.width - (short_y and thickness or 0))
        local full_y = scroll_y and height > rect.height
        local full_width = math.max(0, rect.width - (full_y and thickness or 0))
        local offset = (not full_y and layout.short_scroll_y) or data.ugui_scroll_y
        if not short_y then offset = 0 end
        layout.short_scroll_y = offset
        local first, last = ugui.internal.get_listbox_visible_items(#control.items, short_height, offset)
        local measure_width = ugui.standard_styler.measure_listbox_item_width
        width = measure_width(control, first, last)
        if width > full_width then
            viewport_width, viewport_height, show_y = short_width, short_height, short_y
        else
            viewport_width, viewport_height, show_y = full_width, rect.height, full_y
            if not show_y then offset = 0 end
            local full_first, full_last = ugui.internal.get_listbox_visible_items(#control.items, viewport_height, offset)
            width = math.max(width, measure_width(control, full_first, math.min(full_last, first - 1)),
                measure_width(control, math.max(full_first, last + 1), full_last))
            -- A row can overflow only in the space the horizontal bar would occupy.
            -- Overlay the bar in that case so the row can still drive the horizontal range.
            layout.overlay_x = width > viewport_width
        end
        horizontal_bar_y = short_height
        range_x = math.max(0, width - viewport_width)
        range_y = math.max(0, height - viewport_height)
        show_x = range_x > 0
        layout.width, layout.show_x, layout.show_y = width, show_x, show_y
        layout.viewport_width, layout.viewport_height = viewport_width, viewport_height
        node.overflow_viewport.width, node.overflow_viewport.height = viewport_width, viewport_height
        node.overflow_range_y = show_y and range_y or 0
        data.ugui_scroll_y = offset
        if vertical_bar then
            if show_y then
                vertical_bar.control.ratio = viewport_height / height
            else
                -- The restored viewport fits every row. Drop the provisional scrollbar.
                table.remove(node.children)
                node.sorted_children = nil
                ugui.internal.scene_nodes_by_uid[vertical_bar.control._uid] = nil
            end
        else
            layout_vertical_scrollbar()
        end
        layout_horizontal_scrollbar()
    end)
    node.scroll_x = data.ugui_scroll_x * range_x
    node.scroll_y = data.ugui_scroll_y * range_y
    data.overflow_scroll_x = node.scroll_x
    data.overflow_scroll_y = node.scroll_y
    ugui.internal.update_render_rect(control)
end

---Returns the composed axis-aligned transform in scene coordinates, without affecting layout.
---@param control UguiControl
---@param parent_only boolean? Exclude the control's own transform.
---@return number sx, number sy, number tx, number ty
ugui.internal.get_control_transform = function(control, parent_only)
    local node = ugui.internal.find_node(control._uid)
    local parent = node and node.parent or ugui.internal.current_parent
    if parent_only then
        return get_node_transform(parent)
    end
    return compose_control_transform(control, get_node_transform(parent))
end

---Maps a scene point back into the absolute layout coordinates used by control callbacks.
---@param control UguiControl
---@param point UguiVector2
---@param parent_only boolean?
---@return UguiVector2?
ugui.internal.untransform_point = function(control, point, parent_only)
    local x, y = untransform_coordinates(point, ugui.internal.get_control_transform(control, parent_only))
    if x == nil then
        return nil
    end
    return {x = x, y = y}
end

---Checks whether a point is inside every clipping ancestor of a node.
---@param point UguiVector2
---@param node _UguiInternalSceneNode
---@param cache_transform boolean?
---@return boolean
ugui.internal.is_point_inside_clip_ancestors = function(point, node, cache_transform)
    local ancestor = node.parent
    while ancestor and ancestor ~= ugui.internal.scene_root do
        local clip_x, clip_y, width, height = ugui.internal.get_child_clip_bounds(ancestor, node, cache_transform)
        if clip_x then
            local x, y = untransform_coordinates(point, get_node_transform(ancestor, cache_transform))
            if x == nil or x < clip_x or x > clip_x + width or y < clip_y or y > clip_y + height then
                return false
            end
        end
        node = ancestor
        ancestor = ancestor.parent
    end
    return true
end

---Checks a scene node's own bounds and all clipping ancestor bounds.
---@param point UguiVector2
---@param node _UguiInternalSceneNode
---@param cache_transform boolean?
---@return boolean
ugui.internal.hittest_node = function(point, node, cache_transform)
    local ancestor = node
    while ancestor and ancestor ~= ugui.internal.scene_root do
        if ancestor.exiting or (ancestor.control._t_opacity and ancestor.control._t_opacity <= 0) then
            return false
        end
        ancestor = ancestor.parent
    end
    local x, y = untransform_coordinates(point, get_node_transform(node, cache_transform))
    if x == nil then
        return false
    end
    local control = node.control
    if control.hittest then
        local hit = control.hittest(control, {x = x, y = y})
        if cache_transform then
            -- A user callback can change any control's transform before the next query.
            input_transform_generation = input_transform_generation + 1
        end
        if not hit then
            return false
        end
    elseif not coordinates_in_rect(x, y, control._render_rect) then
        return false
    end
    return ugui.internal.is_point_inside_clip_ancestors(point, node, cache_transform)
end


local function render_rectangle_from_parent(control, parent)
    local rectangle = control.rectangle
    local x, y = rectangle.x, rectangle.y
    if parent and parent ~= ugui.internal.scene_root then
        local parent_rectangle = assert(parent.control._render_rect)
        x, y = parent_rectangle.x + x, parent_rectangle.y + y
        if not control._overflow_scrollbar then
            x = x - (parent.scroll_x or 0)
            y = y - (parent.scroll_y or 0)
        end
    end
    return {x = x, y = y, width = rectangle.width, height = rectangle.height}
end

---Computes a control's absolute rectangle using its current parent.
---@param control UguiControl
---@return UguiRect
ugui.internal.compute_render_rect = function(control)
    return render_rectangle_from_parent(control, ugui.internal.current_parent)
end


---Recomputes a placed node and its descendants after a local rectangle changes.
---@param control UguiControl
ugui.internal.update_render_rect = function(control)
    local node = ugui.internal.find_node(control._uid)
    if not node then
        return
    end

    local function update_node(current_node)
        local current_control = current_node.control
        current_control._render_rect = render_rectangle_from_parent(current_control, current_node.parent)
        for i = 1, #current_node.children do
            update_node(current_node.children[i])
        end
    end

    update_node(node)
end


---Limits a value to a range.
---@param value number The value.
---@param min number The lower bound.
---@param max number The upper bound.
---@return number # The new limited value.
ugui.internal.clamp = function(value, min, max)
    return math.max(math.min(value, max), min)
end
