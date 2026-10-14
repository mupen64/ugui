--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ScrollBar : UguiControl
---@field public line integer? The zero-based line index, from 0 to max(lines - page_count, 0).
---@field public lines integer? The positive total number of lines.
---@field public line_size integer? The positive height or width of each line, in pixels. The page count is max(floor(scroll axis length / line_size), 1).
---@field public wheel_lines integer? Number of lines to move per wheel event. Defaults to 1.
---@field public value number? **Deprecated, use `line`.** The scroll proportion in the range 0-1.
---@field public ratio number? **Deprecated, use `lines` and `line_size`.** The overflow ratio, which is calculated by dividing the desired content dimensions by the relevant attached control's (e.g.: a listbox's) dimensions.
---@field public scrollbar_thickness? number The scrollbar thickness.
---@field public scrollbar_back_colors? table<integer, UguiColorSource> Per-visual-state track colors.
---@field public scrollbar_thumb_colors? table<integer, UguiColorSource> Per-visual-state thumb colors.
---A scrollbar which allows scrolling horizontally or vertically, depending on the control's dimensions.

---Gets the number of UID slots reserved by a ScrollBar.
---@return integer
function ugui.scrollbar_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---@param control ScrollBar
---@param data UguiControlData
---@return boolean is_horizontal
---@return number length
---@return number page_count
---@return number max_line
---@return number thumb_size
local function scrollbar_metrics(control, data)
    local is_horizontal = data.render_rect.width > data.render_rect.height
    local length = is_horizontal and data.render_rect.width or data.render_rect.height
    local page_count = math.max(math.floor(length / control.line_size), 1)
    local max_line = math.max(control.lines - page_count, 0)
    local thumb_size = length * math.min(page_count / control.lines, 1)
    return is_horizontal, length, page_count, max_line, thumb_size
end

---@param control ScrollBar
---@param data UguiControlData
---@return number
local function scrollbar_normalized_value(control, data)
    local _, _, _, max_line = scrollbar_metrics(control, data)
    return max_line > 0 and data.line / max_line or 0
end

---@param control ScrollBar
---@param data UguiControlData
function ugui.scrollbar_logic(control, data)
    if data.event_line_pending then
        data.event_line_pending = nil
    else
        data.line = control.line
    end

    local _, _, _, max_line = scrollbar_metrics(control, data)
    data.line = ugui.internal.clamp(math.floor((data.line or 0) + 0.5), 0, max_line)
    data.value = scrollbar_normalized_value(control, data)
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.line ~= data.line)
    data.primary = rawget(control, '_legacy_scrollbar') and data.value or data.line
end

---@param control ScrollBar
---@param data UguiControlData
---@param position UguiVector2
---@return boolean is_horizontal
---@return number coordinate
---@return number length
---@return number page_count
---@return number max_line
---@return number thumb_size
local function scrollbar_axis(control, data, position)
    local is_horizontal, length, page_count, max_line, thumb_size = scrollbar_metrics(control, data)
    local coordinate = is_horizontal and position.x or position.y
    return is_horizontal, coordinate, length, page_count, max_line, thumb_size
end

---@param control ScrollBar
---@param data UguiControlData
---@param position UguiVector2
---@param offset number
---@return number
local function scrollbar_line_from_position(control, data, position, offset)
    local _, coordinate, length, _, max_line, thumb_size = scrollbar_axis(control, data, position)
    local track_length = length - thumb_size
    if track_length <= 0 or max_line <= 0 then
        return 0
    end
    return math.floor(ugui.internal.clamp((coordinate - offset) / track_length, 0, 1) * max_line + 0.5)
end

---@param data UguiControlData
---@param control ScrollBar
---@param line number
local function scrollbar_set_event_line(data, control, line)
    local _, _, _, max_line = scrollbar_metrics(control, data)
    data.line = ugui.internal.clamp(math.floor(line + 0.5), 0, max_line)
    data.value = scrollbar_normalized_value(control, data)
    data.primary = rawget(control, '_legacy_scrollbar') and data.value or data.line
    data.event_line_pending = true
end

---@param e UguiMouseDownEvent
function ugui.scrollbar_mousedown(e)
    if e.button ~= 0 then
        return
    end

    local control = e.current
    ---@cast control ScrollBar
    local data = e.current_data
    local is_horizontal, _, length, _, max_line, thumb_size = scrollbar_axis(control, data, e.position)
    local track_length = length - thumb_size
    local axis_position = is_horizontal and e.position.x or e.position.y

    if e.shift then
        scrollbar_set_event_line(data, control, scrollbar_line_from_position(control, data, e.position, 0))
        data.drag_offset = nil
        e.handled = true
        return
    end

    local thumb_start = max_line > 0 and (data.line / max_line) * track_length or 0
    data.drag_offset = axis_position - thumb_start
    e.handled = true
end

---@param e UguiMouseMoveEvent
function ugui.scrollbar_mousemove(e)
    local data = e.current_data
    if data.drag_offset == nil then
        return
    end

    local control = e.current
    ---@cast control ScrollBar
    scrollbar_set_event_line(data, control,
        scrollbar_line_from_position(control, data, e.position, data.drag_offset))
    e.handled = true
end

