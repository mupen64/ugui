--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--


local debug_timing_smoothing_seconds = 0.5

local debug_uid_provider = (function()
    local uid_enumerator = math.mininteger
    local allocated = {}

    local function enum_next(count)
        local current = uid_enumerator
        uid_enumerator = uid_enumerator + (count or 1)
        return current
    end

    local function allocate_once(key, allocator)
        if not allocated[key] then
            allocated[key] = allocator(enum_next)
        end
        return allocated[key]
    end

    return {allocate_once = allocate_once}
end)()

---Updates debug overlay options in response to keyboard shortcuts.
---@param environment UguiEnvironment The environment for the current frame.
---@return number scale The scale to use for the current frame.
ugui.internal.update_debug_scale = function(environment)
    if not ugui.DEBUG then
        ugui.internal.debug_scale = nil
        return environment.scale or 1
    end

    local scale = ugui.internal.debug_scale or environment.scale or 1
    for i = 1, #environment.key_events do
        local e = environment.key_events[i]
        if e.pressed and not e['repeat'] then
            if e.ctrl then
                if e.keycode2 == Mupen.keycode.SDLK_UP then
                    scale = scale + 0.05
                elseif e.keycode2 == Mupen.keycode.SDLK_DOWN then
                    scale = math.max(0.05, scale - 0.05)
                elseif e.keycode2 == Mupen.keycode.SDLK_G then
                    ugui.internal.debug_control_time_group_by_type =
                        not ugui.internal.debug_control_time_group_by_type
                end
            end
            if e.keycode2 == Mupen.keycode.SDLK_ESCAPE then
                ugui.internal.debug_timing_view = nil
            end
        end
    end

    ugui.internal.debug_scale = scale
    return scale
end

---Computes the debug window layout in device-independent coordinates.
---@return table layout
ugui.internal.get_debug_overlay_layout = function()
    local window_size = ugui.internal.environment.window_size or {x = math.maxinteger, y = math.maxinteger}
    local debug_font_size = ugui.standard_styler.params.font_size + 2
    local available_width = math.max(1, window_size.x - 16)
    local desired_radius = math.max(1, math.min(48, (available_width - 40) / 2))
    local panel_width = math.min(available_width, math.max(256, desired_radius * 2 + 40) * 1.5)
    local radius = math.max(1, math.min(48, (panel_width - 40) / 2))
    local panel_y = 8
    local panel_x = math.max(0, window_size.x - panel_width - 8)
    return {
        panel_x = panel_x,
        panel_y = panel_y,
        panel_width = panel_width,
        panel_height = debug_font_size * 2 + radius * 2 + 106,
        collapsed_height = 30,
        chart_center_x = panel_x + panel_width / 2,
        chart_top = panel_y + 90,
        chart_radius = radius,
    }
end

