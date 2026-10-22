--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiTrackbar : UguiControl
---@field public value number The current value in the range 0-1.
---A trackbar which can have its value adjusted.

---@param control UguiTrackbar
---@param data any
---@return UguiControlReturnValue
local function trackbar_get_return_value(control, data)
    data.value = control.value
    local rectangle = control._render_rect

    if ugui.internal.mouse_captured_control == control._uid then
        local mouse_position = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
            or ugui.internal.environment.mouse_position
        if rectangle.width > rectangle.height then
            data.value = (mouse_position.x - rectangle.x) / rectangle.width
        else
            data.value = (mouse_position.y - rectangle.y) / rectangle.height
        end
    end

    data.value = ugui.internal.clamp(data.value, 0, 1)

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)

    return {
        primary = data.value,
        meta = { signal_change = data.signal_change },
    }
end


local trackbar_draw = function(control)
    ugui.standard_styler.draw_trackbar(control)
end

---Places a UguiTrackbar.
---@param control UguiTrackbar The control table.
---@param fn fun()? A callback whose placed controls become children of the trackbar.
---@return number, UguiMeta # The trackbar's new value.
ugui.trackbar = function(control, fn)
    ugui.internal.assert(type(control.value) == 'number', 'expected position to be number')
    control.draw = control.draw or trackbar_draw
    control.get_return_value = control.get_return_value or trackbar_get_return_value
    local result = ugui.internal.control(control, 'trackbar', fn)
    return result.primary, result.meta
end
