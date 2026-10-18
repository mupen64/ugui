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
        uid = 100, x = 20, y = 20, w = 240, h = 160,
        items = {'One', 'Two', 'Three'}, selected_index = selected,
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

os.exit(suite.run(arg and arg[1]) and 0 or 1)
