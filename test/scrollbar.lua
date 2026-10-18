--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('scrollbar')
local case = suite.case

local function scrollbar(t, overrides)
    local props = {uid = 100, x = 20, y = 40, w = 200, h = 20, lines = 100, line_size = 10}
    for key, value in pairs(overrides or {}) do props[key] = value end
    local function draw(ugui)
        local line, meta = ugui.scrollbar(props)
        props.line = line
        return line, meta
    end
    local function frame(input)
        return t:frame(input or {}, draw)
    end
    local function expect(input, expected)
        frame(input)
        t:equal(frame(), expected)
        t:equal(props.line, expected, 'returned line is fed back into the control')
    end
    return frame, expect, props
end

case('defaults to zero and clamps public line values on both axes', function(t)
    for _, horizontal in ipairs({true, false}) do
        local frame, _, props = scrollbar(t, {
            w = horizontal and 205 or 20, h = horizontal and 20 or 205,
        })
        t:equal(frame(), 0)
        props.line = -10
        t:equal(frame(), 0)
        props.line = 1000
        t:equal(frame(), 80)
        props.line = 37
        t:equal(frame(), 37)
        t:equal(frame(), 37)
    end
end)

case('reclamps feedback when content fits or page dimensions change', function(t)
    local frame, _, props = scrollbar(t, {line = 80})
    t:equal(frame(), 80)
    props.w = 300
    frame()
    t:equal(frame(), 70)
    props.lines = 10
    t:equal(frame(), 0)
    props.lines = 30
    props.line = 5
    t:equal(frame(), 0)
    props.w, props.h, props.line_size, props.lines, props.line = 5, 20, 300, 3, 10
    frame()
    t:equal(frame(), 2, 'a short axis still shows at least one line')
end)

case('horizontal thumb drags preserve grab offset and clamp at both ends', function(t)
    local frame, expect = scrollbar(t, {line = 20})
    t:equal(frame(), 20)
    expect({mouse_events = {t:down(73, 50)}}, 20)
    expect({mouse_position = {x = 133, y = 55}}, 50)
    expect({mouse_position = {x = 400, y = 55}}, 80)
    expect({mouse_position = {x = -40, y = 55}}, 0)
    expect({mouse_events = {t:up(153, 55)}}, 60)
    expect({mouse_position = {x = 73, y = 50}}, 60)
end)

case('vertical thumb drags use the vertical axis and clamp at both ends', function(t)
    local frame, expect = scrollbar(t, {w = 20, h = 200, line = 20})
    t:equal(frame(), 20)
    expect({mouse_events = {t:down(30, 93)}}, 20)
    expect({mouse_position = {x = 35, y = 153}}, 50)
    expect({mouse_position = {x = 35, y = 400}}, 80)
    expect({mouse_position = {x = 35, y = -40}}, 0)
    expect({mouse_events = {t:up(35, -40)}}, 0)
    expect({mouse_position = {x = 30, y = 153}}, 0)
end)

case('ordinary track presses preserve the line until dragged', function(t)
    local frame, expect = scrollbar(t, {line = 20})
    t:equal(frame(), 20)
    expect({mouse_events = t:click(190, 50)}, 20)
    expect({mouse_events = t:click(25, 50)}, 20)
    expect({mouse_events = {t:down(150, 50)}}, 20)
    expect({mouse_position = {x = 170, y = 50}}, 30)
    expect({mouse_events = {t:up(170, 50)}}, 30)
end)

case('shift track clicks jump on either axis without starting a drag', function(t)
    for _, horizontal in ipairs({true, false}) do
        local frame, expect = scrollbar(t, {
            w = horizontal and 200 or 20, h = horizontal and 20 or 200,
        })
        t:equal(frame(), 0)
        local x, y = horizontal and 100 or 30, horizontal and 50 or 120
        expect({mouse_events = {t:down(x, y, 0, {shift = true})}}, 40)
        expect({mouse_position = {x = horizontal and 210 or 30, y = horizontal and 50 or 230}}, 40)
        expect({mouse_events = {t:up(x, y)}}, 40)
        expect({mouse_events = t:click(horizontal and 210 or 30, horizontal and 50 or 230,
            0, {shift = true})}, 80)
    end
end)

case('vertical wheel uses default and custom line steps with clamping', function(t)
    local frame, expect, props = scrollbar(t, {w = 20, h = 200, line = 40})
    t:equal(frame(), 40)
    local function wheel(x, y)
        return {mouse_events = {t.host.wheel_event(30, 100, x, y)}}
    end
    expect(wheel(0, 1), 25)
    expect(wheel(1, 0), 25)
    props.wheel_lines = 3
    expect(wheel(0, -1), 28)
    props.line = 79
    t:equal(frame(), 79)
    expect(wheel(0, -1), 80)
    expect(wheel(0, -1), 80)
    props.line = 1
    t:equal(frame(), 1)
    expect(wheel(0, 1), 0)
    expect(wheel(0, 1), 0)
end)

case('horizontal wheel prefers its axis and falls back to vertical wheel', function(t)
    local frame, expect = scrollbar(t, {line = 40, wheel_lines = 4})
    t:equal(frame(), 40)
    local function wheel(x, y)
        return {mouse_events = {t.host.wheel_event(100, 50, x, y)}}
    end
    expect(wheel(1, 0), 36)
    expect(wheel(0, -1), 40)
    expect(wheel(1, -1), 36)
    expect(wheel(0, 0), 36)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
