--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('tabcontrol')
local case = suite.case

local function tabs(ugui, selected, overrides, fn)
    local props = {
        uid = 100,
        x = 20,
        y = 20,
        w = 240,
        h = 160,
        items = {'One', 'Two', 'Three'},
        selected_index = selected,
        tabcontrol_rail_size = 20,
    }
    for key, value in pairs(overrides or {}) do props[key] = value end
    return ugui.tabcontrol(props, fn)
end

local function fixture(t, overrides, fn, initial)
    local selected = initial or 1
    return function(input)
        return t:frame(input, function(ugui)
            local result, meta = tabs(ugui, selected, overrides, fn and function()
                fn(ugui, selected)
            end)
            selected = result.selected_index
            return selected, meta
        end)
    end
end

case('selects different headers and retains the returned index across frames', function(t)
    local frame = fixture(t)
    t:equal(frame(), 1)
    for _, target in ipairs({{60, 2}, {100, 3}, {30, 1}, {100, 3}}) do
        frame({mouse_events = t:click(target[1], 30)})
        t:equal(frame(), target[2])
        t:equal(frame(), target[2])
        t:equal(frame(), target[2])
    end
end)

case('reselecting the active header never clears selection or signals a change', function(t)
    local frame = fixture(t, nil, nil, 2)
    t:equal(frame(), 2)
    for _ = 1, 3 do
        local selected, meta = frame({mouse_events = t:click(60, 30)})
        t:equal(selected, 2)
        t:equal(meta.signal_change, t.ugui.signal_change_states.none)
        for _ = 1, 3 do
            selected, meta = frame()
            t:equal(selected, 2)
            t:equal(meta.signal_change, t.ugui.signal_change_states.none)
        end
    end
end)

case('reports selection change metadata and settles after state feedback', function(t)
    local frame = fixture(t)
    frame()
    frame({mouse_events = t:click(60, 30)})
    local selected, meta = frame()
    t:equal(selected, 2)
    t:equal(meta.signal_change, t.ugui.signal_change_states.started)
    selected, meta = frame()
    t:equal(selected, 2)
    t:equal(meta.signal_change, t.ugui.signal_change_states.ongoing)
    selected, meta = frame()
    t:equal(selected, 2)
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    selected, meta = frame()
    t:equal(selected, 2)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
end)

case('keeps the current tab while another header is held and selects on release', function(t)
    local frame = fixture(t)
    frame()
    t:equal(frame({mouse_events = {t:down(100, 30)}}), 1)
    t:equal(frame(), 1)
    t:equal(frame(), 1)
    t:equal(frame({mouse_events = {t:up(100, 30)}}), 1)
    t:equal(frame(), 3)
    t:equal(frame(), 3)
end)

