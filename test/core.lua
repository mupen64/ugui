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

case('unit arithmetic preserves numeric components and operands', function(t)
    local u = t.ugui
    local pixels, percent = u.px(12), u.pct(0.25)
    local cases = {
        {pixels, 12}, {percent, 160},
        {pixels + percent, 172}, {percent - pixels, 148},
        {pixels + 3, 15}, {3 + pixels, 15}, {20 - pixels, 8},
        {percent * 2, 320}, {2 * percent, 320}, {pixels / 2, 6},
        {percent * pixels, 3}, {pixels * percent, 3},
    }
    t:frame(function()
        for _, spec in ipairs(cases) do
            t:equal(u._prepare_dimension({w = spec[1]}, 'w'), spec[2])
        end
        t:equal(u._prepare_dimension({w = pixels}, 'w'), 12)
        t:equal(u._prepare_dimension({w = percent}, 'w'), 160)
    end)
end)

case('unit alignment and auto offsets resolve without public fields', function(t)
    local u = t.ugui
    t:equal(u.auto(), u.auto(), 'auto remains a singleton')
    for _, unit in ipairs({u.px(1), u.pct(0.5), u.align(0.5), u.auto()}) do
        t:equal(unit.pixels, nil)
        t:equal(unit.percent, nil)
        t:equal(unit.align, nil)
        t:equal(unit.auto, nil)
    end
    local control = {
        uid = 100, x = u.align(0.5) * 2 / 2 + u.pct(0.1) - u.px(3), y = 0,
        w = u.auto() + u.px(10), h = u.auto() - 2,
        measure = function() return {x = 40, y = 20} end,
    }
    t:frame(function() u.panel(control) end)
    local rect = u.internal.control_data[control._uid].render_rect
    t:equal(rect.width, 50)
    t:equal(rect.height, 18)
    t:equal(rect.x, 356)
end)

case('unit arithmetic rejects invalid auto and alignment operations', function(t)
    local u = t.ugui
    for _, operation in ipairs({
        function() return u.auto() + u.auto() end,
        function() return u.px(1) - u.auto() end,
        function() return u.auto() * 2 end,
        function() return u.auto() / 2 end,
        function() return u.align(0) * u.px(10) end,
        function() return u.px(10) * u.px(20) end,
        function() return u.px(10) / 0 end,
        function() return 2 / u.px(10) end,
    }) do
        local ok = pcall(operation)
        t:equal(ok, false)
    end
end)

case('visual state hook supplies the base state without bypassing core overrides', function(t)
    local ugui = t.ugui
    local internal, states = ugui.internal, ugui.visual_states
    local control = {uid = 100, _uid = '100'}
    local data = {ugui_enabled = true}
    internal.control_data[control._uid] = data
    t:equal(ugui.get_visual_state(control), states.normal)

    control.override_visual_state = function(params)
        t:equal(params.control, control)
        t:equal(params.data, data)
        t:equal(params.visual_state, states.normal)
        params.visual_state = states.active
    end
    t:equal(ugui.get_visual_state(control), states.active)
    internal.hovered_node = {control = control}
    t:equal(ugui.get_visual_state(control), states.hovered)

    internal.mouse_captured_control = control._uid
    t:equal(ugui.get_visual_state(control), states.active)
    data.ugui_enabled = false
    t:equal(ugui.get_visual_state(control), states.disabled)

    internal.control_data[control._uid] = nil
    control.override_visual_state = function() error('missing data must not invoke the hook') end
    t:equal(ugui.get_visual_state(control), states.disabled)
end)

case('keyboard-active controls provide their visual state through hooks', function(t)
    local ugui = t.ugui
    for _, name in ipairs({'button', 'carrousel_button', 'checkbox', 'combobox', 'toggle_button', 'trackbar'}) do
        local base = ugui[name .. '_base']
        local params = {control = {}, data = {}, visual_state = ugui.visual_states.normal}
        base.override_visual_state(params)
        t:equal(params.visual_state, ugui.visual_states.normal, name)
        params.data.keyboard_active = true
        base.override_visual_state(params)
        t:equal(params.visual_state, ugui.visual_states.active, name)
        params.data.keyboard_active = false
        params.visual_state = ugui.visual_states.normal
        base.override_visual_state(params)
        t:equal(params.visual_state, ugui.visual_states.normal, name)
    end
end)

