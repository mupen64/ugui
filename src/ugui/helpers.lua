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
        local override_value = override[key]
        if key == 'layout' then
            result[key] = override_value ~= nil and override_value or value
        elseif override_value == nil then
            result[key] = type(value) == 'table' and ugui.internal.deep_merge(value, {}) or value
        elseif type(value) == 'table' and type(override_value) == 'table' then
            result[key] = ugui.internal.deep_merge(value, override_value)
        else
            result[key] = override_value
        end
    end
    for key, value in pairs(override) do
        if base[key] == nil then
            result[key] = value
        end
    end
    return result
end

do
    local pairs, type = pairs, type

    ---Same as `ugui.internal.deep_merge`, but modifies the override table in place.
    ---@param base table The base table.
    ---@param override table The destination table.
    local function deep_merge_direct(base, override)
        for key, value in pairs(base) do
            local override_value = override[key]
            if key == 'layout' then
                if not override_value then override[key] = value end
            elseif override_value == nil then
                if type(value) == 'table' then
                    local copy = {}
                    deep_merge_direct(value, copy)
                    override[key] = copy
                else
                    override[key] = value
                end
            elseif type(value) == 'table' and type(override_value) == 'table' then
                deep_merge_direct(value, override_value)
            end
        end
    end

    ugui.internal.deep_merge_direct = deep_merge_direct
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
    local node = ugui.internal.find_node(control._uid)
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
        local transform_data = ugui.internal.control_data[transformed_control._uid]
        local transform_rect = transform_data and transform_data.render_rect
        local sx, sy = transformed_control.sx or 1, transformed_control.sy or 1
        if sx == 0 or sy == 0 then return {x = math.huge, y = math.huge} end
        local tx = transformed_control._t_tx or transformed_control.tx or 0
        local ty = transformed_control._t_ty or transformed_control.ty or 0
        if transform_rect and (sx ~= 1 or sy ~= 1 or tx ~= 0 or ty ~= 0) then
            local cx = transform_rect.x + (transformed_control.cx or transform_rect.width / 2)
            local cy = transform_rect.y + (transformed_control.cy or transform_rect.height / 2)
            point = {
                x = cx + (point.x - tx - cx) / sx,
                y = cy + (point.y - ty - cy) / sy,
            }
        end
        local angle = transformed_control.rotate_z or 0
        local data = ugui.internal.control_data[transformed_control._uid]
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

---Traverses a scene tree depth-first.
---@param node _UguiInternalSceneNode
---@param callback fun(node: _UguiInternalSceneNode): boolean? Return false to stop traversal early.
---@param reverse boolean? Traverse in reverse draw order.
---@return boolean completed Whether the traversal completed without being stopped.
function ugui.internal.foreach_node(node, callback, reverse)
    local children = node.children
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
function ugui.internal.foreach_scene_node(callback, reverse)
    local children = ugui.internal.scene_root.children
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

