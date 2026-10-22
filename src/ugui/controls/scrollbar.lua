--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiScrollBar : UguiControl
---@field public value number The scroll proportion in the range 0-1.
---@field public ratio number The overflow ratio, which is calculated by dividing the desired content dimensions by the relevant attached control's (e.g.: a listbox's) dimensions.
---@field private _overflow_axis "x"|"y"? Fixed orientation for an automatic overflow scrollbar.
---A scrollbar which allows scrolling horizontally or vertically, depending on the control's dimensions.

---@param control UguiScrollBar
---@param data any
---@return UguiControlReturnValue
local function scrollbar_get_return_value(control, data)
    data.value = control.value
    local rectangle = control._render_rect

    local is_horizontal = control._overflow_axis == 'x'
        or (control._overflow_axis == nil and rectangle.width > rectangle.height)

    local thumb_size = is_horizontal
        and rectangle.width * control.ratio
        or rectangle.height * control.ratio

    if ugui.internal.clicked_control == control._uid and ugui.internal.environment.shift then
        local mouse_pos = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
            or ugui.internal.environment.mouse_position
        local current_pos = is_horizontal and (mouse_pos.x - rectangle.x) or (mouse_pos.y - rectangle.y)
        local track_length = (is_horizontal and rectangle.width or rectangle.height) - thumb_size
        data.value = ugui.internal.clamp(current_pos / track_length, 0, 1)
    else
        if ugui.internal.mouse_captured_control == control._uid then
            local mouse_pos = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
                or ugui.internal.environment.mouse_position
            local mouse_down = ugui.internal.untransform_point(control, ugui.internal.mouse_down_position)
                or ugui.internal.mouse_down_position

            if data.drag_offset == nil then
                if is_horizontal then
                    local thumb_start = ugui.internal.remap(data.value, 0, 1, 0, rectangle.width - thumb_size)
                    data.drag_offset = mouse_down.x - (rectangle.x + thumb_start)
                else
                    local thumb_start = ugui.internal.remap(data.value, 0, 1, 0, rectangle.height - thumb_size)
                    data.drag_offset = mouse_down.y - (rectangle.y + thumb_start)
                end
            end

            local current_pos = is_horizontal and (mouse_pos.x - rectangle.x - data.drag_offset)
                or (mouse_pos.y - rectangle.y - data.drag_offset)
            local track_length = (is_horizontal and rectangle.width or rectangle.height) - thumb_size

            data.value = ugui.internal.clamp(current_pos / track_length, 0, 1)
        else
            data.drag_offset = nil
        end
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)

    return {
        primary = data.value,
        meta = {signal_change = data.signal_change},
    }
end


local scrollbar_draw = function(control)
    local data = ugui.internal.control_data[control._uid]
    local rectangle = control._render_rect
    local is_horizontal = control._overflow_axis == 'x'
        or (control._overflow_axis == nil and rectangle.width > rectangle.height)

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

    ugui.standard_styler.draw_scrollbar(control, thumb_rectangle)
end

---Places a UguiScrollBar.
---@param control UguiScrollBar The control table.
---@param fn fun()? A callback whose placed controls become children of the scrollbar.
---@return number, UguiMeta # The new value.
ugui.scrollbar = function(control, fn)
    ugui.internal.assert(type(control.value) == 'number', 'expected value to be number')
    ugui.internal.assert(type(control.ratio) == 'number', 'expected ratio to be number')
    control.draw = control.draw or scrollbar_draw
    control.get_return_value = control.get_return_value or scrollbar_get_return_value
    local result = ugui.internal.control(control, 'scrollbar', fn)
    ---@cast result UguiControlReturnValue
    return result.primary, result.meta
end
