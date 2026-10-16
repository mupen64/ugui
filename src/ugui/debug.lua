--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--


local debug_timing_smoothing_seconds = 0.5

local debug_profile_state
local debug_profile_names

local function debug_profile_collect_names()
    local names = {}
    local visited = {}
    local function visit(value, path, depth)
        if type(value) == 'function' then
            if not names[value] or #path < #names[value] then
                names[value] = path
            end
        elseif type(value) == 'table' and depth > 0 and not visited[value] then
            visited[value] = true
            for key, child in next, value do
                if type(key) == 'string' and key:match('^[%a_][%w_]*$') then
                    visit(child, path == '' and key or path .. '.' .. key, depth - 1)
                end
            end
        end
    end
    visit(ugui, 'ugui', 4)
    visited[_G] = true
    for key, value in next, _G do
        if type(key) == 'string' and key ~= 'package' then
            visit(value, key, 3)
        end
    end
    if ugui.internal.painter then
        visit(ugui.internal.painter, 'painter.current()', 2)
        local metatable = getmetatable(ugui.internal.painter)
        if type(metatable) == 'table' then
            visit(rawget(metatable, '__index'), 'painter', 2)
        end
    end
    return names
end

local function debug_profile_hook(event)
    local state = debug_profile_state
    local now = os.clock()
    local stack = state.stack
    local current = stack[#stack]
    if current then
        state.times[current] = (state.times[current] or 0) + math.max(0, now - state.previous_time)
    end

    local info = debug.getinfo(2, 'fnS')
    if event == 'call' or event == 'tail call' then
        if event == 'tail call' then
            stack[#stack] = nil
        end
        stack[#stack + 1] = info.func
        if not state.labels[info.func] then
            local name = debug_profile_names[info.func] or info.name
            if not name then
                local caller = debug.getinfo(3, 'nSl')
                name = caller and string.format('<callback in %s at %s:%d>',
                    caller.name or 'chunk', caller.short_src, caller.currentline) or '<anonymous>'
            end
            local source = info.source:sub(1, 1) == '@' and info.source:sub(2) or info.short_src
            state.labels[info.func] = info.what == 'C' and (name .. ' [C]')
                or string.format('%s (%s:%d-%d)', name, source, info.linedefined, info.lastlinedefined)
        end
    elseif event == 'return' then
        for i = #stack, 1, -1 do
            if stack[i] == info.func then
                for j = #stack, i, -1 do
                    stack[j] = nil
                end
                break
            end
        end
    end
    state.previous_time = os.clock()
end

function ugui.internal.start_debug_profile()
    ugui.internal.debug_profile_status = nil
    if not ugui.DEBUG or not ugui.DEBUG_PROFILE then
        ugui.internal.debug_profile_entries = nil
        ugui.internal.debug_profile_averages = nil
        ugui.internal.debug_profile_updated_at = nil
        debug_profile_names = nil
        return
    end
    if not debug or not debug.sethook or not debug.gethook or not debug.getinfo then
        ugui.internal.debug_profile_status = 'Debug hooks unavailable'
        return
    end
    if debug.gethook() then
        ugui.internal.debug_profile_status = 'Another debug hook is active'
        return
    end

    debug_profile_names = debug_profile_names or debug_profile_collect_names()
    local stack = {}
    local level = 1
    while true do
        local info = debug.getinfo(level, 'f')
        if not info then
            break
        end
        table.insert(stack, 1, info.func)
        level = level + 1
    end
    debug_profile_state = {stack = stack, times = {}, labels = {}, previous_time = os.clock()}
    debug.sethook(debug_profile_hook, 'cr')
end

function ugui.internal.finish_debug_profile()
    local state = debug_profile_state
    if not state then
        return
    end
    if debug.gethook() == debug_profile_hook then
        debug.sethook()
    end
    debug_profile_state = nil

    local now = os.clock()
    local previous = ugui.internal.debug_profile_updated_at
    local smoothing = previous and (1 - math.exp(-math.max(0, now - previous)
        / debug_timing_smoothing_seconds)) or 1
    ugui.internal.debug_profile_updated_at = now
    local averages = ugui.internal.debug_profile_averages or {}
    local entries = {}
    for func, entry in pairs(averages) do
        entry.time = entry.time + ((state.times[func] or 0) - entry.time) * smoothing
        if entry.time < 0.0000001 then
            averages[func] = nil
        end
    end
    for func, duration in pairs(state.times) do
        if not averages[func] and state.labels[func] then
            averages[func] = {label = state.labels[func], time = duration * smoothing}
        end
    end
    for _, entry in pairs(averages) do
        entries[#entries + 1] = entry
    end
    table.sort(entries, function(a, b)
        if a.time == b.time then
            return a.label < b.label
        end
        return a.time > b.time
    end)
    ugui.internal.debug_profile_averages = averages
    ugui.internal.debug_profile_entries = entries
end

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
---@param environment Environment The environment for the current frame.
---@return number scale The scale to use for the current frame.
function ugui.internal.update_debug_scale(environment)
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
function ugui.internal.get_debug_overlay_layout()
    local window_size = ugui.internal.environment.window_size or {x = math.maxinteger, y = math.maxinteger}
    local debug_font_size = 12 + 2
    local available_width = math.max(1, window_size.x - 16)
    local desired_radius = math.max(1, math.min(48, (available_width - 40) / 2))
    local panel_width = math.min(available_width, math.max(256, desired_radius * 2 + 40))
    local radius = math.max(1, math.min(48, (panel_width - 40) / 2))
    local panel_y = 8
    local panel_x = math.max(0, window_size.x - panel_width - 8)
    local profile_top = 90 + debug_font_size * 2 + radius * 2 + 16
    local panel_height = ugui.DEBUG_PROFILE and (profile_top + 11 * 18 + 12)
        or (debug_font_size * 2 + radius * 2 + 106)
    return {
        panel_x = panel_x,
        panel_y = panel_y,
        panel_width = panel_width,
        panel_height = panel_height,
        profile_top = panel_y + profile_top,
        collapsed_height = 30,
        chart_center_x = panel_x + panel_width / 2,
        chart_top = panel_y + 90,
        chart_radius = radius,
    }
end

---Places the debug panel and its real scene controls.
function ugui.internal.add_debug_overlay_controls()
    if not ugui.DEBUG then
        return
    end

    if not ugui.internal.debug_overlay_control_uids then
        ugui.internal.debug_overlay_control_uids = debug_uid_provider.allocate_once('DebugOverlay', function(enum_next)
            local panel = enum_next(ugui.panel_uids())
            local title = enum_next(ugui.label_uids())
            local frame = enum_next(ugui.label_uids())
            local scale = enum_next(ugui.label_uids())
            local profile_button = enum_next(ugui.button_uids())
            local grouping_button = enum_next(ugui.button_uids())
            local button = enum_next(ugui.button_uids())
            return {
                panel = panel,
                title = title,
                frame = frame,
                scale = scale,
                profile_button = profile_button,
                profile_button_label = profile_button + 1,
                grouping_button = grouping_button,
                grouping_button_label = grouping_button + 1,
                button = button,
                button_label = button + 1,
            }
        end)
    end

    local uids = assert(ugui.internal.debug_overlay_control_uids)
    local layout = ugui.internal.get_debug_overlay_layout()
    local collapsed = ugui.internal.debug_panel_collapsed
    ugui.panel({
        uid = uids.panel,
        x = layout.panel_x,
        y = layout.panel_y,
        w = layout.panel_width,
        h = collapsed and layout.collapsed_height or layout.panel_height,
        fill = '#F5F7FA',
        stroke = '#526273',
        stroke_style = {width = 1},
        border_radius = {x = 6, y = 6},

        plaintext = false,
        hittestable = true,
        z_index = math.maxinteger,
    }, function()
        ugui.label({
            uid = uids.title,
            x = 10,
            y = 2,
            w = layout.panel_width - 54,
            h = 26,
            text = 'Control timings',
            text_color = {r = 38, g = 48, b = 60, a = 255},
            font_size = 12 + 2,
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
            local scale_text = string.format('Scale: %.0f%% | Ctrl+Up/Down', ugui.internal.scale * 100)
            local function add_status_label(uid, text, y)
                ugui.label({
                    uid = uid,
                    x = 12,
                    y = y,
                    w = layout.panel_width - 24,
                    h = 18,
                    text = text,
                    text_color = {r = 62, g = 72, b = 84, a = 255},
                    font_size = 12,
                    align_x = ugui.alignment.start,
                    align_y = ugui.alignment.center,
                    plaintext = true,
                    z_index = 1,
                })
            end
            add_status_label(uids.frame, frame_text, 30)
            add_status_label(uids.scale, scale_text, 48)

            if ugui.button({
                    uid = uids.profile_button,
                    x = 12, y = 68, w = layout.panel_width - 24, h = 18,
                    text = ugui.DEBUG_PROFILE and 'Function profiler: ON' or 'Function profiler: OFF',
                    tooltip = 'Toggle debug-hook profiling (adds overhead)',
                    z_index = 2,
                }) then
                ugui.DEBUG_PROFILE = not ugui.DEBUG_PROFILE
            end

            local timing_view = ugui.internal.debug_timing_view
            if timing_view == 'Logic' or timing_view == 'Rendering' then
                if ugui.button({
                        uid = uids.grouping_button,
                        x = layout.panel_width - 72, y = 90, w = 58, h = 14,
                        text = ugui.internal.debug_control_time_group_by_type and 'Type' or 'UID',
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
                x = layout.panel_width - 36, y = 3, w = 30, h = 24,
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
function ugui.internal.record_debug_end_frame_time(section, duration)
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
function ugui.internal.update_debug_frame_time(current_time)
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
---@param uid UID The control's UID.
---@param start_time number The os.clock time before execution began.
function ugui.internal.record_control_execution_time(uid, start_time)
    if not ugui.DEBUG then
        return
    end

    ugui.internal.control_execution_times[uid] =
        (ugui.internal.control_execution_times[uid] or 0) + os.clock() - start_time
end

---Records time spent drawing a control.
---@param uid UID The control's UID.
---@param start_time number The os.clock time before drawing began.
function ugui.internal.record_control_draw_time(uid, start_time)
    if not ugui.DEBUG then
        return
    end

    ugui.internal.control_draw_times[uid] =
        (ugui.internal.control_draw_times[uid] or 0) + os.clock() - start_time
end

---Draws debug markers for a control's input state.
---@param control UguiControl The control to mark.
function ugui.internal.draw_debug_control_state(control)
    if not ugui.DEBUG then
        return
    end

    local p = ugui.internal.painter
    local data = ugui.internal.control_data[control.uid]
    local render_rect = data.render_rect
    if ugui.internal.keyboard_captured_control == control.uid then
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
    if ugui.internal.mouse_captured_control == control.uid then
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
function ugui.internal.draw_debug_overlay()
    if not ugui.DEBUG then
        return
    end

    local p = ugui.internal.painter
    local debug_font_size = 12 + 2
    local layout = ugui.internal.get_debug_overlay_layout()

    if ugui.internal.debug_panel_collapsed then
        return
    end

    local debug_uids = ugui.internal.debug_overlay_control_uids
    local control_entries = {}
    ugui.internal.foreach_scene_node(function(node)
        local uid = node.control.uid
        local is_debug_control = debug_uids and
            (uid == debug_uids.panel or uid == debug_uids.title or uid == debug_uids.frame
                or uid == debug_uids.scale or uid == debug_uids.profile_button
                or uid == debug_uids.profile_button_label or uid == debug_uids.grouping_button
                or uid == debug_uids.grouping_button_label or uid == debug_uids.button
                or uid == debug_uids.button_label)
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
            family = 'MS Shell Dlg 2',
            size = debug_font_size,
            align_x = align_x or 'center',
            align_y = align_y or 'top',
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
                return (a.uid or 0) < (b.uid or 0)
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
            if entry.uid then
                color_index = (entry.uid % #palette) + 1
            else
                local type_hash = 0
                for i = 1, #entry.type do
                    type_hash = (type_hash + string.byte(entry.type, i)) % #palette
                end
                color_index = type_hash + 1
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

    local profile_tooltip
    if ugui.DEBUG_PROFILE then
        local list_y = layout.profile_top
        local function draw_profile_line(text, row)
            draw_debug_text(text, {
                x = layout.panel_x + 12,
                y = list_y + row * 18,
                width = layout.panel_width - 24,
                height = 18,
            }, 'left', 'top', '#3E4854')
        end
        draw_profile_line('Top 10 self time (ms/frame)', 0)
        local entries = ugui.internal.debug_profile_entries or {}
        if ugui.internal.debug_profile_status then
            draw_profile_line(ugui.internal.debug_profile_status, 1)
        elseif #entries == 0 then
            draw_profile_line('Waiting for samples', 1)
        else
            for i = 1, math.min(10, #entries) do
                local entry = entries[i]
                local prefix = string.format('%2d. %.3f  ', i, entry.time * 1000)
                local label = entry.label
                local style = {family = 'MS Shell Dlg 2', size = debug_font_size}
                local available_width = layout.panel_width - 24
                if painter.measure_text(prefix .. label, style).w > available_width then
                    local low, high = 0, #label
                    while low < high do
                        local middle = math.ceil((low + high) / 2)
                        if painter.measure_text(prefix .. label:sub(1, middle) .. '...', style).w
                            <= available_width then
                            low = middle
                        else
                            high = middle - 1
                        end
                    end
                    label = label:sub(1, low) .. '...'
                end
                draw_profile_line(prefix .. label, i)
                if mouse_position.x >= layout.panel_x + 12
                    and mouse_position.x <= layout.panel_x + layout.panel_width - 12
                    and mouse_position.y >= list_y + i * 18
                    and mouse_position.y < list_y + (i + 1) * 18 then
                    profile_tooltip = string.format('%s\nSelf time: %.3f ms/frame', entry.label, entry.time * 1000)
                end
            end
        end
    end

    local tooltip_text = profile_tooltip
    if hovered_slice then
        local hovered_time = hovered_slice[hovered_metric_key]
        local hovered_share = 0
        for i = 1, #chart_entries do
            hovered_share = hovered_share + chart_entries[i][hovered_metric_key]
        end
        local percentage = hovered_share > 0 and hovered_time / hovered_share * 100 or 0
        if view then
            local control_label
            if group_by_type then
                control_label = string.format('%s (%d controls)', hovered_slice.type, hovered_slice.control_count)
            else
                control_label = string.format('%s (%d)', hovered_slice.type, hovered_slice.uid)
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
    end
    if tooltip_text then
        local tooltip_width = 260
        local tooltip_height = debug_font_size * 5 + 20
        if profile_tooltip then
            local style = {family = 'MS Shell Dlg 2', size = debug_font_size}
            tooltip_width = math.min(math.max(260, painter.measure_text(tooltip_text, style).w + 16),
                math.max(1, window_width - 8))
            local lines = {}
            for text_line in tooltip_text:gmatch('[^\n]+') do
                local line = text_line
                while #line > 0 do
                    local low, high = 1, #line
                    while low < high do
                        local middle = math.ceil((low + high) / 2)
                        if painter.measure_text(line:sub(1, middle), style).w <= tooltip_width - 16 then
                            low = middle
                        else
                            high = middle - 1
                        end
                    end
                    lines[#lines + 1] = line:sub(1, low)
                    line = line:sub(low + 1)
                end
            end
            tooltip_text = table.concat(lines, '\n')
            tooltip_height = #lines * (debug_font_size + 2) + 16
        end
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
