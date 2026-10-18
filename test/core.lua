--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('core')
local case = suite.case

local function panel(ugui, overrides, children)
    local props = {uid = 100, x = 20, y = 20, w = 120, h = 80, fill = '#4488CC'}
    for key, value in pairs(overrides or {}) do props[key] = value end
    return ugui.panel(props, children)
end

local function tree(ugui, handlers)
    local function props(uid, x, y, w, h)
        local result = {uid = uid, x = x, y = y, w = w, h = h}
        for key, value in pairs(handlers(uid)) do result[key] = value end
        return result
    end
    panel(ugui, props(100, 20, 20, 200, 160), function()
        panel(ugui, props(200, 10, 10, 160, 120), function()
            panel(ugui, props(300, 10, 10, 100, 60))
        end)
    end)
end

case('resolve_props supports arbitrary keys, duplicates and empty requests', function(t)
    local internal = t.ugui.internal
    local control = {uid = 100, custom_value = 0}
    internal.current_parent = {control = {custom_enabled = false, custom_value = 99},
        parent = internal.scene_root}
    internal.core_properties = {custom_value = 42, custom_enabled = true, custom_name = 'Core'}
    local properties = {'custom_value', 'custom_enabled', 'custom_name', 'custom_enabled'}
    local resolved = internal.resolve_props(control, properties)
    t:equal(resolved.custom_value, 0)
    t:equal(resolved.custom_enabled, false)
    t:equal(resolved.custom_name, 'Core')
    t:equal(#properties, 4, 'resolver must not mutate the request')
    t:equal(properties[4], 'custom_enabled')
    local count = 0
    for _ in pairs(resolved) do count = count + 1 end
    t:equal(count, 3, 'result contains only requested keys')
    for _, property in ipairs(properties) do
        t:equal(resolved[property], internal.resolve_prop(control, property))
    end
    resolved.custom_name = 'Changed result'
    t:equal(internal.core_properties.custom_name, 'Core', 'result must not alias property sources')
    local empty = internal.resolve_props(control, {})
    t:equal(next(empty), nil)
    assert(empty ~= internal.resolve_props(control, {}), 'each call returns its own table')
end)

case('resolve_props reports missing arbitrary properties in request order', function(t)
    local internal = t.ugui.internal
    internal.current_parent, internal.scene_nodes_by_uid, internal.core_properties = nil, {}, nil
    local control = {uid = 100, present = false}
    for _, properties in ipairs({{'present', 'second', 'first'}, {'first', 'second'}}) do
        local missing = properties[1] == 'present' and 'second' or 'first'
        local ok, message = pcall(internal.resolve_props, control, properties)
        local single_ok, single_message = pcall(internal.resolve_prop, control, missing)
        t:equal(ok, false)
        t:equal(single_ok, false)
        t:equal(message:match('The control.*'), single_message:match('The control.*'))
    end
end)

case('higher z-index wins even when placed before an overlapping panel', function(t)
    local targets = {}
    local function clicked(e) targets[#targets + 1] = e.target.uid end
    local function draw(ugui)
        panel(ugui, {uid = 100, z_index = 5, onclick = clicked})
        panel(ugui, {uid = 200, z_index = -1, onclick = clicked})
    end
    t:frame(draw)
    assert(t.host.stats.calls.rectangle, 'panels must be painted by the real host')
    t:frame({mouse_events = t:click(35, 35)}, draw)
    t:equal(table.concat(targets, ','), '100')
end)

case('equal z-index gives the later placed panel the hit', function(t)
    local targets = {}
    local function clicked(e) targets[#targets + 1] = e.target.uid end
    local function draw(ugui)
        panel(ugui, {uid = 100, z_index = 3, onclick = clicked})
        panel(ugui, {uid = 200, z_index = 3, onclick = clicked})
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(35, 35)}, draw)
    t:equal(table.concat(targets, ','), '200')
end)

case('disabled panels suppress mouse button and wheel handlers', function(t)
    local events = {}
    local function received(e) events[#events + 1] = e.type end
    local function draw(ugui)
        panel(ugui, {is_enabled = false, onmousedown = received, onmouseup = received,
            onclick = received, onwheel = received})
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(35, 35)}, draw)
    t:frame({mouse_events = {t.host.wheel_event(35, 35, 0, -1)}}, draw)
    t:equal(#events, 0)
end)

case('a disabled ancestor disables explicitly enabled descendants', function(t)
    local events = {}
    local function received(e) events[#events + 1] = e.type end
    local function draw(ugui)
        tree(ugui, function(uid)
            return {is_enabled = uid ~= 100, onmousedown = received,
                onmouseup = received, onclick = received, onwheel = received}
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(45, 47)}, draw)
    t:frame({mouse_events = {t.host.wheel_event(45, 47, 0, 1)}}, draw)
    t:equal(#events, 0)
end)

case('a non-hittestable overlay lets clicks reach the panel underneath', function(t)
    local targets = {}
    local function clicked(e) targets[#targets + 1] = e.target.uid end
    local function draw(ugui)
        panel(ugui, {uid = 100, onclick = clicked})
        panel(ugui, {uid = 200, z_index = 10, hittestable = false, onclick = clicked})
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(35, 35)}, draw)
    t:equal(table.concat(targets, ','), '100')
end)

case('clicks capture root to target and bubble target to root', function(t)
    local route = {}
    local function handler(phase, uid)
        return function(e)
            t:equal(e.type, 'click')
            t:equal(e.target.uid, 300)
            t:equal(e.current.uid, uid)
            route[#route + 1] = phase .. uid
        end
    end
    local function draw(ugui)
        tree(ugui, function(uid)
            return {onclickcapture = handler('capture:', uid), onclick = handler('bubble:', uid)}
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(45, 47)}, draw)
    t:equal(table.concat(route, ','),
        'capture:100,capture:200,capture:300,bubble:300,bubble:200,bubble:100')
end)

case('handled capture stops subsequent capture and all bubble handlers', function(t)
    local route = {}
    local function draw(ugui)
        tree(ugui, function(uid)
            return {
                onclickcapture = function(e)
                    route[#route + 1] = 'capture:' .. uid
                    if uid == 200 then e.handled = true end
                end,
                onclick = function() route[#route + 1] = 'bubble:' .. uid end,
            }
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(45, 47)}, draw)
    t:equal(table.concat(route, ','), 'capture:100,capture:200')
end)

case('handled bubble stops ancestors after capture has completed', function(t)
    local route = {}
    local function draw(ugui)
        tree(ugui, function(uid)
            return {
                onclickcapture = function() route[#route + 1] = 'capture:' .. uid end,
                onclick = function(e)
                    route[#route + 1] = 'bubble:' .. uid
                    if uid == 200 then e.handled = true end
                end,
            }
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(45, 47)}, draw)
    t:equal(table.concat(route, ','), 'capture:100,capture:200,capture:300,bubble:300,bubble:200')
end)

case('each handler receives local coordinates and mouse modifiers', function(t)
    local received = 0
    local expected = {[100] = {25, 27}, [200] = {15, 17}, [300] = {5, 7}}
    local function handler(uid)
        return function(e)
            received = received + 1
            t:equal(e.target.uid, 300)
            t:equal(e.current.uid, uid)
            t:equal(e.position.x, expected[uid][1])
            t:equal(e.position.y, expected[uid][2])
            t:equal(e.button, 0)
            t:equal(e.click_count, 2)
            t:equal(e.ctrl, true)
            t:equal(e.shift, true)
            t:equal(e.alt, false)
            t:equal(e.meta, true)
        end
    end
    local function draw(ugui)
        tree(ugui, function(uid)
            return {onclickcapture = handler(uid), onclick = handler(uid)}
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(45, 47, 0,
        {ctrl = true, shift = true, meta = true, presses = 2})}, draw)
    t:equal(received, 6)
end)

case('scaled input hits logical bounds and reports logical local coordinates', function(t)
    local clicks = 0
    local function draw(ugui)
        panel(ugui, {w = 40, h = 30, onclick = function(e)
            clicks = clicks + 1
            t:equal(e.position.x, 15)
            t:equal(e.position.y, 7)
        end})
    end
    t:frame({scale = 2}, draw)
    t:frame({scale = 2, mouse_events = t:click(35, 27)}, draw)
    t:equal(clicks, 0, 'unscaled screen position lies outside the scaled panel')
    t:frame({scale = 2, mouse_events = t:click(70, 54)}, draw)
    t:equal(clicks, 1)
    t:frame({scale = 2, mouse_events = t:click(125, 54)}, draw)
    t:equal(clicks, 1, 'screen position beyond the scaled right edge must miss')
end)

case('ancestor clipping rejects overflow hits on either axis', function(t)
    local clicks = 0
    local function draw(ugui)
        panel(ugui, {w = 60, h = 60, x_overflow = 'clip', y_overflow = 'clip'}, function()
            panel(ugui, {uid = 200, x = 40, y = 40, w = 50, h = 50,
                onclick = function() clicks = clicks + 1 end})
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(70, 70)}, draw)
    t:equal(clicks, 1, 'visible portion of the child must remain clickable')
    t:frame({mouse_events = t:click(90, 70)}, draw)
    t:equal(clicks, 1, 'horizontal overflow must be clipped')
    t:frame({mouse_events = t:click(70, 90)}, draw)
    t:equal(clicks, 1, 'vertical overflow must be clipped')
    t:frame({mouse_events = t:click(90, 90)}, draw)
    t:equal(clicks, 1, 'the fully clipped corner must not receive input')
end)

case('autosized parent extents and nested offsets determine the hit position', function(t)
    local clicks = 0
    local function draw(ugui)
        panel(ugui, {x = 70, y = 50, w = ugui.auto(), h = ugui.auto()}, function()
            panel(ugui, {uid = 200, x = 30, y = 25, w = ugui.auto(), h = ugui.auto()}, function()
                panel(ugui, {uid = 300, x = 15, y = 10, w = 40, h = 30,
                    onclick = function(e)
                        clicks = clicks + 1
                        t:equal(e.target.uid, 300)
                        t:equal(e.position.x, 5)
                        t:equal(e.position.y, 7)
                    end})
            end)
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(20, 17)}, draw)
    t:equal(clicks, 0, 'child offsets alone are not screen coordinates')
    t:frame({mouse_events = t:click(120, 92)}, draw)
    t:equal(clicks, 1)
end)

