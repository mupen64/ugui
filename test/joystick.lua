--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('joystick')
local case = suite.case

local function joystick(t, overrides)
    local props = {uid = 100, x = 40, y = 30, w = 256, h = 128, position = {x = 0, y = 0}}
    for key, value in pairs(overrides or {}) do props[key] = value end
    local state = {position = props.position}
    local function frame(input)
        return t:frame(input, function(ugui)
            props.position = state.position
            local position, meta = ugui.joystick(props)
            state.position = position
            return position, meta
        end)
    end
    return frame, state
end

local function equal_position(t, position, x, y)
    t:equal(position.x, x, 'joystick x')
    t:equal(position.y, y, 'joystick y')
end

case('maps offset rectangular coordinates independently with positive y downwards', function(t)
    local frame = joystick(t, {position = {x = 12, y = -24}})
    equal_position(t, frame(), 12, -24)
    equal_position(t, frame({mouse_events = t:click(168, 94)}), 12, -24)
    equal_position(t, frame(), 0, 0)
    frame({mouse_events = t:click(232, 62)})
    equal_position(t, frame(), 64, -64)
    frame({mouse_events = t:click(104, 126)})
    equal_position(t, frame(), -64, 64)
    equal_position(t, frame(), -64, 64)
end)

case('captured dragging clamps each axis and release fixes the final position', function(t)
    local frame = joystick(t)
    frame()
    frame({mouse_events = {t:down(168, 94)}})
    equal_position(t, frame(), 0, 0)
    frame({mouse_position = {x = 500, y = 62}})
    equal_position(t, frame(), 128, -64)
    frame({mouse_position = {x = 104, y = -100}})
    equal_position(t, frame(), -64, -128)
    frame({mouse_position = {x = -100, y = 400}})
    equal_position(t, frame(), -128, 128)
    frame({mouse_position = {x = 500, y = -100}})
    equal_position(t, frame(), 128, -128)
    equal_position(t, frame({mouse_events = {t:up(200, 110)}}), 128, -128)
    equal_position(t, frame(), 32, 32)
    frame({mouse_position = {x = 60, y = 40}})
    equal_position(t, frame(), 32, 32)
    equal_position(t, frame(), 32, 32)
end)

case('x snap zeros either sign without snapping the unsupplied y axis', function(t)
    local frame = joystick(t, {x_snap = 16})
    frame()
    frame({mouse_events = {t:down(176, 98)}})
    equal_position(t, frame(), 0, 8)
    frame({mouse_position = {x = 160, y = 90}})
    equal_position(t, frame(), 0, -8)
    frame({mouse_position = {x = 192, y = 98}})
    equal_position(t, frame(), 24, 8)
    frame({mouse_events = {t:up(160, 90)}})
    equal_position(t, frame(), 0, -8)
end)

case('y snap zeros either sign without snapping the unsupplied x axis', function(t)
    local frame = joystick(t, {y_snap = 16})
    frame()
    frame({mouse_events = {t:down(176, 98)}})
    equal_position(t, frame(), 8, 0)
    frame({mouse_position = {x = 160, y = 90}})
    equal_position(t, frame(), -8, 0)
    frame({mouse_position = {x = 176, y = 106}})
    equal_position(t, frame(), 8, 24)
    frame({mouse_events = {t:up(160, 90)}})
    equal_position(t, frame(), -8, 0)
end)

case('snap thresholds exclude the boundary and apply independently on both axes', function(t)
    local frame = joystick(t, {x_snap = 16, y_snap = 32})
    frame()
    for _, sample in ipairs({
        {184, 110, 16, 32},
        {152, 78, -16, -32},
        {183, 109, 0, 0},
        {153, 79, 0, 0},
        {184, 109, 16, 0},
        {183, 110, 0, 32},
    }) do
        frame({mouse_events = t:click(sample[1], sample[2])})
        equal_position(t, frame(), sample[3], sample[4])
    end
end)

case('magnitude circle does not constrain diagonal joystick input', function(t)
    local frame = joystick(t, {mag = 16})
    frame()
    frame({mouse_events = {t:down(264, 142)}})
    equal_position(t, frame(), 96, 96)
    frame({mouse_position = {x = 400, y = 300}})
    equal_position(t, frame(), 128, 128)
    frame({mouse_events = {t:up(400, 300)}})
    equal_position(t, frame(), 128, 128)
    equal_position(t, frame(), 128, 128)
end)

case('accepts caller adjusted position feedback between drag events and after release', function(t)
    local frame, state = joystick(t)
    frame()
    frame({mouse_events = {t:down(201, 111)}})
    equal_position(t, frame(), 33, 34)
    state.position = {x = 32, y = 32}
    equal_position(t, frame(), 32, 32)
    frame({mouse_position = {x = 235, y = 127}})
    equal_position(t, frame(), 67, 66)
    state.position = {x = 64, y = 64}
    equal_position(t, frame(), 64, 64)
    frame({mouse_events = {t:up(235, 127)}})
    equal_position(t, frame(), 67, 66)
    state.position = {x = -20, y = 10}
    equal_position(t, frame(), -20, 10)
    equal_position(t, frame(), -20, 10)
end)

case('position feedback advances public change signals and unchanged input stays idle', function(t)
    local frame = joystick(t)
    local signals = t.ugui.signal_change_states
    local function expect(input, x, y, signal)
        local position, meta = frame(input)
        equal_position(t, position, x, y)
        t:equal(meta.signal_change, signal)
    end
    expect(nil, 0, 0, signals.none)
    expect({mouse_events = {t:down(232, 62)}}, 0, 0, signals.none)
    expect(nil, 64, -64, signals.started)
    expect(nil, 64, -64, signals.ongoing)
    expect(nil, 64, -64, signals.ended)
    expect(nil, 64, -64, signals.none)
    expect({mouse_events = {t:up(232, 62)}}, 64, -64, signals.none)
    expect(nil, 64, -64, signals.none)
    expect({mouse_events = t:click(104, 126)}, 64, -64, signals.none)
    expect(nil, -64, 64, signals.started)
    expect(nil, -64, 64, signals.ongoing)
    expect(nil, -64, 64, signals.ended)
    expect(nil, -64, 64, signals.none)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
