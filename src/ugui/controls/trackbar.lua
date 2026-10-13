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
---@param data UguiControlData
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
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect
    local visual_state = ugui.get_visual_state(control)

    if ugui.internal.mouse_captured_control == control.uid and control._enabled then
        visual_state = ugui.visual_states.active
    end

    local is_horizontal = rectangle.width > rectangle.height
    local track_rectangle = {}
    if not is_horizontal then
        track_rectangle = {
            x = rectangle.x + rectangle.width / 2 - control.trackbar_track_thickness / 2,
            y = rectangle.y,
            width = control.trackbar_track_thickness,
            height = rectangle.height,
        }
    else
        track_rectangle = {
            x = rectangle.x,
            y = rectangle.y + rectangle.height / 2 - control.trackbar_track_thickness / 2,
            width = rectangle.width,
            height = control.trackbar_track_thickness,
        }
    end

    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(track_rectangle, 1)))
    p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_border_colors[visual_state]))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(track_rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_back_colors[visual_state]))

    local effective_bar_height = math.min(
        (is_horizontal and rectangle.height or rectangle.width) * 2,
        control.trackbar_bar_height)
    local head_rectangle = {}
    if not is_horizontal then
        head_rectangle = {
            x = rectangle.x + rectangle.width / 2 - effective_bar_height / 2,
            y = rectangle.y + (data.value * rectangle.height) - control.trackbar_bar_width / 2,
            width = effective_bar_height,
            height = control.trackbar_bar_width,
        }
    else
        head_rectangle = {
            x = rectangle.x + (data.value * rectangle.width) - control.trackbar_bar_width / 2,
            y = rectangle.y + rectangle.height / 2 - effective_bar_height / 2,
            width = control.trackbar_bar_width,
            height = effective_bar_height,
        }
    end
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(head_rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_thumb_colors[visual_state]))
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
