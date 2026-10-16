--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Trackbar : UguiControl
---@field public value number The current value in the range 0-1.
---@field public trackbar_track_thickness number? The track thickness.
---@field public trackbar_bar_width number? The thumb width.
---@field public trackbar_bar_height number? The thumb height.
---@field public trackbar_back_color UguiColorSource? The track color.
---@field public trackbar_border_color UguiColorSource? The track border color.
---@field public trackbar_thumb_color UguiColorSource? The thumb color.
---A trackbar which can have its value adjusted.

ugui.internal.register_validator('TrackBar', function(control)
    ugui.internal.validate_many({
        {'number', control.value},
        {'number', control.trackbar_track_thickness},
        {'number', control.trackbar_bar_width},
        {'number', control.trackbar_bar_height},
        {'UguiColorSource', control.trackbar_back_color},
        {'UguiColorSource', control.trackbar_border_color},
        {'UguiColorSource', control.trackbar_thumb_color},
    })
end)

---Gets the number of UID slots reserved by a Trackbar.
---@return integer
function ugui.trackbar_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---@param control Trackbar
---@param data UguiControlData
function ugui.trackbar_logic(control, data)
    data.value = control.value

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

    data.primary = data.value
end

---Provides custom drawing for Trackbar.
---@param control Trackbar
---@param data UguiControlData
function ugui.trackbar_draw(control, data)
    local rectangle = data.render_rect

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
    p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_border_color))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(track_rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_back_color))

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
    p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_thumb_color))
end

ugui.trackbar_base = {
    trackbar_track_thickness = 2,
    trackbar_bar_width = 6,
    trackbar_bar_height = 16,
    trackbar_back_color = '#E7EAEA',
    trackbar_border_color = '#D6D6D6',
    trackbar_thumb_color = '#007AD9',
    states = {
        [ugui.visual_states.hovered] = {
            trackbar_thumb_color = '#171717',
        },
        [ugui.visual_states.active] = {
            trackbar_thumb_color = '#CCCCCC',
        },
        [ugui.visual_states.disabled] = {
            trackbar_thumb_color = '#CCCCCC',
        },
    },
    draw = ugui.trackbar_draw,
    logic = ugui.trackbar_logic,
}

---Places a Trackbar.
---@param control Trackbar The control table.
---@param fn fun()? A callback whose placed controls become children of the trackbar.
---@return number, Meta # The trackbar's new value.
function ugui.trackbar(control, fn)
    control = ugui.internal.deep_merge(ugui.trackbar_base, control)
    ugui.internal.validate('TrackBar', control)
    local result = ugui.internal.control(control, 'trackbar', fn)
    return result.primary, result.meta
end
