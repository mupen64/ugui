--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Trackbar : UguiControl
---@field public value number The current value in the range 0-1.
---@field public trackbar_track_thickness? number The track thickness.
---@field public trackbar_bar_width? number The thumb width.
---@field public trackbar_bar_height? number The thumb height.
---@field public trackbar_back_colors? table<integer, UguiColorSource> Per-visual-state track colors.
---@field public trackbar_border_colors? table<integer, UguiColorSource> Per-visual-state track border colors.
---@field public trackbar_thumb_colors? table<integer, UguiColorSource> Per-visual-state thumb colors.
---A trackbar which can have its value adjusted.

ugui.trackbar_mixin = {
    trackbar_track_thickness = 2,
    trackbar_bar_width = 6,
    trackbar_bar_height = 16,
    trackbar_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#E7EAEA'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#E7EAEA'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#E7EAEA'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#E7EAEA'),
    },
    trackbar_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#D6D6D6'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#D6D6D6'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#D6D6D6'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#D6D6D6'),
    },
    trackbar_thumb_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#007AD9'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#171717'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#CCCCCC'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
}

---Gets the number of UID slots reserved by a Trackbar.
---@return integer
ugui.trackbar_uids = function()
    return 1
end

---@param control Trackbar
---@param data any
---@return ControlReturnValue
local function trackbar_get_return_value(control, data)
    data.value = control.value
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect

    if ugui.internal.mouse_captured_control == control.uid then
        if rectangle.width > rectangle.height then
            data.value = (ugui.internal.environment.mouse_position.x - rectangle.x) / rectangle.width
        else
            data.value = (ugui.internal.environment.mouse_position.y - rectangle.y) / rectangle.height
        end
    end

    data.value = ugui.internal.clamp(data.value, 0, 1)

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)

    return {
        primary = data.value,
        meta = { signal_change = data.signal_change },
    }
end


---Provides custom drawing for Trackbar.
---@param control Trackbar
ugui.trackbar_draw = function(control)
    ugui.standard_styler.draw_trackbar(control)
end

---Places a Trackbar.
---@param control Trackbar The control table.
---@param fn fun()? A callback whose placed controls become children of the trackbar.
---@return number, Meta # The trackbar's new value.
ugui.trackbar = function(control, fn)
    ugui.internal.assert(type(control.value) == 'number', 'expected position to be number')
    control = ugui.internal.deep_merge(ugui.trackbar_mixin, control)
    control.draw = control.draw or ugui.trackbar_draw
    control.get_return_value = control.get_return_value or trackbar_get_return_value
    local result = ugui.internal.control(control, 'trackbar', fn)
    return result.primary, result.meta
end
