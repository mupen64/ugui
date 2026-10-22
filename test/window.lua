--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('window')
local case = suite.case

local function window(overrides, content)
    local props = {uid = 100, x = 40, y = 40, w = 300, h = 220, title = 'Test window'}
    for key, value in pairs(overrides or {}) do props[key] = value end
    local function draw(ugui)
        local result = ugui.window(props, content and function() content(ugui) end)
        if result.new_position then
            props.x, props.y = result.new_position.x, result.new_position.y
        end
        if result.new_size then
            props.w, props.h = result.new_size.x, result.new_size.y
        end
        return result
    end
    return draw, props
end

local function idle(t, result)
    t:equal(result.new_position, nil, 'unexpected movement')
    t:equal(result.new_size, nil, 'unexpected resize')
    t:equal(not not result.minimized, false, 'unexpected minimize request')
    t:equal(not not result.maximized, false, 'unexpected maximize request')
    t:equal(not not result.closed, false, 'unexpected close request')
end

local function vector(t, value, x, y)
    assert(value, 'expected geometry feedback')
    t:equal(value.x, x)
    t:equal(value.y, y)
end

local titlebars = {
    {position = 'top', x = 100, y = 52, close_x = 328, close_y = 52},
    {position = 'left', x = 52, y = 100, close_x = 52, close_y = 248},
    {position = 'right', x = 328, y = 100, close_x = 328, close_y = 240},
    {position = 'bottom', x = 100, y = 248, close_x = 320, close_y = 248},
}

case('resolves percentage dimensions with validation enabled or disabled', function(t)
    local ugui = t.ugui
    for _, validation in ipairs({true, false}) do
        ugui.VALIDATION = validation
        local control = {uid = 100, w = ugui.pct(1), h = ugui.pct(1), title = 'Percentage window'}
        t:frame(function()
            ugui.panel({uid = 200, w = 400, h = 300}, function()
                ugui.window(control)
            end)
        end)
        t:equal(control.w, 400)
        t:equal(control.h, 300)
    end
end)

case('drags each titlebar with geometry feedback through release', function(t)
    for i, bar in ipairs(titlebars) do
        local draw, props = window({
            uid = 100 + (i - 1), titlebar_position = bar.position,
        })
        idle(t, t:frame({mouse_events = {t:down(bar.x, bar.y)}}, draw))
        idle(t, t:frame(draw))
        t:frame({mouse_position = {x = bar.x + 30, y = bar.y + 20}}, draw)
        local moved = t:frame(draw)
        vector(t, moved.new_position, 70, 60)
        t:equal(moved.new_size, nil)
        t:frame({mouse_position = {x = bar.x + 50, y = bar.y + 30}}, draw)
        vector(t, t:frame(draw).new_position, 90, 70)
        t:frame({mouse_events = {t:up(bar.x + 60, bar.y + 35)}}, draw)
        vector(t, t:frame(draw).new_position, 100, 75)
        idle(t, t:frame(draw))
        idle(t, t:frame({mouse_position = {x = 500, y = 400}}, draw))
        idle(t, t:frame(draw))
        t:equal(props.x, 100)
        t:equal(props.y, 75)
        t:equal(props.w, 300)
        t:equal(props.h, 220)
    end
end)

case('dragging the content area does not move or resize the window', function(t)
    local draw, props = window()
    idle(t, t:frame({mouse_events = {t:down(100, 120)}}, draw))
    idle(t, t:frame({mouse_position = {x = 180, y = 180}}, draw))
    idle(t, t:frame(draw))
    idle(t, t:frame({mouse_events = {t:up(180, 180)}}, draw))
    idle(t, t:frame(draw))
    t:equal(props.x, 40)
    t:equal(props.y, 40)
    t:equal(props.w, 300)
    t:equal(props.h, 220)
end)

case('resizes from the bottom-right grip with feedback through release', function(t)
    local draw, props = window()
    idle(t, t:frame({mouse_events = {t:down(336, 256)}}, draw))
    idle(t, t:frame(draw))
    t:frame({mouse_position = {x = 366, y = 276}}, draw)
    local resized = t:frame(draw)
    vector(t, resized.new_size, 330, 240)
    t:equal(resized.new_position, nil)
    t:frame({mouse_position = {x = 386, y = 291}}, draw)
    vector(t, t:frame(draw).new_size, 350, 255)
    t:frame({mouse_events = {t:up(396, 296)}}, draw)
    vector(t, t:frame(draw).new_size, 360, 260)
    idle(t, t:frame(draw))
    idle(t, t:frame({mouse_position = {x = 500, y = 400}}, draw))
    idle(t, t:frame(draw))
    t:equal(props.x, 40)
    t:equal(props.y, 40)
    t:equal(props.w, 360)
    t:equal(props.h, 260)
end)

case('clamps shrinking to the titlebar thickness on its occupied axis', function(t)
    for i, bar in ipairs(titlebars) do
        local vertical = bar.position == 'left' or bar.position == 'right'
        local draw, props = window({
            uid = 100 + (i - 1),
            titlebar_position = bar.position, titlebar_size = 32,
        })
        t:frame({mouse_events = {t:down(336, 256)}}, draw)
        t:frame({mouse_position = {x = -100, y = -100}}, draw)
        local resized = t:frame(draw)
        vector(t, resized.new_size, vertical and 32 or 1, vertical and 1 or 32)
        t:equal(resized.new_position, nil)
        t:frame({mouse_events = {t:up(-100, -100)}}, draw)
        vector(t, t:frame(draw).new_size, vertical and 32 or 1, vertical and 1 or 32)
        idle(t, t:frame(draw))
        t:equal(props.w, vertical and 32 or 1)
        t:equal(props.h, vertical and 1 or 32)
    end
end)

