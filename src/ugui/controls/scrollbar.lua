--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ScrollBar : UguiControl
---@field public value number The scroll proportion in the range 0-1.
---@field public ratio number The overflow ratio, which is calculated by dividing the desired content dimensions by the relevant attached control's (e.g.: a listbox's) dimensions.
---@field public scrollbar_thickness? number The scrollbar thickness.
---@field public scrollbar_back_colors? table<integer, UguiColorSource> Per-visual-state track colors.
---@field public scrollbar_thumb_colors? table<integer, UguiColorSource> Per-visual-state thumb colors.
---A scrollbar which allows scrolling horizontally or vertically, depending on the control's dimensions.

ugui.scrollbar_base = {
    scrollbar_thickness = 17,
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
}

---Gets the number of UID slots reserved by a ScrollBar.
---@return integer
function ugui.scrollbar_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---@param control ScrollBar
---@param data UguiControlData
function ugui.scrollbar_logic(control, data)
    if data.event_value_pending then
        data.event_value_pending = nil
    else
        data.value = control.value
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)
    data.primary = data.value
end

---@param control ScrollBar
---@param data UguiControlData
---@param position UguiVector2
---@return boolean is_horizontal
---@return number coordinate
---@return number length
---@return number thumb_size
local function scrollbar_axis(control, data, position)
    local is_horizontal = data.render_rect.width > data.render_rect.height
    local length = is_horizontal and data.render_rect.width or data.render_rect.height
    local coordinate = is_horizontal and position.x or position.y
    local thumb_size = length * control.ratio
    return is_horizontal, coordinate, length, thumb_size
end

---@param control ScrollBar
---@param data UguiControlData
---@param position UguiVector2
---@param offset number
---@return number
local function scrollbar_value_from_position(control, data, position, offset)
    local _, coordinate, length, thumb_size = scrollbar_axis(control, data, position)
    local track_length = length - thumb_size
    return track_length > 0 and ugui.internal.clamp((coordinate - offset) / track_length, 0, 1) or 0
end

---@param data UguiControlData
---@param value number
local function scrollbar_set_event_value(data, value)
    data.value = value
    data.primary = value
    data.event_value_pending = true
end

---@param e UguiMouseDownEvent
function ugui.scrollbar_mousedown(e)
    if e.button ~= 0 then
        return
    end

    local control = e.current
    ---@cast control ScrollBar
    local data = e.current_data
    local is_horizontal, coordinate, length, thumb_size = scrollbar_axis(control, data, e.position)
    local track_length = length - thumb_size
    local axis_position = is_horizontal and e.position.x or e.position.y

    if e.shift then
        local value = track_length > 0 and ugui.internal.clamp(coordinate / track_length, 0, 1) or 0
        scrollbar_set_event_value(data, value)
        data.drag_offset = nil
        e.handled = true
        return
    end

    local thumb_start = ugui.internal.remap(data.value, 0, 1, 0, track_length)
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
    scrollbar_set_event_value(data, scrollbar_value_from_position(control, data, e.position, data.drag_offset))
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
        scrollbar_set_event_value(data, scrollbar_value_from_position(control, data, e.position, data.drag_offset))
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

    local step = math.min(math.max(control.ratio, 0), 1)
    if step > 0 and step < 1 then
        scrollbar_set_event_value(e.current_data, ugui.internal.clamp(e.current_data.value - delta * step, 0, 1))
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

    local is_horizontal = rectangle.width > rectangle.height

    ---@type UguiRect
    local thumb_rectangle

    if is_horizontal then
        local scrollbar_width = rectangle.width * control.ratio
        local scrollbar_x = ugui.internal.remap(data.value, 0, 1, 0, rectangle.width - scrollbar_width)
        thumb_rectangle = {
            x = rectangle.x + scrollbar_x,
            y = rectangle.y,
            width = scrollbar_width,
            height = rectangle.height,
        }
    else
        local scrollbar_height = rectangle.height * control.ratio
        local scrollbar_y = ugui.internal.remap(data.value, 0, 1, 0, rectangle.height - scrollbar_height)
        thumb_rectangle = {
            x = rectangle.x,
            y = rectangle.y + scrollbar_y,
            width = rectangle.width,
            height = scrollbar_height,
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

---Places a ScrollBar.
---@param control ScrollBar The control table.
---@param fn fun()? A callback whose placed controls become children of the scrollbar.
---@return number, Meta # The new value.
function ugui.scrollbar(control, fn)
    ugui.internal.assert(type(control.value) == 'number', 'expected value to be number')
    ugui.internal.assert(type(control.ratio) == 'number', 'expected ratio to be number')
    control = ugui.internal.deep_merge(ugui.scrollbar_base, control)
    control.draw = control.draw or ugui.scrollbar_draw
    control.logic = control.logic or ugui.scrollbar_logic
    control.onmousedown = control.onmousedown or ugui.scrollbar_mousedown
    control.onmousemove = control.onmousemove or ugui.scrollbar_mousemove
    control.onmouseup = control.onmouseup or ugui.scrollbar_mouseup
    control.onclick = control.onclick or ugui.scrollbar_click
    control.onwheel = control.onwheel or ugui.scrollbar_wheel
    local result = ugui.internal.control(control, 'scrollbar', fn)

    return result.primary, result.meta
end
