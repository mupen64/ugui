--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiTrackBar : UguiControl
---@field public value number The current value in the range 0-1.
---@field public trackbar_track_thickness number? The track thickness.
---@field public trackbar_bar_width number? The thumb width.
---@field public trackbar_bar_height number? The thumb height.
---@field public trackbar_back_color UguiColorSource? The track color.
---@field public trackbar_border_color UguiColorSource? The track border color.
---@field public trackbar_thumb_color UguiColorSource? The thumb color.
---A trackbar which can have its value adjusted.

ugui.internal.register_validator('UguiTrackBar', function(control)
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


---@param control UguiTrackBar
---@param data UguiControlData
function ugui.trackbar_logic(control, data)
    if data.event_value_pending then
        data.event_value_pending = nil
    else
        data.value = control.value
    end

    data.value = ugui.internal.clamp(data.value, 0, 1)

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)

    data.primary = data.value
end

---@param data UguiControlData
---@param position UguiVector2
local function trackbar_set_event_value(data, position)
    local rectangle = data.render_rect
    local is_horizontal = rectangle.width > rectangle.height
    local length = is_horizontal and rectangle.width or rectangle.height
    local coordinate = is_horizontal and position.x or position.y
    data.value = length > 0 and ugui.internal.clamp(coordinate / length, 0, 1) or 0
    data.primary = data.value
    data.event_value_pending = true
end

---@param e UguiMouseDownEvent
function ugui.trackbar_mousedown(e)
    if e.button ~= 0 then
        return
    end

    local data = e.current_data
    data.dragging = true
    trackbar_set_event_value(data, e.position)
    e.handled = true
end

---@param e UguiMouseMoveEvent
function ugui.trackbar_mousemove(e)
    local data = e.current_data
    if not data.dragging then
        return
    end

    trackbar_set_event_value(data, e.position)
    e.handled = true
end

---@param e UguiMouseUpEvent
function ugui.trackbar_mouseup(e)
    if e.button ~= 0 then
        return
    end

    local data = e.current_data
    if data.dragging then
        trackbar_set_event_value(data, e.position)
        data.dragging = nil
        e.handled = true
    end
end

---@param e UguiKeyDownEvent
function ugui.trackbar_keydown(e)
    local keys = Mupen.keycode
    local key = e.keycode
    if key ~= keys.SDLK_LEFT and key ~= keys.SDLK_RIGHT and key ~= keys.SDLK_UP and key ~= keys.SDLK_DOWN then
        return
    end

    local rectangle = e.current_data.render_rect
    local is_horizontal = rectangle.width > rectangle.height
    if (is_horizontal and key ~= keys.SDLK_LEFT and key ~= keys.SDLK_RIGHT)
        or (not is_horizontal and key ~= keys.SDLK_UP and key ~= keys.SDLK_DOWN) then
        return
    end

    local increasing = key == keys.SDLK_RIGHT or (not is_horizontal and key == keys.SDLK_DOWN)
    local data = e.current_data
    data.keyboard_active = true
    data.value = ugui.internal.clamp(data.value + (increasing and 0.01 or -0.01), 0, 1)
    data.primary = data.value
    data.event_value_pending = true
    e.handled = true
end

---@param e UguiClickEvent
function ugui.trackbar_click(e)
    if e.button == 0 then
        e.handled = true
    end
end

---Provides custom drawing for UguiTrackBar.
---@param control UguiTrackBar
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

function ugui.trackbar_keyup(e)
    local keys = Mupen.keycode
    if e.keycode == keys.SDLK_LEFT or e.keycode == keys.SDLK_RIGHT
        or e.keycode == keys.SDLK_UP or e.keycode == keys.SDLK_DOWN then
        e.current_data.keyboard_active = false
    end
end

function ugui.trackbar_override_visual_state(params)
    if params.data.keyboard_active then
        params.visual_state = ugui.visual_states.active
    end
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
    onmousedown = ugui.trackbar_mousedown,
    onmousemove = ugui.trackbar_mousemove,
    onmouseup = ugui.trackbar_mouseup,
    onclick = ugui.trackbar_click,
    onkeydown = ugui.trackbar_keydown,
    onkeyup = ugui.trackbar_keyup,
    override_visual_state = ugui.trackbar_override_visual_state,
}

---Places a UguiTrackBar.
---@param control UguiTrackBar The control table.
---@param fn fun()? A callback whose placed controls become children of the trackbar.
---@return number, UguiMeta # The trackbar's new value.
function ugui.trackbar(control, fn)
    ugui.internal.deep_merge_direct(ugui.trackbar_base, control)
    ugui.internal.validate('UguiTrackBar', control)
    local result = ugui.internal.control(control, 'trackbar', fn)
    return result.primary, result.meta
end
