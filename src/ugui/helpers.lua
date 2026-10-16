--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---Merges an override table into a deep copy of a base table.
---@param base table The base table.
---@param override table? The table to merge into the base.
---@return table # The merged table.
function ugui.internal.deep_merge(base, override)
    if override == nil then
        return base
    end

    local result = {}
    for key, value in pairs(base) do
        result[key] = type(value) == 'table' and ugui.internal.deep_merge(value, {}) or value
    end
    for key, value in pairs(override) do
        if type(value) == 'table' and type(result[key]) == 'table' then
            result[key] = ugui.internal.deep_merge(result[key], value)
        else
            result[key] = value
        end
    end
    return result
end

---Merges an override table directly into the base.
---@param base table The table to mutate.
---@param override table? The table to merge into the base.
---@return table # The original base table.
function ugui.internal.fast_deep_merge(base, override)
    if override == nil or base == override then
        return base
    end

    local type, pairs = type, pairs
    local target, source = base, override
    local stack
    local top = 0

    while true do
        for key, value in pairs(source) do
            if type(value) == 'table' then
                local current = target[key]
                if type(current) == 'table' then
                    if current ~= value then
                        stack = stack or {}
                        stack[top + 1] = current
                        stack[top + 2] = value
                        top = top + 2
                    end
                else
                    target[key] = value
                end
            else
                target[key] = value
            end
        end

        if top == 0 then
            return base
        end

        target, source = stack[top - 1], stack[top]
        stack[top - 1], stack[top] = nil, nil
        top = top - 2
    end
end

---Converts a color source to an RGBA float color.
---@param source UguiColorSource The color source.
---@return UguiRGBAF # The converted color.
function ugui.color_source_to_rgbaf(source)
    if math.type(source) == 'integer' then
        return {
            r = ((source >> 24) & 0xFF) / 255.0,
            g = ((source >> 16) & 0xFF) / 255.0,
            b = ((source >> 8) & 0xFF) / 255.0,
            a = (source & 0xFF) / 255.0,
        }
    end

    if type(source) == 'string' then
        local r = tonumber(source:sub(2, 3), 16)
        local g = tonumber(source:sub(4, 5), 16)
        local b = tonumber(source:sub(6, 7), 16)
        local a = tonumber(source:sub(8, 9), 16)
        return {
            r = (r or 0) / 255.0,
            g = (g or 0) / 255.0,
            b = (b or 0) / 255.0,
            a = (a or 255) / 255.0,
        }
    end

    if source[1] or source[2] or source[3] or source[4] then
        if math.type(source[1]) == 'float' or math.type(source[2]) == 'float' or math.type(source[3]) == 'float' then
            return {
                r = source[1] or 0.0,
                g = source[2] or 0.0,
                b = source[3] or 0.0,
                a = source[4] or 1.0,
            }
        end

        return {
            r = (source[1] or 0) / 255.0,
            g = (source[2] or 0) / 255.0,
            b = (source[3] or 0) / 255.0,
            a = (source[4] or 255) / 255.0,
        }
    end

    if math.type(source.r) == 'float' or math.type(source.g) == 'float' or math.type(source.b) == 'float' then
        return {
            r = source.r or 0.0,
            g = source.g or 0.0,
            b = source.b or 0.0,
            a = source.a or 1.0,
        }
    end

    if math.type(source.r) == 'integer' or math.type(source.g) == 'integer' or math.type(source.b) == 'integer' then
        return {
            r = (source.r or 0) / 255.0,
            g = (source.g or 0) / 255.0,
            b = (source.b or 0) / 255.0,
            a = (source.a or 255) / 255.0,
        }
    end

    if type(source) == 'table' then
        return {r = 0.0, g = 0.0, b = 0.0, a = 1.0}
    end

    error('Invalid color source: ' .. tostring(source), 2)
end

---Converts a `UguiColorSource` to an `UguiRGBA8`.
---@param source UguiColorSource The color source.
---@return UguiRGBA8 color
function ugui.color_source_to_rgba8(source)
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
function ugui.invert_color(source)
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
function ugui.internal.color_source_to_painter_color(source)
    local color = ugui.color_source_to_rgbaf(source)
    return {
        r = color.r,
        g = color.g,
        b = color.b,
        a = color.a,
    }
end

