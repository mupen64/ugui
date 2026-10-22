--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiScrollBar : UguiControl
---@field public line integer? The zero-based line index. Defaults to 0 and is clamped to max(lines - page_count, 0).
---@field public lines integer? The positive total number of lines. Required when any of line, lines, or line_size is supplied.
---@field public line_size integer? The positive height or width of each line, in pixels. Required with the line API. The page count is max(floor(scroll axis length / line_size), 1).
---@field public wheel_lines integer? Positive number of lines to move per wheel event. Defaults to 15.
---@field public value number? **Deprecated, use `line`.** The scroll proportion, clamped to 0-1. Defaults to 0.
---@field public ratio number? **Deprecated, use `lines` and `line_size`.** The visible-to-content ratio, clamped to 0-1. Required when not using the line API; 0 means no overflow.
---@field public scrollbar_thickness number? The scrollbar thickness. Defaults to 17.
---@field public scrollbar_back_color UguiColorSource? The track color.
---@field public scrollbar_thumb_color UguiColorSource? The thumb color.
---@field private _ugui_scrollbar_axis "x"|"y"? Fixed orientation for an automatic overflow scrollbar.
---A scrollbar which allows scrolling horizontally or vertically, depending on the control's dimensions.

ugui.internal.register_validator('UguiScrollBar', function(control)
    ugui.internal.validate_many({
        {'number', control.scrollbar_thickness},
        {'positive integer', control.wheel_lines},
        {'UguiColorSource', control.scrollbar_back_color},
        {'UguiColorSource', control.scrollbar_thumb_color},
    })

    local uses_line_api = control.line ~= nil or control.lines ~= nil or control.line_size ~= nil
    if uses_line_api then
        ugui.internal.validate_many({
            {'positive integer', control.lines},
            {'positive integer', control.line_size},
            {'integer?', control.line},
        })
    else
        ugui.internal.validate_many({
            {'number', control.ratio},
            {'number', control.value or 0},
        })
    end
end)


---@param control UguiScrollBar
---@param data UguiControlData
---@return boolean is_horizontal
---@return number length
---@return number page_count
---@return number max_line
---@return number thumb_size
local function scrollbar_metrics(control, data)
    local is_horizontal = control._ugui_scrollbar_axis == 'x'
        or (control._ugui_scrollbar_axis == nil and data.render_rect.width > data.render_rect.height)
    local length = is_horizontal and data.render_rect.width or data.render_rect.height
    local page_count = math.max(math.floor(length / control.line_size), 1)
    local max_line = math.max(control.lines - page_count, 0)
    local thumb_size = length * math.min(page_count / control.lines, 1)
    return is_horizontal, length, page_count, max_line, thumb_size
end

---@param control UguiScrollBar
---@param data UguiControlData
---@return number
local function scrollbar_normalized_value(control, data)
    local _, _, _, max_line = scrollbar_metrics(control, data)
    return max_line > 0 and data.line / max_line or 0
end

---@param control UguiScrollBar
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

---@param control UguiScrollBar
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

---@param control UguiScrollBar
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
---@param control UguiScrollBar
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
    ---@cast control UguiScrollBar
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
    ---@cast control UguiScrollBar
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
        ---@cast control UguiScrollBar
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
    ---@cast control UguiScrollBar
    local is_horizontal = scrollbar_metrics(control, e.current_data)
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

---Provides custom drawing for UguiScrollBar.
---@param control UguiScrollBar
---@param data UguiControlData
function ugui.scrollbar_draw(control, data)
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
    p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_back_color))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(thumb_rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_thumb_color))
end

ugui.scrollbar_base = {
    scrollbar_thickness = 17,
    wheel_lines = 15,
    scrollbar_back_color = '#F0F0F0',
    scrollbar_thumb_color = '#CDCDCD',
    states = {
        [ugui.visual_states.hovered] = {
            scrollbar_thumb_color = '#A6A6A6',
        },
        [ugui.visual_states.active] = {
            scrollbar_thumb_color = '#606060',
        },
        [ugui.visual_states.disabled] = {
            scrollbar_thumb_color = '#C0C0C0',
        },
    },
    draw = ugui.scrollbar_draw,
    logic = ugui.scrollbar_logic,
    onmousedown = ugui.scrollbar_mousedown,
    onmousemove = ugui.scrollbar_mousemove,
    onmouseup = ugui.scrollbar_mouseup,
    onclick = ugui.scrollbar_click,
    onwheel = ugui.scrollbar_wheel,
}

---Places a UguiScrollBar.
---@param control UguiScrollBar The control table.
---@param fn fun()? A callback whose placed controls become children of the scrollbar.
---@return number line_or_value The new integer line, or the legacy normalized value when using `value` and `ratio`.
---@return UguiMeta meta The change metadata.
function ugui.scrollbar(control, fn)
    ugui.internal.deep_merge_direct(ugui.scrollbar_base, control)
    ugui.internal.validate('UguiScrollBar', control)

    local uses_line_api = control.line ~= nil or control.lines ~= nil or control.line_size ~= nil
    if uses_line_api then
        if control.line == nil then
            control.line = 0
        end

        rawset(control, '_legacy_scrollbar', false)
    else
        local value = control.value or 0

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

    local result = ugui.internal.control(control, 'scrollbar', fn)

    return result.primary, result.meta
end
