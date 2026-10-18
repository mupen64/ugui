--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('trackbar')
local case = suite.case

local function trackbar(t, overrides)
    local props = {uid = 100, x = 20, y = 20, w = 200, h = 20, value = 0.25}
    for key, value in pairs(overrides or {}) do props[key] = value end
    local state = {value = props.value}
    local function frame(input)
        return t:frame(input, function(ugui)
            props.value = state.value
            local value, meta = ugui.trackbar(props)
            state.value = value
            return value, meta
        end)
    end
    return frame, state
end

case('horizontal dragging uses local x and stops updating after release', function(t)
    local frame = trackbar(t)
    t:equal(frame(), 0.25)
    t:equal(frame({mouse_events = {t:down(120, 30)}}), 0.25)
    t:equal(frame(), 0.5)
    t:equal(frame({mouse_position = {x = 170, y = 300}}), 0.5)
    t:equal(frame(), 0.75)
    t:equal(frame({mouse_events = {t:up(100, 300)}}), 0.75)
    t:equal(frame(), 0.4)
    t:equal(frame({mouse_position = {x = 200, y = 30}}), 0.4)
    t:equal(frame(), 0.4)
end)

case('vertical dragging increases downwards and ignores the x coordinate', function(t)
    local frame = trackbar(t, {w = 20, h = 200})
    t:equal(frame(), 0.25)
    t:equal(frame({mouse_events = {t:down(30, 120)}}), 0.25)
    t:equal(frame(), 0.5)
    t:equal(frame({mouse_position = {x = 400, y = 170}}), 0.5)
    t:equal(frame(), 0.75)
    t:equal(frame({mouse_events = {t:up(400, 70)}}), 0.75)
    t:equal(frame(), 0.25)
    t:equal(frame(), 0.25)
end)

case('square tracks use the vertical axis', function(t)
    local frame = trackbar(t, {w = 100, h = 100})
    t:equal(frame(), 0.25)
    t:equal(frame({mouse_events = t:click(100, 70)}), 0.25)
    t:equal(frame(), 0.5)
    t:equal(frame({mouse_events = t:click(40, 95)}), 0.5)
    t:equal(frame(), 0.75)
end)

case('clamps supplied values and accepts subsequent caller updates', function(t)
    local frame, state = trackbar(t, {value = -0.5})
    t:equal(frame(), 0)
    t:equal(frame(), 0)
    state.value = 1.5
    t:equal(frame(), 1)
    t:equal(frame(), 1)
    state.value = 0.375
    t:equal(frame(), 0.375)
    t:equal(frame(), 0.375)
end)

case('captured drags clamp to both endpoints on either axis', function(t)
    for index, vertical in ipairs({false, true}) do
        local frame = trackbar(t, {
            uid = 100 * index,
            w = vertical and 20 or 200,
            h = vertical and 200 or 20,
        })
        frame()
        frame({mouse_events = {t:down(30, 30)}})
        t:equal(frame(), 0.05)
        frame({mouse_position = {x = -100, y = -100}})
        t:equal(frame(), 0)
        frame({mouse_position = {x = -200, y = -200}})
        t:equal(frame(), 0)
        frame({mouse_position = {x = 400, y = 400}})
        t:equal(frame(), 1)
        frame({mouse_events = {t:up(500, 500)}})
        t:equal(frame(), 1)
        t:equal(frame(), 1)
    end
end)

case('returns continuous values while accepting caller-stepped feedback', function(t)
    local frame, state = trackbar(t, {value = 0.2})
    frame()
    frame({mouse_events = {t:down(86, 30)}})
    t:equal(frame(), 0.33)
    state.value = math.floor(state.value * 10 + 0.5) / 10
    t:equal(frame(), 0.3)
    frame({mouse_position = {x = 154, y = 30}})
    t:equal(frame(), 0.67)
    state.value = math.floor(state.value * 10 + 0.5) / 10
    t:equal(frame(), 0.7)
    frame({mouse_events = {t:up(154, 30)}})
    t:equal(frame(), 0.67)
    state.value = math.floor(state.value * 10 + 0.5) / 10
    t:equal(frame(), 0.7)
    t:equal(frame(), 0.7)
end)

case('arrow keys nudge the focused trackbar and clamp its value', function(t)
    local frame = trackbar(t, {value = 0.5})
    frame()
    frame({mouse_events = t:click(120, 30)})
    frame({key_events = {t.host.key_event('right', true)}})
    t:equal(frame(), 0.51)
    frame({key_events = {t.host.key_event('left', true)}})
    t:equal(frame(), 0.5)

    frame({key_events = {t.host.key_event('right', true)}})
    t:equal(frame(), 0.51)
end)

case('value feedback advances change signals through started ongoing ended and none', function(t)
    local frame = trackbar(t)
    local signals = t.ugui.signal_change_states
    local function expect(input, expected_value, expected_signal)
        local value, meta = frame(input)
        t:equal(value, expected_value)
        t:equal(meta.signal_change, expected_signal)
    end
    expect(nil, 0.25, signals.none)
    expect({mouse_events = {t:down(120, 30)}}, 0.25, signals.none)
    expect(nil, 0.5, signals.started)
    expect(nil, 0.5, signals.ongoing)
    expect(nil, 0.5, signals.ended)
    expect(nil, 0.5, signals.none)
    expect({mouse_events = {t:up(120, 30)}}, 0.5, signals.none)
    expect(nil, 0.5, signals.none)
end)

case('non-primary buttons neither start a drag nor finish a primary drag', function(t)
    local frame = trackbar(t)
    frame()
    for _, button in ipairs({1, 2}) do
        frame({mouse_events = t:click(180, 30, button)})
        t:equal(frame(), 0.25)
    end
    frame({mouse_events = {t:down(70, 30)}})
    t:equal(frame(), 0.25)
    frame({mouse_events = {t:up(70, 30, 1)}})
    frame({mouse_position = {x = 170, y = 30}})
    t:equal(frame(), 0.75)
    frame({mouse_events = {t:up(170, 30)}})
    t:equal(frame(), 0.75)
    frame({mouse_position = {x = 100, y = 30}})
    t:equal(frame(), 0.75)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