case('titlebar buttons emit separate one-frame action requests without changing geometry', function(t)
    local draw, props = window()
    for _, action in ipairs({
        {x = 280, field = 'minimized'},
        {x = 304, field = 'maximized'},
        {x = 328, field = 'closed'},
        {x = 328, field = 'closed'},
    }) do
        idle(t, t:frame({mouse_events = t:click(action.x, 52)}, draw))
        local result = t:frame(draw)
        for _, field in ipairs({'minimized', 'maximized', 'closed'}) do
            t:equal(not not result[field], field == action.field, field)
        end
        t:equal(result.new_position, nil)
        t:equal(result.new_size, nil)
        idle(t, t:frame(draw))
        t:equal(props.x, 40)
        t:equal(props.y, 40)
        t:equal(props.w, 300)
        t:equal(props.h, 220)
    end
end)

case('close requires release inside and does not drag the titlebar', function(t)
    local draw = window()
    idle(t, t:frame({mouse_events = {t:down(328, 52)}}, draw))
    idle(t, t:frame(draw))
    idle(t, t:frame({mouse_position = {x = 420, y = 100}}, draw))
    idle(t, t:frame(draw))
    idle(t, t:frame({mouse_events = {t:up(420, 100)}}, draw))
    idle(t, t:frame(draw))
    idle(t, t:frame({mouse_events = t:click(328, 52)}, draw))
    t:equal(t:frame(draw).closed, true)
    idle(t, t:frame(draw))
end)

case('Ctrl+W requests close for closable windows', function(t)
    local draw = window()
    idle(t, t:frame(draw))
    idle(t, t:frame({mouse_events = t:click(100, 52)}, draw))
    idle(t, t:frame({key_events = {t.host.key_event('w', true)}}, draw))
    idle(t, t:frame({key_events = {t.host.key_event('w', true, {ctrl = true})}}, draw))
    t:equal(t:frame(draw).closed, true)
    idle(t, t:frame(draw))

    local not_closable = window({closable = false})
    idle(t, t:frame({key_events = {t.host.key_event('w', true, {ctrl = true})}}, not_closable))
    idle(t, t:frame(not_closable))
end)

case('close works on every titlebar side and lets the caller stop placing content', function(t)
    for i, bar in ipairs(titlebars) do
        local open, placements = true, 0
        local draw = window({
            uid = 100 + (i - 1), titlebar_position = bar.position,
        }, function(ugui)
            placements = placements + 1
            ugui.label({uid = 10000, x = 8, y = 8, w = 100, h = 20, text = 'Content'})
        end)
        local function place(ugui)
            if not open then return end
            local result = draw(ugui)
            if result.closed then open = false end
            return result
        end
        idle(t, t:frame({mouse_events = t:click(bar.close_x, bar.close_y)}, place))
        local result = t:frame(place)
        t:equal(result.closed, true)
        t:equal(result.new_position, nil)
        t:equal(result.new_size, nil)
        t:equal(open, false)
        local before = placements
        t:equal(t:frame(place), nil)
        t:equal(t:frame({mouse_events = t:click(bar.close_x, bar.close_y)}, place), nil)
        t:equal(placements, before)
    end
end)

case('non-primary presses cannot start titlebar dragging or grip resizing', function(t)
    local draw = window()
    for _, button in ipairs({1, 2}) do
        for _, point in ipairs({{x = 100, y = 52}, {x = 336, y = 256}}) do
            idle(t, t:frame({mouse_events = {t:down(point.x, point.y, button)}}, draw))
            idle(t, t:frame({mouse_position = {x = point.x + 50, y = point.y + 30}}, draw))
            idle(t, t:frame(draw))
            idle(t, t:frame({mouse_events = {t:up(point.x + 50, point.y + 30, button)}}, draw))
            idle(t, t:frame(draw))
        end
    end
end)

case('custom content stays interactive after public move and resize feedback', function(t)
    local clicks = 0
    local draw, props = window(nil, function(ugui)
        if ugui.button({uid = 10000, x = 10, y = 10, w = 100, h = 28, text = 'Content'}) then
            clicks = clicks + 1
        end
    end)
    idle(t, t:frame({mouse_events = t:click(60, 84)}, draw))
    idle(t, t:frame(draw))
    t:equal(clicks, 1)
    t:frame({mouse_events = {t:down(100, 52)}}, draw)
    t:frame({mouse_events = {t:up(150, 82)}}, draw)
    vector(t, t:frame(draw).new_position, 90, 70)
    idle(t, t:frame(draw))
    t:frame({mouse_events = {t:down(386, 286)}}, draw)
    t:frame({mouse_events = {t:up(426, 306)}}, draw)
    vector(t, t:frame(draw).new_size, 340, 240)
    idle(t, t:frame(draw))
    idle(t, t:frame({mouse_events = t:click(60, 84)}, draw))
    idle(t, t:frame(draw))
    t:equal(clicks, 1, 'old content position must no longer activate')
    idle(t, t:frame({mouse_events = t:click(110, 114)}, draw))
    idle(t, t:frame(draw))
    t:equal(clicks, 2, 'content must activate at its moved position')
    t:equal(props.x, 90)
    t:equal(props.y, 70)
    t:equal(props.w, 340)
    t:equal(props.h, 240)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