---Places the debug panel and its real scene controls.
ugui.internal.add_debug_overlay_controls = function()
    if not ugui.DEBUG then
        return
    end

    if not ugui.internal.debug_overlay_control_uids then
        ugui.internal.debug_overlay_control_uids = debug_uid_provider.allocate_once('DebugOverlay', function(enum_next)
            local panel = enum_next()
            local title = enum_next()
            local frame = enum_next()
            local scale = enum_next()
            local grouping_button = enum_next()
            local button = enum_next()
            return {
                panel = panel,
                title = title,
                frame = frame,
                scale = scale,
                grouping_button = grouping_button,
                button = button,
            }
        end)
    end

    local uids = assert(ugui.internal.debug_overlay_control_uids)
    local layout = ugui.internal.get_debug_overlay_layout()
    local collapsed = ugui.internal.debug_panel_collapsed
    ugui.panel({
        uid = uids.panel,
        rectangle = {
            x = layout.panel_x,
            y = layout.panel_y,
            width = layout.panel_width,
            height = collapsed and layout.collapsed_height or layout.panel_height,
        },
        fill = '#F5F7FA',
        stroke = '#526273',
        stroke_style = {width = 1},
        border_radius = {x = 6, y = 6},
        hittestable = true,
        z_index = math.maxinteger,
    }, function()
        ugui.label({
            uid = uids.title,
            rectangle = {x = 10, y = 2, width = layout.panel_width - 54, height = 26},
            text = 'Control timings',
            color = {r = 38, g = 48, b = 60, a = 255},
            font_size = ugui.standard_styler.params.font_size + 2,
            align_x = ugui.alignment.start,
            align_y = ugui.alignment.center,
            plaintext = true,
            z_index = 1,
        })

        if not collapsed then
            local average_frame_time = ugui.internal.average_frame_time
            local frame_text = #ugui.internal.frame_times == 0
                and 'Frame: waiting for samples'
                or string.format('Frame: %.2f ms | %.1f FPS', average_frame_time * 1000,
                    average_frame_time > 0 and 1 / average_frame_time or 0)
            local gc_text
            if emu.get_gc_time and #ugui.internal.frame_times > 0 then
                local gc_time, host_fps = emu.get_gc_time()
                if gc_time and host_fps and host_fps > 0 then
                    gc_text = string.format(' | GC: ~%.2f ms/frame', gc_time * 1000 / host_fps)
                    frame_text = frame_text .. gc_text
                end
            end
            local scale_text = string.format('Scale: %.0f%% | Ctrl+Up/Down', ugui.internal.scale * 100)
            local function add_status_label(uid, text, y, fit)
                ugui.label({
                    uid = uid,
                    rectangle = {x = 12, y = y, width = layout.panel_width - 24, height = 18},
                    text = text,
                    color = {r = 62, g = 72, b = 84, a = 255},
                    font_size = ugui.standard_styler.params.font_size,
                    align_x = ugui.alignment.start,
                    align_y = ugui.alignment.center,
                    plaintext = true,
                    fit = fit,
                    z_index = 1,
                })
            end
            add_status_label(uids.frame, frame_text, 30, gc_text ~= nil)
            add_status_label(uids.scale, scale_text, 48)

            local timing_view = ugui.internal.debug_timing_view
            if timing_view == 'Logic' or timing_view == 'Rendering' then
                if ugui.button({
                        uid = uids.grouping_button,
                        rectangle = {x = layout.panel_width - 72, y = 90, width = 58, height = 14},
                        text = ugui.internal.debug_control_time_group_by_type and 'Type' or 'UguiUID',
                        tooltip = 'Toggle grouping (Ctrl+G)',
                        z_index = 2,
                    }) then
                    ugui.internal.debug_control_time_group_by_type =
                        not ugui.internal.debug_control_time_group_by_type
                end
            end
        end

        if ugui.button({
                uid = uids.button,
                rectangle = {x = layout.panel_width - 36, y = 3, width = 30, height = 24},
                text = collapsed and '+' or '-',
                tooltip = collapsed and 'Maximize control timings' or 'Minimize control timings',
                z_index = 2,
            }) then
            ugui.internal.debug_panel_collapsed = not collapsed
        end
    end)
end

---Records time spent in an end_frame section for the current frame.
---@param section string The section being measured.
---@param duration number The elapsed time, in seconds.
ugui.internal.record_debug_end_frame_time = function(section, duration)
    if not ugui.DEBUG then
        return
    end

    ugui.internal.debug_end_frame_sample[section] =
        (ugui.internal.debug_end_frame_sample[section] or 0) + duration
end

local function debug_smooth_timing_map(previous, current, alpha)
    local smoothed = {}
    for key, value in pairs(current) do
        local previous_value = previous[key]
        smoothed[key] = previous_value and previous_value + (value - previous_value) * alpha or value
    end
    for key, previous_value in pairs(previous) do
        if current[key] == nil then
            local value = previous_value * (1 - alpha)
            if value > 1e-12 then
                smoothed[key] = value
            end
        end
    end
    return smoothed
end

local function debug_smooth_control_timing_map(previous, current, alpha)
    local smoothed = {}
    for uid, timing in pairs(current) do
        local previous_timing = previous[uid]
        if previous_timing then
            smoothed[uid] = {
                execution_time = previous_timing.execution_time
                    + (timing.execution_time - previous_timing.execution_time) * alpha,
                draw_time = previous_timing.draw_time + (timing.draw_time - previous_timing.draw_time) * alpha,
            }
        else
            smoothed[uid] = timing
        end
    end
    for uid, previous_timing in pairs(previous) do
        if current[uid] == nil then
            local execution_time = previous_timing.execution_time * (1 - alpha)
            local draw_time = previous_timing.draw_time * (1 - alpha)
            if execution_time > 1e-12 or draw_time > 1e-12 then
                smoothed[uid] = {execution_time = execution_time, draw_time = draw_time}
            end
        end
    end
    return smoothed
end