case('parent rotation transforms child hit bounds and local coordinates', function(t)
    local clicks = 0
    local function draw(ugui)
        panel(ugui, {x = 100, y = 100, w = 100, h = 100, rotate_z = math.pi / 2}, function()
            panel(ugui, {uid = 200, x = 10, y = 20, w = 30, h = 20,
                onclick = function(e)
                    clicks = clicks + 1
                    t:equal(e.target.uid, 200)
                    assert(math.abs(e.position.x - 5) < 1e-9)
                    assert(math.abs(e.position.y - 7) < 1e-9)
                end})
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(115, 127)}, draw)
    t:equal(clicks, 0, 'unrotated child bounds must not receive the click')
    t:frame({mouse_events = t:click(173, 115)}, draw)
    t:equal(clicks, 1)
end)

case('a pressed panel receives release outside without synthesizing a click', function(t)
    local events = {}
    local function draw(ugui)
        panel(ugui, {
            onmousedown = function(e) events[#events + 1] = e.type end,
            onmouseup = function(e)
                events[#events + 1] = e.type
                t:equal(e.target.uid, 100)
                t:equal(e.position.x, 180)
                t:equal(e.position.y, 130)
            end,
            onclick = function(e) events[#events + 1] = e.type end,
        })
    end
    t:frame(draw)
    t:frame({mouse_events = {t:down(35, 35)}}, draw)
    t:equal(table.concat(events, ','), 'mousedown')
    t:frame({mouse_position = {x = 200, y = 150}}, draw)
    t:frame({mouse_events = {t:up(200, 150)}}, draw)
    t:equal(table.concat(events, ','), 'mousedown,mouseup')
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