---Resolves a local UID against the current scene parent. Strings are private, already-resolved IDs.
---@param uid UguiUID|_UguiInternalResolvedUID
---@return _UguiInternalResolvedUID
ugui.internal.resolve_uid = function(uid)
    if type(uid) == 'string' then
        return uid
    end
    assert(type(uid) == 'number' and uid == uid and math.abs(uid) ~= math.huge,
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
---@return _UguiInternalResolvedUID
ugui.internal.child_uid = function(control, slot)
    local node = ugui.internal.scene_nodes_by_uid[control._uid or control.uid]
    local uid = node and node.control == control and control._uid or ugui.internal.resolve_uid(control.uid)
    return uid_segment(uid) .. '/' .. uid_segment(slot)
end

---Tests ownership even for private controls reparented to the scene root, such as popups.
---@param control UguiControl
---@param uid _UguiInternalResolvedUID?
---@return boolean
ugui.internal.is_owned_uid = function(control, uid)
    if uid == nil then
        return false
    end
    local prefix = uid_segment(control._uid) .. '/-'
    return uid == control._uid or uid_segment(uid):sub(1, #prefix) == prefix
end

---Finds a scene node by the UID of its control.
---@param uid UguiUID?
---@return _UguiInternalSceneNode?
function ugui.internal.find_node(uid)
    if uid == nil then
        return nil
    end
    return ugui.internal.scene_nodes_by_uid[uid]
end

local function unresolved_prop_error(control, property)
    error(string.format(
        'The control with UID %s couldn\'t have its \'%s\' property resolved. This can happen when the property isn\'t specified in the control, its ancestors, or the frame\'s core properties.',
        tostring(control._uid or control.uid), property))
end

---Resolves a control property's value.
---@param control UguiControl
---@param property string
---@return any
function ugui.internal.resolve_prop(control, property)
    local value = control[property]
    if value ~= nil then
        return value
    end

    local node = ugui.internal.scene_nodes_by_uid[control._uid or control.uid]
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

    unresolved_prop_error(control, property)
end

---Resolves multiple control properties.
---@param control UguiControl
---@param properties string[]
---@return table<string, any>
function ugui.internal.resolve_props(control, properties)
    local resolved = {}
    local missing = 0
    for i = 1, #properties do
        local property = properties[i]
        local value = control[property]
        if value == nil then
            missing = missing + 1
        else
            resolved[property] = value
        end
    end
    if missing == 0 then return resolved end

    local internal = ugui.internal
    local node = internal.scene_nodes_by_uid[control._uid or control.uid]
    local parent = node and node.control == control and node.parent or internal.current_parent
    local root = internal.scene_root
    while parent and parent ~= root do
        local props = parent.control
        missing = 0
        for i = 1, #properties do
            local property = properties[i]
            if resolved[property] == nil then
                local value = props[property]
                if value == nil then
                    missing = missing + 1
                else
                    resolved[property] = value
                end
            end
        end
        if missing == 0 then return resolved end
        parent = parent.parent
    end

    local core = internal.core_properties
    for i = 1, #properties do
        local property = properties[i]
        if resolved[property] == nil then
            local value = core and core[property]
            if value == nil then unresolved_prop_error(control, property) end
            resolved[property] = value
        end
    end
    return resolved
end

---Returns child clipping bounds in the parent's untransformed layout coordinates.
function ugui.internal.get_child_clip_rect(node, child)
    local control = node.control
    local clip_x = control.x_overflow == 'clip' or control.x_overflow == 'scroll'
    local clip_y = control.y_overflow == 'clip' or control.y_overflow == 'scroll'
    if not clip_x and not clip_y then return nil end
    local data = ugui.internal.control_data[control._uid]
    local rect = data.render_rect
    local fixed = child.control._ugui_scrollbar_owner_uid == control._uid
    local viewport = not fixed and node.overflow_viewport or rect
    return {
        x = clip_x and rect.x or rect.x - 10000000,
        y = clip_y and rect.y or rect.y - 10000000,
        width = clip_x and viewport.width or 20000000,
        height = clip_y and viewport.height or 20000000,
    }
end

---Checks whether a point is inside every clipping ancestor of a node.
---@param point UguiVector2
---@param node _UguiInternalSceneNode
---@return boolean
function ugui.internal.is_point_inside_clip_ancestors(point, node)
    local ancestor = node.parent
    while ancestor and ancestor ~= ugui.internal.scene_root do
        local control = ancestor.control
        local clip = ugui.internal.get_child_clip_rect(ancestor, node)
        if clip then
            local test_point = ugui.internal.normalize_point(point, control)
            if not ugui.internal.point_in_rect(test_point, clip) then return false end
        end
        node = ancestor
        ancestor = ancestor.parent
    end
    return true
end

---Walks up the tree from a node to the root.
---@param node _UguiInternalSceneNode
---@param callback fun(node: _UguiInternalSceneNode, depth: number): boolean?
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
---@param node _UguiInternalSceneNode
---@return boolean
function ugui.internal.hittest_node(point, node)
    local ancestor = node
    while ancestor and ancestor ~= ugui.internal.scene_root do
        if ancestor.exiting or (ancestor.control._t_opacity and ancestor.control._t_opacity <= 0)
            or ancestor.control.sx == 0 or ancestor.control.sy == 0 then return false end
        ancestor = ancestor.parent
    end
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
    local data = ugui.internal.control_data[control._uid]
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

---Restores retained transition geometry without rerunning placement or layout.
function ugui.internal.update_render_rect(control)
    local node = ugui.internal.find_node(control._uid)
    if not node or not node.exiting then return end
    local function restore(current)
        if not current.exiting then return end
        local current_control = current.control
        local data = ugui.internal.control_data[current_control._uid]
        local local_rect = current_control.rectangle
        local parent_control = current.parent and current.parent.control
        local parent_rect = parent_control and ugui.internal.control_data[parent_control._uid].render_rect
        if data and local_rect then
            local fixed = parent_control and current_control._ugui_scrollbar_owner_uid == parent_control._uid
            local scroll_x = not fixed and (current.parent.scroll_x or 0) or 0
            local scroll_y = not fixed and (current.parent.scroll_y or 0) or 0
            local rect = {
                x = (parent_rect and parent_rect.x or 0) + local_rect.x - scroll_x,
                y = (parent_rect and parent_rect.y or 0) + local_rect.y - scroll_y,
                width = local_rect.width,
                height = local_rect.height,
            }
            current_control._render_rect = rect
            data.render_rect = rect
            data.ugui_enabled = false
        end
        for _, child in ipairs(current.children) do restore(child) end
    end
    restore(node)
end

---Alias for callers needing coordinates before the control's own transform.
function ugui.internal.untransform_point(control, point, parent_only)
    if parent_only then
        local node = ugui.internal.find_node(control._uid)
        local parent = node and node.parent or ugui.internal.current_parent
        if not parent or parent == ugui.internal.scene_root then return {x = point.x, y = point.y} end
        control = parent.control
    end
    if (control.sx or 1) == 0 or (control.sy or 1) == 0 then return nil end
    return ugui.internal.normalize_point(point, control)
end
