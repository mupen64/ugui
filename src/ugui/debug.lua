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
    if current and not state.paused then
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

function ugui.internal.pause_debug_profile(paused)
    if debug_profile_state then
        debug_profile_state.paused = paused
    end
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

    local function enum_next()
        local current = uid_enumerator
        uid_enumerator = uid_enumerator + 1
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

local debug_palette = {
    '#4E79A7', '#F28E2B', '#E15759', '#76B7B2', '#59A14F',
    '#EDC949', '#AF7AA1', '#FF9DA7', '#9C755F', '#BAB0AC',
}

local function debug_chart_entries()
    local entries, grouped = {}, {}
    local logic_total = 0
    local view = ugui.internal.debug_timing_view
    local metric = view == 'Logic' and 'execution_time'
        or view == 'Measure' and 'measure_time' or 'draw_time'
    local debug_uids = ugui.internal.debug_overlay_control_uids
    ugui.internal.foreach_scene_node(function(node)
        local ancestor = node
        while debug_uids and ancestor and ancestor ~= ugui.internal.scene_root do
            local uid = ancestor.control._uid
            if uid == debug_uids.panel or uid == debug_uids.keyboard_marker or uid == debug_uids.mouse_marker then
                return
            end
            ancestor = ancestor.parent
        end
        local uid = node.control._uid
        local timing = ugui.internal.average_debug_control_times[uid] or {}
        logic_total = logic_total + (timing.execution_time or 0)
        if not view then return end
        local group_by_type = ugui.internal.debug_control_time_group_by_type
        local key = group_by_type and node.type or uid
        local entry = grouped[key]
        if not entry then
            entry = {
                uid = not group_by_type and uid or nil,
                type = node.type,
                control_count = 0,
                time = 0,
            }
            grouped[key] = entry
            entries[#entries + 1] = entry
        end
        entry.control_count = entry.control_count + 1
        entry.time = entry.time + (timing[metric] or 0)
    end)
    if not view then
        for section, duration in pairs(ugui.internal.average_debug_end_frame_times) do
            entries[#entries + 1] = {type = section, time = duration}
        end
        entries[#entries + 1] = {type = 'Logic', time = logic_total}
    end
    table.sort(entries, function(a, b)
        if a.type == b.type then return tostring(a.uid or '') < tostring(b.uid or '') end
        return a.type < b.type
    end)
    local total = 0
    for _, entry in ipairs(entries) do total = total + entry.time end
    return entries, total
end

local function debug_chart_slice(entries, total, rectangle, position)
    if not rectangle or total <= 0 then return end
    local dx, dy = position.x - rectangle.width / 2, position.y - rectangle.height / 2
    local radius = math.min(48, rectangle.width / 2, rectangle.height / 2)
    if dx * dx + dy * dy > radius * radius then return end
    local angle = (math.atan2(dy, dx) + math.pi / 2) % (2 * math.pi)
    local elapsed = 0
    for _, entry in ipairs(entries) do
        elapsed = elapsed + entry.time / total * 2 * math.pi
        if angle < elapsed then return entry end
    end
end

local function debug_draw_chart(control, data)
    local p = painter.current()
    local rectangle = data.render_rect
    local radius = math.min(48, rectangle.width / 2, rectangle.height / 2)
    local cx, cy = rectangle.x + rectangle.width / 2, rectangle.y + rectangle.height / 2
    local mouse = ugui.internal.environment.mouse_position
    data.debug_hovered = debug_chart_slice(control.debug_entries, control.debug_total, rectangle,
        {x = mouse.x - rectangle.x, y = mouse.y - rectangle.y})
    local angle = -math.pi / 2
    if control.debug_total <= 0 then
        p:begin_path()
        p:arc(cx, cy, radius, 0, 2 * math.pi)
        p:fill(ugui.internal.color_source_to_painter_color('#D8DDE3'))
    end
    for _, entry in ipairs(control.debug_entries) do
        if entry.time > 0 then
            local finish = angle + entry.time / control.debug_total * 2 * math.pi
            local hash = 0
            local color_key = tostring(entry.uid or entry.type)
            for i = 1, #color_key do hash = (hash * 31 + color_key:byte(i)) % #debug_palette end
            local color = ugui.color_source_to_rgbaf(debug_palette[hash % #debug_palette + 1])
            if data.debug_hovered == entry then
                color.r = color.r + (1 - color.r) * 0.4
                color.g = color.g + (1 - color.g) * 0.4
                color.b = color.b + (1 - color.b) * 0.4
            end
            p:begin_path()
            p:move_to(cx, cy)
            p:line_to(cx + radius * math.cos(angle), cy + radius * math.sin(angle))
            p:arc(cx, cy, radius, angle, finish)
            p:close_path()
            p:fill(ugui.internal.rgbaf_to_painter_color(color))
            angle = finish
        end
    end
    p:begin_path()
    p:arc(cx, cy, radius, 0, 2 * math.pi)
    p:stroke(ugui.internal.color_source_to_painter_color('#526273'), {width = 1})
end

local function debug_chart_hover(e)
    local control, data = e.current, e.current_data

    data.debug_hovered = debug_chart_slice(control.debug_entries, control.debug_total,
        data.render_rect, e.position)
end

local function debug_draw_capture_marker(control)
    local target = ugui.internal[control.debug_capture]
    local data = target and ugui.internal.control_data[target]
    local rectangle = data and data.render_rect
    if not rectangle then return end
    local gap = control.debug_gap
    local p = painter.current()
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect({
        x = rectangle.x - gap,
        y = rectangle.y - gap,
        width = rectangle.width + gap * 2,
        height = rectangle.height + gap * 2,
    }))
    p:stroke(ugui.internal.color_source_to_painter_color(control.debug_color), {width = 2})
end

function ugui.internal.add_debug_overlay_controls()
    if not ugui.DEBUG then return end
    local uids = debug_uid_provider.allocate_once('DebugOverlay', function(enum_next)
        local result = {}
        for _, name in ipairs({'panel', 'header', 'chart_header', 'chart', 'keyboard_marker', 'mouse_marker'}) do
            result[name] = enum_next()
        end
        for _, name in ipairs({'title', 'frame', 'scale', 'chart_title', 'total', 'profile_title', 'status'}) do
            result[name] = enum_next()
        end
        for _, name in ipairs({'collapse', 'profile', 'validation', 'back', 'group'}) do
            result[name] = enum_next()
        end
        result.rows = {}
        for i = 1, 10 do result.rows[i] = enum_next() end
        return result
    end)
    ugui.internal.debug_overlay_control_uids = uids
    local entries, total = debug_chart_entries()
    local view = ugui.internal.debug_timing_view
    local collapsed = ugui.internal.debug_panel_collapsed
    local window = ugui.internal.environment.window_size or {x = 640, y = 480}
    local width = math.max(1, math.min(360, window.x - 16))
    local function label(uid, text, tooltip)
        ugui.label({
            uid = uid,
            layout = ugui.flex():shrink(0),
            w = ugui.pct(1),
            text = text,
            clip = true,
            align_x = ugui.alignment.start,
            tooltip = tooltip,
            hittestable = tooltip ~= nil,
        })
    end
    ugui.portal({}, function()
        ugui.panel({
            uid = uids.panel,
            x = math.max(0, window.x - width - 8),
            y = 8,
            w = math.max(1, width - 20),
            p = 10,
            layout = ugui.flex():direction('column'):gap(6):align_items('start'),
            fill = '#F5F7FA',
            stroke = '#526273',
            border_radius = {x = 6, y = 6},
            text_color = '#3E4854',
            plaintext = true,
            hittestable = true,
            z_index = math.maxinteger,
        }, function()
            ugui.panel({
                uid = uids.header,
                w = ugui.pct(1),
                layout = ugui.flex():gap(6):align_items('start'):shrink(0),
            }, function()
                ugui.label({
                    uid = uids.title,
                    w = math.max(1, width - 56),
                    layout = ugui.flex():shrink(0),
                    text = 'Control timings',
                    clip = true,
                })
                if ugui.button({uid = uids.collapse, w = 30, h = 24, layout = ugui.flex():shrink(0),
                        text = collapsed and '+' or '-',
                        tooltip = collapsed and 'Maximize control timings' or 'Minimize control timings'}) then
                    ugui.internal.debug_panel_collapsed = not collapsed
                end
            end)
            if collapsed then return end
            local average = ugui.internal.average_frame_time
            label(uids.frame, #ugui.internal.frame_times == 0 and 'Frame: waiting for samples'
                or string.format('Frame: %.2f ms | %.1f FPS', average * 1000, average > 0 and 1 / average or 0))
            label(uids.scale, string.format('Scale: %.0f%% | Ctrl+Up/Down', ugui.internal.scale * 100))
            if ugui.button({uid = uids.profile, w = ugui.pct(1), h = 24, layout = ugui.flex():shrink(0),
                    text = ugui.DEBUG_PROFILE and 'Function profiler: ON' or 'Function profiler: OFF',
                    tooltip = 'Toggle debug-hook profiling (adds overhead)'}) then
                ugui.DEBUG_PROFILE = not ugui.DEBUG_PROFILE
            end
            ugui.VALIDATION = ugui.checkbox({
                uid = uids.validation,
                w = ugui.pct(1),
                h = 24,
                layout = ugui.flex():shrink(0),
                checked = ugui.VALIDATION,
                text = 'Validation',
                tooltip = 'Toggle runtime validation',
                plaintext = false,
            })
            ugui.panel({
                uid = uids.chart_header,
                w = ugui.pct(1),
                layout = ugui.flex():gap(6):align_items('start'):shrink(0),
            }, function()
                if view then
                    if ugui.button({uid = uids.back, w = math.max(1, width - 86), h = 24,
                            layout = ugui.flex():shrink(0),
                            text = '< internals / ' .. string.lower(view)}) then
                        ugui.internal.debug_timing_view = nil
                    end
                    if ugui.button({uid = uids.group, w = 60, h = 24, layout = ugui.flex():shrink(0),
                            text = ugui.internal.debug_control_time_group_by_type and 'Type' or 'UID',
                            tooltip = 'Toggle grouping (Ctrl+G)'}) then
                        ugui.internal.debug_control_time_group_by_type =
                            not ugui.internal.debug_control_time_group_by_type
                    end
                else
                    label(uids.chart_title, 'internals')
                end
            end)
            label(uids.total, total > 0 and string.format('%.2f ms', total * 1000) or 'No timing data')
            local chart_uid = ugui.internal.child_uid(ugui.internal.current_parent.control, uids.chart)
            local data = ugui.internal.control_data[chart_uid]
            local rectangle = data and data.render_rect
            local mouse = ugui.internal.environment.mouse_position
            local hovered = rectangle and debug_chart_slice(entries, total, rectangle,
                {x = mouse.x - rectangle.x, y = mouse.y - rectangle.y})
            if data then data.debug_hovered = hovered end
            local tooltip
            if hovered then
                local name = hovered.type
                if view then
                    name = hovered.uid and string.format('%s (%s)', name, tostring(hovered.uid))
                        or string.format('%s (%d controls)', name, hovered.control_count)
                end
                tooltip = string.format('%s: %.3f ms\n%.1f%% of total', name,
                    hovered.time * 1000, hovered.time / total * 100)
                if not view and (hovered.type == 'Logic' or hovered.type == 'Rendering' or hovered.type == 'Measure') then
                    tooltip = tooltip .. '\nClick to inspect controls'
                end
            end
            ugui.panel({
                uid = uids.chart,
                layout = ugui.flex():shrink(0),
                w = ugui.pct(1),
                h = 96,
                debug_entries = entries,
                debug_total = total,
                draw = debug_draw_chart,
                hittestable = true,
                tooltip = tooltip,
                onmouseenter = debug_chart_hover,
                onmousemove = debug_chart_hover,
                onmouseleave = function(e)
                    e.current_data.debug_hovered = nil
                end,
                onclick = function(e)
                    local entry = debug_chart_slice(entries, total, e.current_data.render_rect, e.position)
                    if e.button == 0 and not view and entry
                        and (entry.type == 'Logic' or entry.type == 'Rendering' or entry.type == 'Measure') then
                        ugui.internal.debug_timing_view = entry.type
                    end
                end,
            })
            if not ugui.DEBUG_PROFILE then return end
            label(uids.profile_title, 'Top 10 self time (ms/frame)')
            local profile = ugui.internal.debug_profile_entries or {}
            if ugui.internal.debug_profile_status or #profile == 0 then
                label(uids.status, ugui.internal.debug_profile_status or 'Waiting for samples')
            else
                for i = 1, math.min(10, #profile) do
                    local entry = profile[i]
                    label(uids.rows[i], string.format('%2d. %.3f  %s', i, entry.time * 1000, entry.label),
                        string.format('%s\nSelf time: %.3f ms/frame', entry.label, entry.time * 1000))
                end
            end
        end)
        for _, marker in ipairs({
            {uid = uids.keyboard_marker, capture = 'focused_control', gap = 4, color = '#000000'},
            {uid = uids.mouse_marker, capture = 'mouse_captured_control', gap = 8, color = '#FF0000'},
        }) do
            ugui.panel({
                uid = marker.uid,
                w = 0,
                h = 0,
                debug_capture = marker.capture,
                debug_gap = marker.gap,
                debug_color = marker.color,
                draw = debug_draw_capture_marker,
                hittestable = false,
                z_index = math.maxinteger,
            })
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
                measure_time = (previous_timing.measure_time or 0)
                    + (timing.measure_time - (previous_timing.measure_time or 0)) * alpha,
            }
        else
            smoothed[uid] = timing
        end
    end
    for uid, previous_timing in pairs(previous) do
        if current[uid] == nil then
            local execution_time = previous_timing.execution_time * (1 - alpha)
            local draw_time = previous_timing.draw_time * (1 - alpha)
            local measure_time = (previous_timing.measure_time or 0) * (1 - alpha)
            if execution_time > 1e-12 or draw_time > 1e-12 or measure_time > 1e-12 then
                smoothed[uid] = {execution_time = execution_time, draw_time = draw_time, measure_time = measure_time}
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
            control_sample[uid] = {execution_time = duration, draw_time = 0, measure_time = 0}
        end
        for uid, duration in pairs(ugui.internal.control_draw_times) do
            local control = control_sample[uid]
            if not control then
                control = {execution_time = 0, draw_time = 0, measure_time = 0}
                control_sample[uid] = control
            end
            control.draw_time = duration
        end
        for uid, duration in pairs(ugui.internal.control_measure_times) do
            local control = control_sample[uid]
            if not control then
                control = {execution_time = 0, draw_time = 0, measure_time = 0}
                control_sample[uid] = control
            end
            control.measure_time = duration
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
                    total = {execution_time = 0, draw_time = 0, measure_time = 0}
                    control_totals[uid] = total
                end
                total.execution_time = total.execution_time + control.execution_time
                total.draw_time = total.draw_time + control.draw_time
                total.measure_time = total.measure_time + (control.measure_time or 0)
            end
        end
        local control_sample_count = #ugui.internal.debug_control_time_samples
        local control_averages = {}
        if control_sample_count > 0 then
            for uid, control in pairs(control_totals) do
                control_averages[uid] = {
                    execution_time = control.execution_time / control_sample_count,
                    draw_time = control.draw_time / control_sample_count,
                    measure_time = control.measure_time / control_sample_count,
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
---@param uid _UguiInternalResolvedUID The control's resolved UID.
---@param start_time number The os.clock time before execution began.
function ugui.internal.record_control_execution_time(uid, start_time)
    if not ugui.DEBUG then
        return
    end

    ugui.internal.control_execution_times[uid] =
        (ugui.internal.control_execution_times[uid] or 0) + os.clock() - start_time
end

---Records the full measure-pass work for a control, excluding traversal of its children.
---@param uid _UguiInternalResolvedUID The control's resolved UID.
---@param start_time number The os.clock time before measuring began.
function ugui.internal.record_control_measure_time(uid, start_time)
    if not ugui.DEBUG then return end
    ugui.internal.control_measure_times[uid] =
        (ugui.internal.control_measure_times[uid] or 0) + os.clock() - start_time
end

---Records time spent drawing a control.
---@param uid _UguiInternalResolvedUID The control's resolved UID.
---@param start_time number The os.clock time before drawing began.
function ugui.internal.record_control_draw_time(uid, start_time)
    if not ugui.DEBUG then
        return
    end

    ugui.internal.control_draw_times[uid] =
        (ugui.internal.control_draw_times[uid] or 0) + os.clock() - start_time
end
