--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('colorpicker')
local case = suite.case

local function picker(t, overrides)
    local props = {uid = 100, x = 20, y = 20, w = 220, h = 200,
        color = {r = 0.8, g = 0.4, b = 0.4, a = 0.35}}
    for key, value in pairs(overrides or {}) do props[key] = value end
    local state = {color = props.color}
    local function frame(input)
        return t:frame(input, function(ugui)
            props.color = state.color
            local color, meta = ugui.colorpicker(props)
            state.color = color
            return color, meta
        end)
    end
    return frame, state
end

local function color_near(actual, r, g, b, a)
    for component, expected in pairs({r = r, g = g, b = b, a = a}) do
        assert(type(actual[component]) == 'number' and math.abs(actual[component] - expected) < 1e-8,
            component .. ': expected ' .. expected .. ', got ' .. tostring(actual[component]))
    end
end

local function click(t, frame, x, y)
    frame({mouse_events = t:click(x, y)})
    return frame()
end

case('square selection feeds back saturation value alpha and change metadata', function(t)
    local frame, state = picker(t)
    local signals = t.ugui.signal_change_states
    local initial, meta = frame()
    color_near(initial, 0.8, 0.4, 0.4, 0.35)
    t:equal(meta.signal_change, signals.none)
    color_near(frame({mouse_events = t:click(120, 120)}), 0.8, 0.4, 0.4, 0.35)
    local selected, changed = frame()
    color_near(selected, 0.5, 0.25, 0.25, 0.35)
    t:equal(changed.signal_change, signals.started)
    color_near(frame(), 0.5, 0.25, 0.25, 0.35)
    frame()
    local stable, settled = frame()
    color_near(stable, 0.5, 0.25, 0.25, 0.35)
    t:equal(settled.signal_change, signals.none)
    state.color = {r = 0.2, g = 0.4, b = 0.8, a = 0.6}
    color_near(frame(), 0.2, 0.4, 0.8, 0.6)
    color_near(click(t, frame, 120, 120), 0.25, 1 / 3, 0.5, 0.6)
    assert(t.host.stats.calls.draw, 'real painter must render the gradient meshes')
    assert(t.host.stats.calls.ellipse, 'real painter must render selection markers')
end)

case('left and right hue bands retain saturation value and alpha', function(t)
    for index, position in ipairs({'left', 'right'}) do
        local frame = picker(t, {uid = index * 100, band_position = position})
        frame()
        local x = position == 'left' and 28 or 232
        color_near(click(t, frame, x, 20 + 200 / 3), 0.4, 0.8, 0.4, 0.35)
        color_near(click(t, frame, x, 20 + 400 / 3), 0.4, 0.4, 0.8, 0.35)
        local field_x = position == 'left' and 140 or 120
        color_near(click(t, frame, field_x, 120), 0.25, 0.25, 0.5, 0.35)
    end
end)

case('top and bottom hue bands run left to right and relocate the square', function(t)
    for index, position in ipairs({'top', 'bottom'}) do
        local frame = picker(t, {uid = index * 100, w = 200, h = 220, band_position = position})
        frame()
        local y = position == 'top' and 28 or 232
        color_near(click(t, frame, 120, y), 0.4, 0.8, 0.8, 0.35)
        local field_y = position == 'top' and 140 or 120
        color_near(click(t, frame, 120, field_y), 0.25, 0.5, 0.5, 0.35)
        color_near(click(t, frame, 20 + 200 / 6, y), 0.5, 0.5, 0.25, 0.35)
    end
end)

case('no-band square centers in a rectangular allocation and defaults alpha to opaque', function(t)
    local frame = picker(t, {w = 240, band_position = 'none', color = {r = 0, g = 0.8, b = 0}})
    frame()
    color_near(click(t, frame, 30, 120), 0, 0.8, 0, 1)
    color_near(click(t, frame, 140, 120), 0.25, 0.5, 0.25, 1)
    color_near(click(t, frame, 90, 70), 0.5625, 0.75, 0.5625, 1)
end)

case('captured square drags clamp saturation and value and stop after release', function(t)
    local frame = picker(t)
    frame()
    frame({mouse_events = {t:down(120, 120)}})
    color_near(frame(), 0.5, 0.25, 0.25, 0.35)
    frame({mouse_position = {x = 400, y = -100}})
    color_near(frame(), 1, 0, 0, 0.35)
    frame({mouse_position = {x = -100, y = 120}})
    color_near(frame(), 0.5, 0.5, 0.5, 0.35)
    frame({mouse_position = {x = 120, y = 400}})
    color_near(frame(), 0, 0, 0, 0.35)
    frame({mouse_events = {t:up(120, 120)}})
    color_near(frame(), 0.5, 0.25, 0.25, 0.35)
    frame({mouse_position = {x = 220, y = 20}})
    color_near(frame(), 0.5, 0.25, 0.25, 0.35)
end)