---Updates rolling timing averages and their time-based smoothing.
---@param current_time number The current os.clock time.
ugui.internal.update_debug_frame_time = function(current_time)
    if not ugui.DEBUG then
        return
    end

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

    if ugui.DEBUG then
        local previous_update_time = ugui.internal.debug_timing_average_updated_at
        local elapsed = previous_update_time and math.max(0, current_time - previous_update_time) or 0
        local smoothing = previous_update_time and
            (1 - math.exp(-elapsed / debug_timing_smoothing_seconds)) or 1
        ugui.internal.debug_timing_average_updated_at = current_time

        ugui.internal.debug_end_frame_times[#ugui.internal.debug_end_frame_times + 1] = {
            t = current_time,
            sections = ugui.internal.debug_end_frame_sample,
        }
        ugui.internal.debug_end_frame_sample = {}

        local first_section_time = 1
        while first_section_time <= #ugui.internal.debug_end_frame_times
            and ugui.internal.debug_end_frame_times[first_section_time].t < cutoff do
            first_section_time = first_section_time + 1
        end
        if first_section_time > 1 then
            for i = first_section_time, #ugui.internal.debug_end_frame_times do
                ugui.internal.debug_end_frame_times[i - first_section_time + 1] =
                    ugui.internal.debug_end_frame_times[i]
            end
            for i = #ugui.internal.debug_end_frame_times,
                #ugui.internal.debug_end_frame_times - first_section_time + 2, -1 do
                ugui.internal.debug_end_frame_times[i] = nil
            end
        end

        local section_totals = {}
        for i = 1, #ugui.internal.debug_end_frame_times do
            local sample = ugui.internal.debug_end_frame_times[i]
            for section, duration in pairs(sample.sections) do
                section_totals[section] = (section_totals[section] or 0) + duration
            end
        end
        local section_count = #ugui.internal.debug_end_frame_times
        local section_averages = {}
        if section_count > 0 then
            for section, duration in pairs(section_totals) do
                section_averages[section] = duration / section_count
            end
        end
        ugui.internal.average_debug_end_frame_times = debug_smooth_timing_map(
            ugui.internal.average_debug_end_frame_times, section_averages, smoothing)

        local control_sample = {}
        for uid, duration in pairs(ugui.internal.control_execution_times) do
            control_sample[uid] = {execution_time = duration, draw_time = 0}
        end
        for uid, duration in pairs(ugui.internal.control_draw_times) do
            local control = control_sample[uid]
            if not control then
                control = {execution_time = 0, draw_time = 0}
                control_sample[uid] = control
            end
            control.draw_time = duration
        end
        ugui.internal.debug_control_time_samples[#ugui.internal.debug_control_time_samples + 1] = {
            t = current_time,
            controls = control_sample,
        }

        local first_control_sample = 1
        while first_control_sample <= #ugui.internal.debug_control_time_samples
            and ugui.internal.debug_control_time_samples[first_control_sample].t < cutoff do
            first_control_sample = first_control_sample + 1
        end
        if first_control_sample > 1 then
            for i = first_control_sample, #ugui.internal.debug_control_time_samples do
                ugui.internal.debug_control_time_samples[i - first_control_sample + 1] =
                    ugui.internal.debug_control_time_samples[i]
            end
            for i = #ugui.internal.debug_control_time_samples,
                #ugui.internal.debug_control_time_samples - first_control_sample + 2, -1 do
                ugui.internal.debug_control_time_samples[i] = nil
            end
        end

        local control_totals = {}
        for i = 1, #ugui.internal.debug_control_time_samples do
            local sample = ugui.internal.debug_control_time_samples[i]
            for uid, control in pairs(sample.controls) do
                local total = control_totals[uid]
                if not total then
                    total = {execution_time = 0, draw_time = 0}
                    control_totals[uid] = total
                end
                total.execution_time = total.execution_time + control.execution_time
                total.draw_time = total.draw_time + control.draw_time
            end
        end
        local control_sample_count = #ugui.internal.debug_control_time_samples
        local control_averages = {}
        if control_sample_count > 0 then
            for uid, control in pairs(control_totals) do
                control_averages[uid] = {
                    execution_time = control.execution_time / control_sample_count,
                    draw_time = control.draw_time / control_sample_count,
                }
            end
        end
        ugui.internal.average_debug_control_times = debug_smooth_control_timing_map(
            ugui.internal.average_debug_control_times, control_averages, smoothing)
    else
        ugui.internal.debug_end_frame_sample = {}
    end