case('visual state hook can leave the default base state unchanged', function(t)
    local ugui = t.ugui
    local control = {uid = 100, _uid = '100', override_visual_state = function() end}
    ugui.internal.control_data[control._uid] = {ugui_enabled = true}
    t:equal(ugui.get_visual_state(control), ugui.visual_states.normal)
end)

case('deep_merge_direct matches deep_merge and preserves destination tables', function(t)
    local internal = t.ugui.internal
    local base = {
        default = 10, enabled = true, scalar = 12,
        nested = {default = 20, enabled = true, deeper = {value = 30}},
        missing = {deeper = {value = 40}},
        layout = {direction = 'horizontal', gap = 5},
    }
    local extra = {value = 50}
    local override = {
        enabled = false, scalar = {value = 60},
        nested = {enabled = false}, extra = extra,
        layout = {direction = 'vertical'},
    }
    local nested, scalar, layout = override.nested, override.scalar, override.layout
    local expected = internal.deep_merge(base, override)
    t:equal(select('#', internal.deep_merge_direct(base, override)), 0)
    local function equal_tables(actual, wanted)
        for key, value in pairs(wanted) do
            if type(value) == 'table' then
                t:equal(type(actual[key]), 'table')
                equal_tables(actual[key], value)
            else
                t:equal(actual[key], value)
            end
        end
        for key in pairs(actual) do assert(wanted[key] ~= nil, 'unexpected merged key') end
    end
    equal_tables(override, expected)
    t:equal(override.nested, nested)
    t:equal(override.scalar, scalar)
    t:equal(override.layout, layout)
    t:equal(override.extra, extra)
    assert(override.missing ~= base.missing)
    assert(override.missing.deeper ~= base.missing.deeper)
    assert(override.nested.deeper ~= base.nested.deeper)
    override.missing.deeper.value = 99
    t:equal(base.missing.deeper.value, 40)
    t:equal(base.nested.enabled, true)
    t:equal(base.nested.extra, nil)
end)

case('deep_merge_direct preserves layout replacement and scalar overrides', function(t)
    local internal = t.ugui.internal
    local layout = {gap = 5}
    local base = {layout = layout, nested = {layout = layout}, value = {default = 10}}
    for _, override in ipairs({{}, {layout = false}, {layout = 0}, {layout = 'custom'}}) do
        local expected = internal.deep_merge(base, override)
        internal.deep_merge_direct(base, override)
        t:equal(override.layout, expected.layout)
        t:equal(override.nested.layout, layout)
    end
    local override = {value = false}
    internal.deep_merge_direct(base, override)
    t:equal(override.value, false)
    local empty = {}
    internal.deep_merge_direct({}, empty)
    t:equal(next(empty), nil)
end)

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