case('places interactive callback content for the selected tab below the headers', function(t)
    local calls, seen, activated = 0, {}, {}
    local frame = fixture(t, nil, function(ugui, selected)
        calls = calls + 1
        seen[#seen + 1] = selected
        if ugui.button({uid = 1000, x = 0, y = 0, w = 100, h = 24,
                text = 'Content ' .. selected}) then
            activated[#activated + 1] = selected
        end
    end)
    frame()
    t:equal(calls, 1)
    frame({mouse_events = t:click(60, 30)})
    t:equal(frame(), 2)
    frame()
    t:equal(seen[#seen], 2)
    t:equal(#activated, 0, 'header click must not activate content')
    frame({mouse_events = t:click(30, 50)})
    t:equal(frame(), 2)
    t:equal(#activated, 1)
    t:equal(activated[1], 2)
    frame()
    t:equal(#activated, 1)
    t:equal(calls, 7, 'content callback must run once per placement')
end)

case('header gaps do not select a tab and the following header remains clickable', function(t)
    local frame = fixture(t, {tabcontrol_gap_x = 12})
    frame()
    frame({mouse_events = t:click(57, 30)})
    t:equal(frame(), 1)
    frame({mouse_events = t:click(75, 30)})
    t:equal(frame(), 2)
    frame()
    frame({mouse_events = t:click(100, 30)})
    t:equal(frame(), 2)
    frame({mouse_events = t:click(120, 30)})
    t:equal(frame(), 3)
end)

case('wraps overflowing headers and moves interactive content below the last row', function(t)
    local activations = 0
    local frame = fixture(t, {w = 70, tabcontrol_gap_y = 6}, function(ugui)
        if ugui.button({uid = 1000, x = 0, y = 0, w = 60, h = 20, text = 'Body'}) then
            activations = activations + 1
        end
    end)
    frame()
    frame({mouse_events = t:click(30, 56)})
    t:equal(frame(), 3)
    t:equal(activations, 0, 'wrapped header must not overlap content')
    frame()
    frame({mouse_events = t:click(30, 82)})
    t:equal(frame(), 3)
    t:equal(activations, 1)
    frame()
    frame({mouse_events = t:click(60, 30)})
    t:equal(frame(), 2)
    t:equal(activations, 1)
end)

local function rect(t, uid, x, y, w, h)
    local actual = assert(t.ugui.internal.control_data[uid].render_rect)
    for key, expected in pairs({x = x, y = y, width = w, height = h}) do
        assert(math.abs(actual[key] - expected) < 1e-6,
            ('uid %d %s: expected %g, got %g'):format(uid, key, expected, actual[key]))
    end
end

local function layout_tabs(u, overrides, fn)
    local props = {
        items = {'AA', 'BB', 'CCC'},
        font_size = 10,
        w = 48,
        tabcontrol_gap_x = 4,
        tabcontrol_gap_y = 6
    }
    for key, value in pairs(overrides or {}) do props[key] = value end
    return tabs(u, 1, props, fn)
end

local function layout_uids(u, count)
    local first = 100 + u.internal.base_uids_per_control() + 1
    return first, first + count * u.toggle_button_uids()
end

case('wraps on the first frame with exact header gaps and remaining content height', function(t)
    t:frame(function(u) layout_tabs(u) end)
    local first, content = layout_uids(t.ugui, 3)
    local stride = t.ugui.toggle_button_uids()
    rect(t, first, 20, 20, 22, 20)
    rect(t, first + stride, 46, 20, 22, 20)
    rect(t, first + 2 * stride, 20, 46, 28, 20)
    rect(t, content, 20, 66, 48, 114)
end)

case('updates wrapping immediately when width shrinks and grows', function(t)
    local first, content = layout_uids(t.ugui, 3)
    for _, spec in ipairs({{100, 40, 140}, {48, 66, 114}, {30, 92, 88}, {100, 40, 140}}) do
        t:frame(function(u) layout_tabs(u, {w = spec[1]}) end)
        rect(t, first, 20, 20, 22, 20)
        rect(t, content, 20, spec[2], spec[1], spec[3])
        local wrapped = spec[1] < 100
        rect(t, first + 2 * t.ugui.toggle_button_uids(),
            wrapped and 20 or 72, wrapped and spec[2] - 20 or 20, 28, 20)
    end
end)

for _, sizing in ipairs({'percentage', 'flex assigned'}) do
    case('wraps using the current ' .. sizing .. ' width on first frame and resize', function(t)
        local u = t.ugui
        local first, content = layout_uids(u, 3)
        for _, width in ipairs({48, 100, 30, 100}) do
            t:frame(function()
                u.panel({
                    uid = 2000,
                    x = 10,
                    y = 12,
                    w = width * 2,
                    h = 160,
                    layout = sizing == 'flex assigned' and u.flex() or nil
                }, function()
                    if sizing == 'flex assigned' then
                        u.panel({
                            uid = 3000,
                            w = width,
                            h = 160,
                            layout = u.flex():shrink(0)
                        })
                    end
                    layout_tabs(u, {
                        x = 0,
                        y = 0,
                        w = sizing == 'percentage' and u.pct(0.5) or u.px(0),
                        layout = sizing == 'flex assigned' and u.flex():grow(1):shrink(0) or nil
                    })
                end)
            end)
            local x = sizing == 'percentage' and 10 or 10 + width
            local rail = width == 100 and 20 or width == 48 and 46 or 72
            rect(t, 100, x, 12, width, 160)
            rect(t, first, x, 12, 22, 20)
            rect(t, first + 2 * u.toggle_button_uids(),
                width == 100 and x + 52 or x, 12 + rail - 20, 28, 20)
            rect(t, content, x, 12 + rail, width, 160 - rail)
        end
    end)
end

case('keeps callback children in non-flex absolute content coordinates', function(t)
    local calls = 0
    t:frame(function(u)
        layout_tabs(u, nil, function()
            calls = calls + 1
            u.panel({uid = 1000, x = 7, y = 9, w = 12, h = 13})
            u.panel({
                uid = 2000,
                x = 3,
                y = 4,
                w = u.pct(1) - u.px(3),
                h = u.pct(1) - u.px(4)
            })
        end)
    end)
    t:equal(calls, 1)
    rect(t, 1000, 27, 75, 12, 13)
    rect(t, 2000, 23, 70, 45, 110)
end)

case('retains rich text width plus ten and never shrinks an oversized header', function(t)
    t:frame(function(u)
        layout_tabs(u, {
            items = {'A[icon:checkmark]B', 'C'},
            plaintext = false,
            icon_size = 20,
            w = 30,
            tabcontrol_rail_size = 24
        })
    end)
    local first, content = layout_uids(t.ugui, 2)
    rect(t, first, 20, 20, 42, 24)
    rect(t, first + t.ugui.toggle_button_uids(), 20, 50, 16, 24)
    rect(t, content, 20, 74, 30, 106)
end)

case('auto height includes callback content below the wrapped headers', function(t)
    t:frame(function(u)
        layout_tabs(u, {h = u.auto()}, function()
            u.panel({uid = 1000, w = 30, h = 60})
        end)
    end)
    local _, content = layout_uids(t.ugui, 3)
    rect(t, 100, 20, 20, 48, 106)
    rect(t, content, 20, 66, 48, 60)
    rect(t, 1000, 20, 66, 30, 60)
end)

case('preserves one rail height with no headers', function(t)
    t:frame(function(u)
        layout_tabs(u, {items = {}, tabcontrol_rail_size = 24})
    end)
    local _, content = layout_uids(t.ugui, 0)
    rect(t, content, 20, 44, 48, 136)
end)

for _, count in ipairs({0, 1, 3}) do
    case('preserves UIDs and appends three panel reservations with ' .. count .. ' headers', function(t)
        local u = t.ugui
        local items = {}
        for i = 1, count do items[i] = 'Tab ' .. i end
        t:frame(function() layout_tabs(u, {items = items}) end)
        local first, content = layout_uids(u, count)
        for i = 1, count do
            local uid = first + (i - 1) * u.toggle_button_uids()
            t:equal(u.internal.control_types[uid].type, 'toggle_button')
            t:equal(u.internal.control_data[uid].primary, i == 1)
        end
        t:equal(u.internal.control_types[content].type, 'panel', 'content UID must follow the headers')
        local appended = content + u.panel_uids()
        for i = 0, 2 do
            t:equal(u.internal.control_types[appended + i * u.panel_uids()].type, 'panel',
                'missing appended panel')
        end
        t:equal(u.tabcontrol_uids(count), appended - 100 + 3 * u.panel_uids())
    end)
end

os.exit(suite.run(arg and arg[1]) and 0 or 1)