case('square wheel modifiers and focused arrow keys edit the hovered component', function(t)
    local frame = picker(t)
    frame()
    color_near(click(t, frame, 120, 120), 0.5, 0.25, 0.25, 0.35)
    frame({mouse_events = {t.host.wheel_event(120, 120, 0, 1)}})
    color_near(frame(), 0.51, 0.255, 0.255, 0.35)
    frame({mouse_events = {t.host.wheel_event(120, 120, 0, 1, {shift = true})}})
    color_near(frame(), 0.51, 0.2499, 0.2499, 0.35)
    frame({key_events = {t.host.key_event('right', true)}})
    color_near(frame(), 0.51, 0.2448, 0.2448, 0.35)
    frame({key_events = {t.host.key_event('up', true)}})
    color_near(frame(), 0.52, 0.2496, 0.2496, 0.35)
    frame({mouse_position = {x = 232, y = 120}})
    frame({mouse_events = {t.host.wheel_event(232, 120, 0, -1)}})
    color_near(frame(), 0.52, 0.265824, 0.2496, 0.35)
    frame({key_events = {t.host.key_event('down', true)}})
    color_near(frame(), 0.52, 0.282048, 0.2496, 0.35)
end)

case('circle selects angular hue radial saturation and clamps captured radius', function(t)
    local frame = picker(t, {shape = 'circle'})
    frame()
    color_near(click(t, frame, 21, 21), 0.8, 0.4, 0.4, 0.35)
    color_near(click(t, frame, 120, 120), 0.8, 0.8, 0.8, 0.35)
    color_near(click(t, frame, 170, 120), 0.8, 0.4, 0.4, 0.35)
    color_near(click(t, frame, 120, 170), 0.6, 0.8, 0.4, 0.35)
    frame({mouse_events = {t:down(70, 120)}})
    color_near(frame(), 0.4, 0.8, 0.8, 0.35)
    frame({mouse_position = {x = -100, y = 120}})
    color_near(frame(), 0, 0.8, 0.8, 0.35)
    frame({mouse_events = {t:up(-100, 120)}})
    color_near(frame(), 0, 0.8, 0.8, 0.35)
end)

case('circle value bands use vertical inverse and horizontal forward brightness', function(t)
    for index, position in ipairs({'right', 'left', 'top', 'bottom', 'none'}) do
        local horizontal = position == 'top' or position == 'bottom'
        local frame = picker(t, {uid = index * 100, shape = 'circle', band_position = position,
            w = horizontal and 200 or 220, h = horizontal and 220 or 200})
        frame()
        if position == 'none' then
            color_near(click(t, frame, 180, 120), 0.8, 0.4, 0.4, 0.35)
        else
            local x = horizontal and 70 or (position == 'left' and 28 or 232)
            local y = horizontal and (position == 'top' and 28 or 232) or 70
            local value = horizontal and 0.25 or 0.75
            color_near(click(t, frame, x, y), value, value / 2, value / 2, 0.35)
            frame({mouse_events = {t.host.wheel_event(x, y, 0, 1)}})
            value = value + 0.01
            color_near(frame(), value, value / 2, value / 2, 0.35)
        end
    end
end)

case('gradient images are shared across colors sizes and controls', function(t)
    local function frame(size, color)
        t:frame(nil, function(ugui)
            for index, position in ipairs({'left', 'right', 'top', 'bottom', 'none'}) do
                for shape_index, shape in ipairs({'square', 'circle'}) do
                    ugui.colorpicker({uid = index * 100 + shape_index * 10,
                        x = index * 300, y = shape_index * 300, w = size, h = size + 20,
                        shape = shape, band_position = position, color = color})
                end
            end
        end)
    end

    frame(200, {r = 1, g = 0, b = 0, a = 1})
    t:equal(t.host.stats.calls.newCanvas, 7)
    frame(100, {r = 0.2, g = 0.8, b = 0.5, a = 0.4})
    t:equal(t.host.stats.calls.newCanvas or 0, 0)
    frame(260, {r = 0.3, g = 0.1, b = 0.9, a = 1})

    t:equal(t.host.stats.calls.newCanvas or 0, 0)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