case('sibling-local UIDs isolate state, event targets and focus', function(t)
    local clicks, children = {}, {}
    local function draw(ugui)
        for index = 1, 2 do
            panel(ugui, {uid = index, x = (index - 1) * 150, y = 0, w = 120, h = 80}, function()
                local child = {uid = 0, x = 5, y = 5, w = 60, h = 40,
                    onclick = function(e) clicks[#clicks + 1] = e.target._uid end}
                child.logic = function(control) children[index] = control end
                panel(ugui, child)
            end)
        end
    end
    t:frame(draw)
    t:equal(children[1].uid, 0)
    t:equal(children[1]._uid, '1/0')
    t:equal(children[2]._uid, '2/0')
    assert(t.ugui.internal.control_data['1/0'] ~= t.ugui.internal.control_data['2/0'])
    t:frame({mouse_events = t:click(15, 15)}, draw)
    t:frame({mouse_events = t:click(165, 15)}, draw)
    t:equal(table.concat(clicks, ','), '1/0,2/0')
    t:equal(t.ugui.internal.focused_control, '2/0')
end)

case('duplicate sibling IDs and reused placement tables are rejected', function(t)
    t:frame(function(ugui)
        panel(ugui, {uid = 1}, function()
            panel(ugui, {uid = 0})
            local ok = pcall(panel, ugui, {uid = 0})
            t:equal(ok, false)
        end)
        local shared = {uid = 2}
        ugui.internal.control(shared, 'panel')
        local ok, message = pcall(ugui.internal.control, shared, 'panel')
        t:equal(ok, false)
        assert(message:find('same control table', 1, true))
    end)
end)

case('private child IDs do not consume adjacent public sibling IDs', function(t)
    t:frame(function(ugui)
        panel(ugui, {uid = 10, x_overflow = 'scroll', y_overflow = 'scroll'}, function()
            panel(ugui, {uid = 0, w = 300, h = 200})
        end)
        panel(ugui, {uid = 11})
        panel(ugui, {uid = 12})
    end)
    assert(t.ugui.internal.control_data['10/-1'])
    assert(t.ugui.internal.control_data['10/-2'])
    assert(t.ugui.internal.control_data[11])
    assert(t.ugui.internal.control_data[12])
end)

case('translation and scale compose with rotation for local event positions', function(t)
    local clicks = 0
    local function draw(ugui)
        panel(ugui, {uid = 1, x = 100, y = 100, w = 100, h = 100,
            tx = 20, ty = 10, sx = 2, sy = 3, rotate_z = math.pi / 2}, function()
            panel(ugui, {uid = 0, x = 10, y = 20, w = 30, h = 20,
                onclick = function(e)
                    clicks = clicks + 1
                    assert(math.abs(e.position.x - 5) < 1e-9)
                    assert(math.abs(e.position.y - 7) < 1e-9)
                end})
        end)
    end
    -- Local layout point (115,127), rotated about (150,150), scaled then translated.
    t:frame(draw)
    t:frame({mouse_events = t:click(216, 55)}, draw)
    t:equal(clicks, 1)
    t:equal(t.ugui.internal.control_data['1/0'].render_rect.x, 110,
        'visual transforms must not change layout bounds')
end)

case('negative scale is hittable and zero scale suppresses descendants', function(t)
    local clicks, scale = 0, -1
    local function draw(ugui)
        panel(ugui, {uid = 1, x = 100, y = 100, w = 100, h = 100, sx = scale}, function()
            panel(ugui, {uid = 0, x = 10, y = 20, w = 30, h = 20,
                onclick = function() clicks = clicks + 1 end})
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(185, 127)}, draw)
    t:equal(clicks, 1)
    scale = 0
    t:frame({mouse_events = t:click(115, 127)}, draw)
    t:equal(clicks, 1)
end)

case('overflow resolves mutually dependent bars and clips content to viewport', function(t)
    local clicks = 0
    local function draw(ugui)
        panel(ugui, {uid = 1, x = 0, y = 0, w = 100, h = 100,
            x_overflow = ugui.overflow.scroll, y_overflow = ugui.overflow.scroll}, function()
            panel(ugui, {uid = 0, x = 0, y = 0, w = 90, h = 200,
                onclick = function() clicks = clicks + 1 end})
        end)
    end
    t:frame(draw)
    local data = t.ugui.internal.control_data[1]
    t:equal(data.ugui_scroll_has_x, true)
    t:equal(data.ugui_scroll_has_y, true)
    t:frame({mouse_events = t:click(85, 40)}, draw)
    t:equal(clicks, 0, 'the scrollbar strip is not part of the content viewport')
end)

case('clipped descendants do not enlarge an ancestor scroll range', function(t)
    t:frame(function(ugui)
        panel(ugui, {uid = 1, x = 0, y = 0, w = 100, h = 100, y_overflow = 'scroll'}, function()
            panel(ugui, {uid = 0, x = 0, y = 0, w = 50, h = 50, y_overflow = 'clip'}, function()
                panel(ugui, {uid = 0, x = 0, y = 0, w = 40, h = 300})
            end)
        end)
    end)
    t:equal(t.ugui.internal.control_data[1].ugui_scroll_has_y, false)
end)

case('transitions retain exit visuals without input, layout or placement callbacks', function(t)
    local draws, placements, clicks = 0, 0, 0
    local transition = t.ugui.transition.fade({duration = 1, easing = t.ugui.easing.linear})
    local function draw(ugui)
        placements = placements + 1
        panel(ugui, {uid = 1, x = 0, y = 0, w = 100, h = 100, transition = transition,
            draw = function() draws = draws + 1 end,
            onclick = function() clicks = clicks + 1 end})
    end
    t:frame({time = 0}, draw)
    t:frame({time = 1}, draw)
    t:frame({time = 1}, function() end)
    t:frame({time = 1.5, mouse_events = t:click(20, 20)}, function() end)
    t:equal(placements, 2)
    t:equal(draws, 4)
    t:equal(clicks, 0)
    t:frame({time = 2}, function() end)
    t:equal(draws, 4)
end)

case('reappearing transitions reverse from displayed opacity', function(t)
    local opacity
    local transition = t.ugui.transition.fade({duration = 1, easing = t.ugui.easing.linear})
    local function draw(ugui)
        panel(ugui, {uid = 1, transition = transition,
            draw = function(control) opacity = control._t_opacity end})
    end
    t:frame({time = 0}, draw)
    t:frame({time = 1}, draw)
    t:frame({time = 1}, function() end)
    t:frame({time = 1.5}, function() end)
    t:equal(opacity, 0.5)
    t:frame({time = 1.5}, draw)
    t:equal(opacity, 0.5)
    t:frame({time = 2.5}, draw)
    t:equal(opacity, 1)
end)

case('retained exits stay outside auto layout and follow surviving parents', function(t)
    local child_x
    local transition = t.ugui.transition.fade({duration = 1})
    local function draw(ugui, visible, x)
        panel(ugui, {uid = 1, x = x, y = 0, w = ugui.auto(), h = ugui.auto()}, function()
            if visible then
                panel(ugui, {uid = 0, x = 10, y = 10, w = 50, h = 50, transition = transition,
                    draw = function(_, data) child_x = data.render_rect.x end})
            end
        end)
    end
    t:frame({time = 0}, function(ugui) draw(ugui, true, 0) end)
    t:frame({time = 1}, function(ugui) draw(ugui, true, 0) end)
    t:frame({time = 1}, function(ugui) draw(ugui, false, 100) end)
    t:equal(t.ugui.internal.control_data[1].render_rect.width, 0)
    t:equal(child_x, 110)
end)

case('reduced motion disables transitions and retained exits', function(t)
    local draws = 0
    t.ugui.PREFERS_REDUCED_MOTION = true
    local transition = t.ugui.transition.fly({duration = 1})
    t:frame({time = 0}, function(ugui)
        panel(ugui, {uid = 1, transition = transition, draw = function(control)
            draws = draws + 1
            t:equal(control._t_opacity, nil)
            t:equal(control._t_tx, nil)
            t:equal(control._t_ty, nil)
        end})
    end)
    t:frame({time = 0.5}, function() end)
    t:equal(draws, 1)
end)

case('transformed clipping uses the same local space as child hit tests', function(t)
    local clicks = 0
    local function draw(ugui)
        panel(ugui, {uid = 1, x = 100, y = 100, w = 100, h = 100,
            sx = -2, sy = 2, tx = 10, y_overflow = 'clip'}, function()
            panel(ugui, {uid = 0, x = 20, y = 80, w = 30, h = 60,
                onclick = function() clicks = clicks + 1 end})
        end)
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(200, 230)}, draw)
    t:equal(clicks, 1)
    t:frame({mouse_events = t:click(200, 270)}, draw)
    t:equal(clicks, 1, 'the transformed parent clips the overflow portion')
