--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--


---Updates the debug scale in response to Ctrl+Up/Down.
---@param environment Environment The environment for the current frame.
---@return number scale The scale to use for the current frame.
ugui.internal.update_debug_scale = function(environment)
    if not ugui.DEBUG then
        ugui.internal.debug_scale = nil
        return environment.scale or 1
    end

    local scale = ugui.internal.debug_scale or environment.scale or 1
    for _, e in ipairs(environment.key_events) do
        if e.pressed and not e['repeat'] and e.ctrl then
            if e.keycode2 == Mupen.keycode.SDLK_UP then
                scale = scale + 0.05
            elseif e.keycode2 == Mupen.keycode.SDLK_DOWN then
                scale = math.max(0.05, scale - 0.05)
            end
        end
    end

    ugui.internal.debug_scale = scale
    return scale
end

---Updates the rolling one-second frametime average used by the debug overlay.
---@param current_time number The current os.clock time.
ugui.internal.update_debug_frame_time = function(current_time)
    if ugui.internal.delta_time > 0 then
        ugui.internal.frame_times[#ugui.internal.frame_times + 1] = {
            t = current_time,
            dt = ugui.internal.delta_time,
        }
    end

    local cutoff = current_time - 1.0
    local first_frame_time = 1
    while first_frame_time <= #ugui.internal.frame_times
        and ugui.internal.frame_times[first_frame_time].t < cutoff do
        first_frame_time = first_frame_time + 1
    end

    if first_frame_time > 1 then
        for i = first_frame_time, #ugui.internal.frame_times do
            ugui.internal.frame_times[i - first_frame_time + 1] = ugui.internal.frame_times[i]
        end
        for i = #ugui.internal.frame_times, #ugui.internal.frame_times - first_frame_time + 2, -1 do
            ugui.internal.frame_times[i] = nil
        end
    end

    local total_frame_time = 0
    for i = 1, #ugui.internal.frame_times do
        total_frame_time = total_frame_time + ugui.internal.frame_times[i].dt
    end

    if #ugui.internal.frame_times > 0 then
        ugui.internal.average_frame_time = total_frame_time / #ugui.internal.frame_times
    else
        ugui.internal.average_frame_time = 0
    end
end

---Records time spent executing a control.
---@param uid UID The control's UID.
---@param start_time number The os.clock time before execution began.
ugui.internal.record_control_execution_time = function(uid, start_time)
    ugui.internal.control_execution_times[uid] =
        (ugui.internal.control_execution_times[uid] or 0) + os.clock() - start_time
end

---Records time spent drawing a control.
---@param uid UID The control's UID.
---@param start_time number The os.clock time before drawing began.
ugui.internal.record_control_draw_time = function(uid, start_time)
    ugui.internal.control_draw_times[uid] =
        (ugui.internal.control_draw_times[uid] or 0) + os.clock() - start_time
end

---Draws debug markers for a control's input state.
---@param control Control The control to mark.
ugui.internal.draw_debug_control_state = function(control)
    if not ugui.DEBUG then
        return
    end

    local p = ugui.internal.painter
    if ugui.internal.keyboard_captured_control == control.uid then
        local rectangle = {
            x = control.rectangle.x - 4,
            y = control.rectangle.y - 4,
            width = control.rectangle.width + 8,
            height = control.rectangle.height + 8,
        }
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:stroke('#000000', {width = 2})
    end
    if ugui.internal.mouse_captured_control == control.uid then
        local rectangle = {
            x = control.rectangle.x - 8,
            y = control.rectangle.y - 8,
            width = control.rectangle.width + 16,
            height = control.rectangle.height + 16,
        }
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:stroke('#FF0000', {width = 2})
    end
end

---Draws the debug frametime and per-control timing overlay.
ugui.internal.draw_debug_overlay = function()
    if not ugui.DEBUG then
        return
    end

    local p = ugui.internal.painter
    local debug_font_size = ugui.standard_styler.params.font_size + 2
    local debug_text_rectangle = {
        x = 0,
        y = 0,
        width = ugui.internal.environment.window_size.x,
        height = debug_font_size + 2,
    }

    local average_frame_time = ugui.internal.average_frame_time
    local frames_per_second = average_frame_time > 0 and 1 / average_frame_time or 0
    local frame_time_text
    if #ugui.internal.frame_times == 0 then
        frame_time_text = 'wait...'
    else
        frame_time_text = string.format('took %.2f ms (~%.2f FPS)', average_frame_time * 1000, frames_per_second)
    end
    frame_time_text = string.format(
        '%s | Ctrl + Up/Down: scale +/- 5%% (%.0f%%)',
        frame_time_text,
        ugui.internal.scale * 100
    )

    p:begin_path()
    p:text(frame_time_text, ugui.internal.rect_to_painter_rect(debug_text_rectangle), {
        family = ugui.standard_styler.params.font_name,
        size = debug_font_size,
        align_x = 'right',
        align_y = 'top',
        antialiased = ugui.standard_styler.params.cleartype,
        overflow = 'visible',
        clip = false,
    })
    p:fill(ugui.internal.color_source_to_painter_color('#000000'))

    local execution_entries = {}
    for i = 1, #ugui.internal.scene, 1 do
        local entry = ugui.internal.scene[i]
        local execution_time = ugui.internal.control_execution_times[entry.control.uid] or 0
        local draw_time = ugui.internal.control_draw_times[entry.control.uid] or 0
        execution_entries[#execution_entries + 1] = {
            uid = entry.control.uid,
            max_time = math.max(execution_time, draw_time),
            text = string.format(
                '%s (%d) - %.2fms - %.2fms',
                entry.type,
                entry.control.uid,
                execution_time * 1000,
                draw_time * 1000
            ),
        }
    end

    table.sort(execution_entries, function(a, b)
        if a.max_time == b.max_time then
            return a.uid < b.uid
        end
        return a.max_time > b.max_time
    end)

    local execution_lines = {}
    for i = 1, #execution_entries, 1 do
        execution_lines[i] = execution_entries[i].text
    end

    if #execution_lines > 0 then
        local execution_text_rectangle = {
            x = 0,
            y = debug_font_size + 4,
            width = ugui.internal.environment.window_size.x,
            height = ugui.internal.environment.window_size.y - debug_font_size - 4,
        }
        p:begin_path()
        p:text(table.concat(execution_lines, '\n'),
            ugui.internal.rect_to_painter_rect(execution_text_rectangle), {
                family = ugui.standard_styler.params.font_name,
                size = debug_font_size,
                align_x = 'right',
                align_y = 'top',
                antialiased = ugui.standard_styler.params.cleartype,
                overflow = 'visible',
                clip = false,
            })
        p:fill(ugui.internal.color_source_to_painter_color('#000000'))
    end
end