---Converts an RGBA float color to the painter API's color table type.
---@param color UguiRGBAF
---@return PainterColorTable
function ugui.internal.rgbaf_to_painter_color(color)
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
function ugui.internal.rgbaf_to_hsv(color)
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
function ugui.internal.hsv_to_rgbaf(hue, saturation, value)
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
function ugui.internal.copy_color(color)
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
function ugui.internal.inflate_rect(rectangle, amount)
    return {
        x = rectangle.x - amount,
        y = rectangle.y - amount,
        width = rectangle.width + amount * 2,
        height = rectangle.height + amount * 2,
    }
end

---Normalizes a point to screen space.
---@param point UguiVector2
---@param control UguiControl
---@return UguiVector2 point
function ugui.internal.normalize_point(point, control)
    local chain = {}
    local node = ugui.internal.find_node(control.uid)
    if node and node.control == control then
        while node and node ~= ugui.internal.scene_root do
            chain[#chain + 1] = node.control
            node = node.parent
        end
    else
        chain[#chain + 1] = control
        node = ugui.internal.current_parent
        while node and node ~= ugui.internal.scene_root do
            chain[#chain + 1] = node.control
            node = node.parent
        end
    end

    for i = #chain, 1, -1 do
        local transformed_control = chain[i]
        local angle = transformed_control.rotate_z or 0
        local data = ugui.internal.control_data[transformed_control.uid]
        if angle ~= 0 and data and data.render_rect then
            local rect = data.render_rect
            local center_x = rect.x + rect.width / 2
            local center_y = rect.y + rect.height / 2
            local dx = point.x - center_x
            local dy = point.y - center_y
            local cos_angle = math.cos(angle)
            local sin_angle = math.sin(angle)
            point = {
                x = center_x + dx * cos_angle + dy * sin_angle,
                y = center_y - dx * sin_angle + dy * cos_angle,
            }
        end
    end
    return point
end

---@param point UguiVector2
---@param rect UguiRect
---@return boolean inside
function ugui.internal.point_in_rect(point, rect)
    return point.x >= rect.x and point.x <= rect.x + rect.width and
        point.y >= rect.y and point.y <= rect.y + rect.height
end

---@param point UguiVector2
---@param circle UguiRect
---@return boolean inside
function ugui.internal.point_in_circle(point, circle)
    local radius = circle.width / 2
    local dx = point.x - (circle.x + radius)
    local dy = point.y - (circle.y + radius)
    return dx * dx + dy * dy <= radius * radius
end

---Asserts that the specified condition is true, printing the stacktrace if it's false.
---@param condition boolean
---@param message string
function ugui.internal.assert(condition, message)
    if condition then
        return
    end
    print(debug.traceback())
    assert(condition, message)
end

---Returns the sign of a number.
---@param value number
---@return -1|0|1
function ugui.internal.sign(value)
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
function ugui.internal.deep_clone(obj, seen)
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

---Removes a range of characters from a string.
---@param string string The string to remove characters from.
---@param start_index integer The index of the first character to remove.
---@param end_index integer The index of the last character to remove.
---@return string # A new string with the characters removed.
function ugui.internal.remove_range(string, start_index, end_index)
    if start_index > end_index then
        start_index, end_index = end_index, start_index
    end
    return string.sub(string, 1, start_index - 1) .. string.sub(string, end_index)
end

---Removes the character at the specified index from a string.
---@param string string The string to remove the character from.
---@param index integer The index of the character to remove.
---@return string # A new string with the character removed.
function ugui.internal.remove_at(string, index)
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
function ugui.internal.insert_at(string, string2, index)
    index = math.max(1, math.min(index, #string + 1))
    return string:sub(1, index - 1) .. string2 .. string:sub(index)
end

---Gets the digit at a specific index in a number with a specific padded length.
---@param value integer The number.
---@param length integer The number's padded length (number of digits).
---@param index integer The index to get digit from.
---@return integer # The digit at the specified index.
function ugui.internal.get_digit(value, length, index)
    return math.floor(value / math.pow(10, length - index)) % 10
end

---Sets the digit at a specific index in a number with a specific padded length.
---@param value integer The number.
---@param length integer The number's padded length (number of digits).
---@param digit_value integer The new digit value.
---@param index integer The index to get digit from.
---@return integer # The new number.
function ugui.internal.set_digit(value, length, digit_value, index)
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
function ugui.internal.set_digit_range(value, length, digits, index)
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
function ugui.internal.remap(value, from1, to1, from2, to2)
    return (value - from1) / (to1 - from1) * (to2 - from2) + from2
end

---Returns scene children in stable z-index order without reordering the placement array.
---@param node SceneNode|SceneRoot
---@return SceneNode[]
function ugui.internal.get_sorted_scene_children(node)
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
---@param node SceneNode
---@param callback fun(node: SceneNode): boolean? Return false to stop traversal early.
---@param reverse boolean? Traverse in reverse draw order.
---@return boolean completed Whether the traversal completed without being stopped.
function ugui.internal.foreach_node(node, callback, reverse)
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
---@param callback fun(node: SceneNode): boolean? Return false to stop traversal early.
---@param reverse boolean? Traverse in reverse draw order.
---@return boolean completed Whether the traversal completed without being stopped.
function ugui.internal.foreach_scene_node(callback, reverse)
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

---Finds a scene node by the UID of its control.
---@param uid UID?
---@return SceneNode?
function ugui.internal.find_node(uid)
    if uid == nil then
        return nil
    end
    return ugui.internal.scene_nodes_by_uid[uid]
end

---Gets a control's own property value, an ancestor value, or the frame's core property value.
---@param control UguiControl
---@param property string
---@return any?
function ugui.internal.get_inherited_prop_value(control, property)
    -- TODO: Cache these in `control._computed_props`

    local value = control[property]
    if value ~= nil then
        return value
    end

    local node = ugui.internal.scene_nodes_by_uid[control.uid]
    local parent = node and node.control == control and node.parent or ugui.internal.current_parent
    while parent and parent ~= ugui.internal.scene_root do
        value = parent.control[property]
        if value ~= nil then
            return value
        end
        parent = parent.parent
    end

    value = ugui.internal.core_properties and ugui.internal.core_properties[property]
    if value ~= nil then
        return value
    end

    error(string.format('The control with UID %d couldn\'t have its \'%s\' property resolved. This can happen when the property isn\'t specified in the control, its ancestors, or the frame\'s core properties.', control.uid, property))
end

---Checks whether a point is inside every clipping ancestor of a node.
---@param point UguiVector2
---@param node SceneNode
---@return boolean
function ugui.internal.is_point_inside_clip_ancestors(point, node)
    local ancestor = node.parent
    while ancestor and ancestor ~= ugui.internal.scene_root do
        local control = ancestor.control
        local clip_x = control.x_overflow == 'clip' or control.x_overflow == 'scroll'
        local clip_y = control.y_overflow == 'clip' or control.y_overflow == 'scroll'
        if clip_x or clip_y then
            local data = ugui.internal.control_data[control.uid]
            local test_point = ugui.internal.normalize_point(point, control)
            local rectangle = data.render_rect
            if clip_x and
                (test_point.x < rectangle.x or test_point.x > rectangle.x + rectangle.width) then
                return false
            end
            if clip_y and
                (test_point.y < rectangle.y or test_point.y > rectangle.y + rectangle.height) then
                return false
            end
        end
        ancestor = ancestor.parent
    end
    return true
end

---Walks up the tree from a node to the root.
---@param node SceneNode
---@param callback fun(node: SceneNode, depth: number): boolean?
---@return boolean cancelled Whether the walk was cancelled by the callback.
function ugui.internal.walk_up(node, callback)
    local current = node
    local depth = 0
    while current do
        local cancel = callback(current, depth)
        if cancel then
            return true
        end
        current = current.parent
        depth = depth + 1
    end
    return false
end

---Checks a scene node's own bounds and all clipping ancestor bounds.
---@param point UguiVector2
---@param node SceneNode
---@return boolean
function ugui.internal.hittest_node(point, node)
    return ugui.internal.hittest(point, node.control)
        and ugui.internal.is_point_inside_clip_ancestors(point, node)
end

---Checks whether a point is inside the control's custom hit region, or its render rectangle by default.
---@param point UguiVector2
---@param control UguiControl
---@return boolean
function ugui.internal.hittest(point, control)
    local unrotated_point = ugui.internal.normalize_point(point, control)
    if control.hittest then
        return control.hittest(control, unrotated_point)
    end
    local data = ugui.internal.control_data[control.uid]
    return ugui.internal.point_in_rect(unrotated_point, data.render_rect)
end

---Limits a value to a range.
---@param value number The value.
---@param min number The lower bound.
---@param max number The upper bound.
---@return number # The new limited value.
function ugui.internal.clamp(value, min, max)
    return math.max(math.min(value, max), min)
end