end)

case('automatic scrollbars stay outside flex layout', function(t)
    local function draw(ugui)
        panel(ugui, {uid = 1, x = 0, y = 0, w = 100, h = 100,
            layout = ugui.flex():gap(10), y_overflow = 'scroll'}, function()
            panel(ugui, {uid = 0, x = 0, y = 0, w = 20, h = 200})
        end)
    end
    t:frame(draw)
    t:frame(draw)
    t:equal(t.ugui.internal.control_data['1/0'].render_rect.x, 0)
    t:equal(t.ugui.internal.control_data['1/0'].render_rect.width, 20)
end)

local function painted_alpha(t, red, green, blue)
    for _, drawing in ipairs(t.host.drawings) do
        local color = drawing.color
        if drawing.kind == 'rectangle' and color[1] == red and color[2] == green and color[3] == blue then
            return color[4]
        end
    end
    error('Expected a painted rectangle with the requested color')
end

case('parent fade multiplies ordinary child opacity without repeating ordinary inheritance', function(t)
    local transition = t.ugui.transition.fade({duration = 1, easing = t.ugui.easing.linear})
    local function draw(ugui)
        panel(ugui, {uid = 1, fill = '#00FF00', transition = transition}, function()
            panel(ugui, {uid = 0, opacity = 0.5, fill = '#FF0000'}, function()
                panel(ugui, {uid = 0, opacity = 0.5, fill = '#0000FF'})
            end)
        end)
    end
    t:frame({time = 0}, draw)
    t:frame({time = 0.5}, draw)
    t:equal(painted_alpha(t, 0, 1, 0), 0.5)
    t:equal(painted_alpha(t, 1, 0, 0), 0.25)
    t:equal(painted_alpha(t, 0, 0, 1), 0.25, 'ordinary child opacity is a limit, not another multiplier')
    t:frame({time = 1}, draw)
    t:equal(painted_alpha(t, 1, 0, 0), 0.5)
    t:equal(painted_alpha(t, 0, 0, 1), 0.5)
end)