end

---Records time spent executing a control.
---@param uid UguiResolvedUID The control's resolved UguiUID.
---@param start_time number The os.clock time before execution began.
ugui.internal.record_control_execution_time = function(uid, start_time)
    if not ugui.DEBUG then
        return
    end

    ugui.internal.control_execution_times[uid] =
        (ugui.internal.control_execution_times[uid] or 0) + os.clock() - start_time
end

---Records time spent drawing a control.
---@param uid UguiResolvedUID The control's resolved UguiUID.
---@param start_time number The os.clock time before drawing began.
ugui.internal.record_control_draw_time = function(uid, start_time)
    if not ugui.DEBUG then
        return
    end

    ugui.internal.control_draw_times[uid] =
        (ugui.internal.control_draw_times[uid] or 0) + os.clock() - start_time
end

---Draws debug markers for a control's input state.
---@param control UguiControl The control to mark.
ugui.internal.draw_debug_control_state = function(control)
    if not ugui.DEBUG then
        return
    end

    local p = ugui.internal.painter
    local render_rect = control._render_rect
    if ugui.internal.keyboard_captured_control == control._uid then
        local rectangle = {
            x = render_rect.x - 4,
            y = render_rect.y - 4,
            width = render_rect.width + 8,
            height = render_rect.height + 8,
        }
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:stroke('#000000', {width = 2})
    end
    if ugui.internal.mouse_captured_control == control._uid then
        local rectangle = {
            x = render_rect.x - 8,
            y = render_rect.y - 8,
            width = render_rect.width + 16,
            height = render_rect.height + 16,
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
    local layout = ugui.internal.get_debug_overlay_layout()

    if ugui.internal.debug_panel_collapsed then
        return
    end

    local debug_uids = ugui.internal.debug_overlay_control_uids
    local control_entries = {}
    ugui.internal.foreach_scene_node(function(node)
        local uid = node.control._uid
        local is_debug_control = false
        ---@type _UguiInternalSceneNode|_UguiInternalSceneRoot?
        local ancestor = node
        while debug_uids and ancestor and ancestor ~= ugui.internal.scene_root do
            if ancestor.control._uid == debug_uids.panel then
                is_debug_control = true
                break
            end
            ancestor = ancestor.parent
        end
        if not is_debug_control then
            local timing = ugui.internal.average_debug_control_times[uid] or {}
            control_entries[#control_entries + 1] = {
                uid = uid,
                type = node.type,
                control_count = 1,
                execution_time = timing.execution_time or 0,
                draw_time = timing.draw_time or 0,
            }
        end
    end)

    local group_by_type = ugui.internal.debug_control_time_group_by_type
    local breakdown_entries = control_entries
    if group_by_type then
        local grouped_entries = {}
        local grouped_entry_indices = {}
        for i = 1, #control_entries do
            local entry = control_entries[i]
            local grouped_entry_index = grouped_entry_indices[entry.type]
            local grouped_entry
            if grouped_entry_index then
                grouped_entry = grouped_entries[grouped_entry_index]
            else
                grouped_entry = {
                    type = entry.type,
                    control_count = 0,
                    execution_time = 0,
                    draw_time = 0,
                }
                grouped_entries[#grouped_entries + 1] = grouped_entry
                grouped_entry_indices[entry.type] = #grouped_entries
            end
            grouped_entry.control_count = grouped_entry.control_count + 1
            grouped_entry.execution_time = grouped_entry.execution_time + entry.execution_time
            grouped_entry.draw_time = grouped_entry.draw_time + entry.draw_time
        end

        breakdown_entries = grouped_entries
    end

    local palette = {
        '#4E79A7', '#F28E2B', '#E15759', '#76B7B2', '#59A14F',
        '#EDC949', '#AF7AA1', '#FF9DA7', '#9C755F', '#BAB0AC',
    }
    local mouse_position = ugui.internal.environment.mouse_position
    local window_width = ugui.internal.environment.window_size.x
    local radius = layout.chart_radius
    local chart_top = layout.chart_top

    local function draw_debug_text(text, rectangle, align_x, align_y, color)
        p:begin_path()
        p:text(text, ugui.internal.rect_to_painter_rect(rectangle), {
            family = ugui.standard_styler.params.font_name,
            size = debug_font_size,
            align_x = align_x or 'center',
            align_y = align_y or 'top',
            antialiased = ugui.standard_styler.params.cleartype,
            overflow = 'visible',
            clip = false,
        })
        p:fill(ugui.internal.color_source_to_painter_color(color or '#000000'))
    end

    ---Draws the current timing pie and returns hovered and clicked slices.
    ---@param metric string
    ---@param title string
    ---@param center_x number
    ---@param source_entries table[]
    ---@param title_rectangle table?
    ---@param title_align string?
    ---@return table? hovered_entry
    ---@return table? clicked_entry
    local function draw_debug_pie_chart(metric, title, center_x, source_entries, title_rectangle, title_align)
        local entries = {}
        local total_time = 0
        for i = 1, #source_entries do
            local entry = source_entries[i]
            local value = entry[metric]
            if value > 0 then
                entries[#entries + 1] = entry
                total_time = total_time + value
            end
        end

        table.sort(entries, function(a, b)
            if a.type == b.type then
                return tostring(a.uid or 0) < tostring(b.uid or 0)
            end
            return a.type < b.type
        end)

        local total_text = string.format('%.2f ms', total_time * 1000)
        draw_debug_text(title, title_rectangle or {
            x = center_x - radius - 8,
            y = chart_top,
            width = radius * 2 + 16,
            height = debug_font_size + 2,
        }, title_align)
        draw_debug_text(total_text, {
            x = center_x - radius - 8,
            y = chart_top + debug_font_size,
            width = radius * 2 + 16,
            height = debug_font_size + 2,
        }, 'center', 'top', '#444444')

        local center_y = chart_top + debug_font_size * 2 + radius + 4
        if #entries == 0 then
            p:begin_path()
            p:arc(center_x, center_y, radius, 0, 2 * math.pi)
            p:fill(ugui.internal.color_source_to_painter_color('#D8DDE3'))
            draw_debug_text('no data', {
                x = center_x - radius,
                y = center_y - debug_font_size / 2,
                width = radius * 2,
                height = debug_font_size + 2,
            }, 'center', 'center', '#555555')
            return nil
        end

        local start_angle = -math.pi / 2
        local mouse_dx = mouse_position.x - center_x
        local mouse_dy = mouse_position.y - center_y
        local mouse_distance = math.sqrt(mouse_dx * mouse_dx + mouse_dy * mouse_dy)
        local hovered_entry = nil
        local angle_from_start = (math.atan2(mouse_dy, mouse_dx) + math.pi / 2) % (2 * math.pi)
        local elapsed_angle = 0

        for i = 1, #entries do
            local entry = entries[i]
            local sweep = entry[metric] / total_time * 2 * math.pi
            local end_angle = start_angle + sweep
            p:begin_path()
            p:move_to(center_x, center_y)
            p:line_to(center_x + radius * math.cos(start_angle), center_y + radius * math.sin(start_angle))
            p:arc(center_x, center_y, radius, start_angle, end_angle)
            p:close_path()

            local color_index
            if type(entry.uid) == 'number' then
                color_index = (entry.uid % #palette) + 1
            else
                local color_key = entry.uid or entry.type
                local color_hash = 0
                for i = 1, #color_key do
                    color_hash = (color_hash + string.byte(color_key, i)) % #palette
                end
                color_index = color_hash + 1
            end
            local slice_hovered = mouse_distance <= radius and angle_from_start >= elapsed_angle
                and angle_from_start < elapsed_angle + sweep
            if slice_hovered and not hovered_entry then
                hovered_entry = entry
            end

            local slice_color = ugui.color_source_to_rgbaf(palette[color_index])
            if slice_hovered then
                local highlight = 0.4
                slice_color.r = slice_color.r + (1 - slice_color.r) * highlight
                slice_color.g = slice_color.g + (1 - slice_color.g) * highlight
                slice_color.b = slice_color.b + (1 - slice_color.b) * highlight
            end
            p:fill(ugui.internal.rgbaf_to_painter_color(slice_color))

            elapsed_angle = elapsed_angle + sweep
            start_angle = end_angle
        end

        p:begin_path()
        p:arc(center_x, center_y, radius, 0, 2 * math.pi)
        p:stroke({r = 0.16, g = 0.18, b = 0.21, a = 0.8}, {width = 1})

        local clicked_entry = ugui.internal.is_mouse_just_down() and hovered_entry or nil
        return hovered_entry, clicked_entry
    end

    local internal_entries = {}
    local logic_total = 0
    for i = 1, #control_entries do
        logic_total = logic_total + control_entries[i].execution_time
    end
    for section, duration in pairs(ugui.internal.average_debug_end_frame_times) do
        internal_entries[#internal_entries + 1] = {
            type = section,
            internal_time = duration,
        }
    end
    internal_entries[#internal_entries + 1] = {type = 'Logic', internal_time = logic_total}

    local view = ugui.internal.debug_timing_view
    local chart_entries = internal_entries
    local chart_metric = 'internal_time'
    local chart_title = 'internals'
    if view then
        chart_entries = breakdown_entries
        chart_metric = view == 'Logic' and 'execution_time' or 'draw_time'
        chart_title = string.format('< internals / %s', string.lower(view))
    end

    local chart_center_x = layout.chart_center_x
    local title_rectangle
    local title_align = 'center'
    if view == 'Logic' or view == 'Rendering' then
        title_rectangle = {
            x = layout.panel_x + 12,
            y = chart_top,
            width = layout.panel_width - 92,
            height = debug_font_size + 2,
        }
        title_align = 'left'
    end
    local hovered_slice, clicked_slice = draw_debug_pie_chart(
        chart_metric, chart_title, chart_center_x, chart_entries, title_rectangle, title_align)
    local hovered_metric_key = chart_metric

    if view and ugui.internal.is_mouse_just_down()
        and mouse_position.x >= chart_center_x - radius - 8
        and mouse_position.x <= chart_center_x + radius + 8
        and mouse_position.y >= chart_top
        and mouse_position.y <= chart_top + debug_font_size + 2 then
        ugui.internal.debug_timing_view = nil
    elseif not view and clicked_slice
        and (clicked_slice.type == 'Logic' or clicked_slice.type == 'Rendering') then
        ugui.internal.debug_timing_view = clicked_slice.type
    end

    if hovered_slice then
        local hovered_time = hovered_slice[hovered_metric_key]
        local hovered_share = 0
        for i = 1, #chart_entries do
            hovered_share = hovered_share + chart_entries[i][hovered_metric_key]
        end
        local percentage = hovered_share > 0 and hovered_time / hovered_share * 100 or 0
        local tooltip_text
        if view then
            local control_label
            if group_by_type then
                control_label = string.format('%s (%d controls)', hovered_slice.type, hovered_slice.control_count)
            else
                control_label = string.format('%s (%s)', hovered_slice.type, tostring(hovered_slice.uid))
            end
            tooltip_text = string.format('%s\n%s: %.3f ms\n%.1f%% of total',
                control_label, view, hovered_time * 1000, percentage)
        elseif hovered_slice.type == 'Logic' or hovered_slice.type == 'Rendering' then
            tooltip_text = string.format('%s: %.3f ms\n%.1f%% of total\nClick to inspect controls',
                hovered_slice.type, hovered_time * 1000, percentage)
        else
            tooltip_text = string.format('%s: %.3f ms\n%.1f%% of total',
                hovered_slice.type, hovered_time * 1000, percentage)
        end
        local tooltip_width = 260
        local tooltip_height = debug_font_size * 5 + 20
        local tooltip_x = mouse_position.x + 14
        local tooltip_y = mouse_position.y + 14
        if tooltip_x + tooltip_width > window_width then
            tooltip_x = mouse_position.x - tooltip_width - 14
        end
        if tooltip_y + tooltip_height > ugui.internal.environment.window_size.y then
            tooltip_y = mouse_position.y - tooltip_height - 14
        end
        tooltip_x = math.max(4, math.min(tooltip_x, window_width - tooltip_width - 4))
        tooltip_y = math.max(4, math.min(tooltip_y,
            ugui.internal.environment.window_size.y - tooltip_height - 4))
        local tooltip_rectangle = {
            x = tooltip_x,
            y = tooltip_y,
            width = tooltip_width,
            height = tooltip_height,
        }
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(tooltip_rectangle))
        p:fill({r = 0.08, g = 0.09, b = 0.11, a = 0.94})
        p:stroke({r = 0.75, g = 0.78, b = 0.82, a = 1}, {width = 1})
        draw_debug_text(tooltip_text, {
            x = tooltip_x + 8,
            y = tooltip_y + 6,
            width = tooltip_width - 16,
            height = tooltip_height - 12,
        }, 'left', 'top', '#FFFFFF')
    end
end
