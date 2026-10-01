--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ScrollBar : Control
---@field public line? integer The zero-based line index, from 0 to max(lines - page_count, 0).
---@field public lines? integer The positive total number of lines.
---@field public line_size? integer The positive height or width of each line, in pixels. The page count is max(floor(scroll axis length / line_size), 1).
---@field public value? number DEPRECATED: The scroll proportion in the range 0-1.
---@field public ratio? number DEPRECATED: The visible proportion of the content.
---A scrollbar which allows scrolling horizontally or vertically, depending on the control's dimensions.

local function scrollbar_geometry(control, position)
    local horizontal = control.rectangle.width > control.rectangle.height
    local length = math.max(math.floor(horizontal and control.rectangle.width or control.rectangle.height), 0)
    local uses_lines = control.line ~= nil
    local page_count = uses_lines and math.max(math.floor(length / control.line_size), 1) or nil
    local ratio = uses_lines and math.min(page_count / control.lines, 1) or control.ratio
    local maximum = uses_lines and math.max(control.lines - page_count, 0) or 1
    position = ugui.internal.clamp(position, 0, maximum)
    local minimum_size = ugui.standard_styler.params.scrollbar.minimum_thumb_size
    local size = ugui.internal.clamp(math.floor(length * ratio + 0.5), math.min(minimum_size, length), length)
    local travel = length - size
    local start = maximum > 0 and math.floor(position / maximum * travel + 0.5) or 0
    return horizontal, size, travel, maximum, start, page_count, position
end


---@type ControlRegistryEntry
ugui.registry.scrollbar = {
    uids = function() return 1 end,
    ---@param control ScrollBar
    validate = function(control)
        local uses_lines = control.line ~= nil or control.lines ~= nil or control.line_size ~= nil
        if uses_lines then
            ugui.internal.assert(type(control.line) == 'number' and control.line % 1 == 0, 'expected line to be an integer')
            ugui.internal.assert(type(control.lines) == 'number' and control.lines % 1 == 0 and control.lines > 0, 'expected lines to be a positive integer')
            ugui.internal.assert(type(control.line_size) == 'number' and control.line_size % 1 == 0 and control.line_size > 0, 'expected line_size to be a positive integer')
        else
            ugui.internal.assert(type(control.value) == 'number', 'expected value to be a number')
            ugui.internal.assert(type(control.ratio) == 'number', 'expected ratio to be a number')
        end
    end,
    ---@param control ScrollBar
    setup = function(control, data)
        data.drag_mode = nil
        data.thumb_start = nil
    end,
    ---@param control ScrollBar
    ---@return ControlReturnValue
    logic = function(control, data)
        local uses_lines = control.line ~= nil
        local previous = uses_lines and control.line or control.value
        local horizontal, size, travel, maximum, start, page_count, position = scrollbar_geometry(control, previous)
        local origin = horizontal and control.rectangle.x or control.rectangle.y
        local mouse = ugui.internal.environment.mouse_position
        local coordinate = (horizontal and mouse.x or mouse.y) - origin
        local captured = ugui.internal.mouse_captured_control == control.uid and control.is_enabled ~= false

        local function clamp_position(value)
            value = ugui.internal.clamp(value, 0, maximum)
            return uses_lines and math.floor(value + 0.5) or value
        end

        if not captured or travel <= 0 or maximum <= 0 then
            data.drag_mode = nil
            data.thumb_start = nil
        else
            if data.drag_mode == nil then
                local mouse_down = ugui.internal.mouse_down_position
                local down = (horizontal and mouse_down.x or mouse_down.y) - origin
                if ugui.internal.environment.shift then
                    start = ugui.internal.clamp(down - size / 2, 0, travel)
                    position = clamp_position(start / travel * maximum)
                    data.drag_mode = 'thumb'
                    data.drag_coordinate = down
                elseif down >= start and down < start + size then
                    data.drag_mode = 'thumb'
                    data.drag_coordinate = down
                else
                    data.drag_mode = 'page'
                    data.page_direction = down < start and -1 or 1
                    data.next_repeat = 0
                end
                data.drag_position = position
                data.drag_start = start
            end

            if data.drag_mode == 'thumb' then
                local delta = coordinate - data.drag_coordinate
                position = delta == 0 and data.drag_position or clamp_position(data.drag_position + delta / travel * maximum)
                data.thumb_start = ugui.internal.clamp(data.drag_start + delta, 0, travel)
            else
                data.thumb_start = nil
                local direction = coordinate < start and -1 or (coordinate >= start + size and 1 or 0)
                local inside = ugui.internal.point_in_rect(mouse, control.rectangle)
                local now = os.clock()
                if inside and direction == data.page_direction and now >= data.next_repeat then
                    local page = uses_lines and page_count or control.ratio / math.max(1 - control.ratio, 0.000001)
                    position = clamp_position(position + data.page_direction * page)
                    local delay = data.next_repeat == 0 and 0.5 or 0.05
                    data.next_repeat = now + delay
                end
            end
        end

        if uses_lines then
            data.line = position
        else
            data.value = position
        end
        data.signal_change = ugui.internal.process_signal_changes(data.signal_change, previous ~= position)

        return {
            primary = position,
            meta = {signal_change = data.signal_change},
        }
    end,
    ---@param control ScrollBar
    draw = function(control)
        local data = ugui.internal.control_data[control.uid]
        local position = control.line ~= nil and data.line or data.value
        local horizontal, size, travel, _, start = scrollbar_geometry(control, position)
        if data.thumb_start ~= nil then
            start = math.floor(ugui.internal.clamp(data.thumb_start, 0, travel) + 0.5)
        end

        ---@type UguiRect
        local thumb_rectangle = {
            x = control.rectangle.x + (horizontal and start or 0),
            y = control.rectangle.y + (horizontal and 0 or start),
            width = horizontal and size or control.rectangle.width,
            height = horizontal and control.rectangle.height or size,
        }
        ugui.standard_styler.draw_scrollbar(control, thumb_rectangle)
    end,
}

---Places a ScrollBar.
---@param control ScrollBar The control table.
---@return integer|number, Meta # The new zero-based line index, or the deprecated scroll value.
ugui.scrollbar = function(control)
    local result = ugui.control(control, 'scrollbar')
    ---@cast result ControlReturnValue
    return result.primary, result.meta
end