case('nested fades multiply transition inheritance once per ancestor', function(t)
    local transition = t.ugui.transition.fade({duration = 1, easing = t.ugui.easing.linear})
    local function draw(ugui)
        panel(ugui, {uid = 1, fill = '#00FF00', transition = transition}, function()
            panel(ugui, {uid = 0, fill = '#FF0000', transition = transition}, function()
                panel(ugui, {uid = 0, opacity = 0.5, fill = '#0000FF'})
            end)
        end)
    end
    t:frame({time = 0}, draw)
    t:frame({time = 0.5}, draw)
    t:equal(painted_alpha(t, 1, 0, 0), 0.25)
    t:equal(painted_alpha(t, 0, 0, 1), 0.125)
end)

case('ordinary opacity inheritance remains a minimum without transitions', function(t)
    t:frame(function(ugui)
        panel(ugui, {uid = 1, opacity = 0.5, fill = '#00FF00'}, function()
            panel(ugui, {uid = 0, opacity = 0.5, fill = '#FF0000'}, function()
                panel(ugui, {uid = 0, opacity = 0.75, fill = '#0000FF'})
            end)
        end)
    end)
    t:equal(painted_alpha(t, 0, 1, 0), 0.5)
    t:equal(painted_alpha(t, 1, 0, 0), 0.5)
    t:equal(painted_alpha(t, 0, 0, 1), 0.5)
end)

for _, axis in ipairs({'x', 'y'}) do
    for _, initial_scroll in ipairs({0, 10}) do
        case('retained exits follow parent ' .. axis .. ' scrolling from offset ' .. initial_scroll, function(t)
            local child_position
            local visible, scroll = true, initial_scroll
            local transition = t.ugui.transition.fade({duration = 1})
            local function draw(ugui)
                panel(ugui, {uid = 1, x = 0, y = 0, w = 100, h = 100,
                    x_overflow = axis == 'x' and 'scroll' or nil,
                    y_overflow = axis == 'y' and 'scroll' or nil,
                    measure = function() return {x = axis == 'x' and 300 or 0, y = axis == 'y' and 300 or 0} end,
                    logic = function(_, data) data['ugui_scroll_' .. axis] = scroll / 200 end}, function()
                    if visible then
                        panel(ugui, {uid = 0, x = 50, y = 50, w = 20, h = 20, transition = transition,
                            draw = function(_, data) child_position = data.render_rect[axis] end})
                    end
                end)
            end
            t:frame({time = 0}, draw)
            t:frame({time = 1}, draw)
            t:equal(child_position, 50 - initial_scroll)
            visible, scroll = false, 20
            t:frame({time = 1}, draw)
            t:equal(child_position, 30)
            scroll = 40
            t:frame({time = 1.25}, draw)
            t:equal(child_position, 10)
            scroll = 0
            t:frame({time = 1.5}, draw)
            t:equal(child_position, 50, 'exit snapshots must retain unscrolled local geometry across frames')
        end)
    end
end

case('retained automatic scrollbars stay fixed when parent content scrolls', function(t)
    local bar_x, local_x
    local ugui = t.ugui
    local scrollbar = ugui.scrollbar
    local transition = ugui.transition.fade({duration = 1})
    ugui.scrollbar = function(control, ...)
        if control._ugui_scrollbar_owner_uid == 1 and control._ugui_scrollbar_axis == 'y' then
            control.out_transition = transition
            control.draw = function(current, data)
                bar_x, local_x = data.render_rect.x, current.rectangle.x
            end
        end
        return scrollbar(control, ...)
    end
    local show_y = true
    local function draw()
        panel(ugui, {uid = 1, x = 0, y = 0, w = 100, h = 100,
            x_overflow = 'scroll', y_overflow = show_y and 'scroll' or 'clip',
            measure = function() return {x = 300, y = 300} end,
            logic = function(_, data) data.ugui_scroll_x = show_y and 0 or 20 / 200 end})
    end
    t:frame({time = 0}, draw)
    local fixed_x = bar_x
    show_y = false
    t:frame({time = 0.25}, draw)
    assert(ugui.internal.control_data[1].ugui_scroll_x > 0, 'the surviving parent must have scrolled')
    t:equal(bar_x, fixed_x)
    t:equal(local_x, fixed_x)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