---@param e UguiMouseUpEvent
function ugui.scrollbar_mouseup(e)
    if e.button ~= 0 then
        return
    end

    local data = e.current_data
    if data.drag_offset ~= nil then
        local control = e.current
        ---@cast control ScrollBar
        scrollbar_set_event_line(data, control,
            scrollbar_line_from_position(control, data, e.position, data.drag_offset))
        data.drag_offset = nil
        e.handled = true
    end
end

---@param e UguiClickEvent
function ugui.scrollbar_click(e)
    if e.button == 0 then
        e.handled = true
    end
end

---@param e UguiWheelEvent
function ugui.scrollbar_wheel(e)
    local control = e.current
    ---@cast control ScrollBar
    local is_horizontal = e.current_data.render_rect.width > e.current_data.render_rect.height
    local delta = is_horizontal and e.delta.x or e.delta.y
    if is_horizontal and delta == 0 then
        delta = e.delta.y
    end
    if delta == 0 then
        return
    end

    local _, _, _, max_line = scrollbar_metrics(control, e.current_data)
    local old_line = e.current_data.line or control.line
    local new_line = ugui.internal.clamp(old_line - delta * control.wheel_lines, 0, max_line)
    if new_line ~= old_line then
        scrollbar_set_event_line(e.current_data, control, new_line)
        e.handled = true
    end
end

---Provides custom drawing for ScrollBar.
---@param control ScrollBar
---@param data UguiControlData
function ugui.scrollbar_draw(control, data)
    local visual_state = ugui.get_visual_state(control)
    local rectangle = data.render_rect
    if not rectangle then
        return
    end

    local is_horizontal, length, _, max_line, thumb_size = scrollbar_metrics(control, data)
    local track_length = length - thumb_size
    local thumb_offset = max_line > 0 and ((data.line or control.line) / max_line) * track_length or 0

    ---@type UguiRect
    local thumb_rectangle

    if is_horizontal then
        thumb_rectangle = {
            x = rectangle.x + thumb_offset,
            y = rectangle.y,
            width = thumb_size,
            height = rectangle.height,
        }
    else
        thumb_rectangle = {
            x = rectangle.x,
            y = rectangle.y + thumb_offset,
            width = rectangle.width,
            height = thumb_size,
        }
    end

    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_back_colors[visual_state]))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(thumb_rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_thumb_colors[visual_state]))
end

ugui.scrollbar_base = {
    scrollbar_thickness = 17,
    wheel_lines = 15,
    scrollbar_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#F0F0F0'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#F0F0F0'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#F0F0F0'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#F0F0F0'),
    },
    scrollbar_thumb_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#CDCDCD'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#A6A6A6'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#606060'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#C0C0C0'),
    },
    draw = ugui.scrollbar_draw,
    logic = ugui.scrollbar_logic,
    onmousedown = ugui.scrollbar_mousedown,
    onmousemove = ugui.scrollbar_mousemove,
    onmouseup = ugui.scrollbar_mouseup,
    onclick = ugui.scrollbar_click,
    onwheel = ugui.scrollbar_wheel,
}

---Places a ScrollBar.
---@param control ScrollBar The control table.
---@param fn fun()? A callback whose placed controls become children of the scrollbar.
---@return number, Meta # The new line, or the legacy normalized value when using `value` and `ratio`.
function ugui.scrollbar(control, fn)
    local uses_line_api = control.line ~= nil or control.lines ~= nil or control.line_size ~= nil
    if uses_line_api then
        ugui.internal.assert(type(control.lines) == 'number' and control.lines > 0
                and control.lines % 1 == 0,
            'expected lines to be a positive integer')
        ugui.internal.assert(type(control.line_size) == 'number' and control.line_size > 0
                and control.line_size % 1 == 0,
            'expected line_size to be a positive integer')
        if control.line == nil then
            control.line = 0
        end
        ugui.internal.assert(type(control.line) == 'number' and control.line % 1 == 0,
            'expected line to be an integer')
        rawset(control, '_legacy_scrollbar', false)
    else
        ugui.internal.assert(type(control.ratio) == 'number', 'expected ratio to be a number')
        local value = control.value or 0
        ugui.internal.assert(type(value) == 'number', 'expected value to be a number or nil')

        local width = control.w
        if type(width) ~= 'number' then
            width = 0
        end
        local height = control.h
        if type(height) ~= 'number' then
            height = 0
        end
        local axis_length = math.max(width, height)
        local page_count = math.max(math.floor(axis_length), 1)
        local ratio = ugui.internal.clamp(control.ratio, 0, 1)
        local lines = ratio > 0 and math.max(page_count, math.ceil(page_count / ratio)) or page_count
        local max_line = math.max(lines - page_count, 0)
        control.lines = lines
        control.line_size = 1
        control.line = math.floor(ugui.internal.clamp(value, 0, 1) * max_line + 0.5)
        rawset(control, '_legacy_scrollbar', true)
    end

    control = ugui.internal.deep_merge(ugui.scrollbar_base, control)
    ugui.internal.assert(type(control.wheel_lines) == 'number' and control.wheel_lines > 0
            and control.wheel_lines % 1 == 0,
        'expected wheel_lines to be a positive integer')
    local result = ugui.internal.control(control, 'scrollbar', fn)

    return result.primary, result.meta
end
