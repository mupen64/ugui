--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('button')
local case = suite.case

local function button(ugui, overrides)
    local props = {uid = 100, x = 20, y = 20, w = 120, h = 32, text = 'Click me'}
    for key, value in pairs(overrides or {}) do props[key] = value end
    return ugui.button(props)
end

case('returns true once on the frame after a click', function(t)
    assert(not t:frame({mouse_events = t:click(30, 30)}, button))
    assert(t:frame(button))
    assert(not t:frame(button))
    assert(not t:frame(button))
end)

case('activates with space when focused', function(t)
    t:frame(button)
    t:frame({mouse_events = t:click(30, 30)}, button)
    assert(t:frame(button))
    assert(not t:frame({key_events = {t.host.key_event('space', true)}}, button))
    assert(t:frame(button))
    assert(not t:frame(button))
end)

case('shows active visual state while space is held', function(t)
    local function visual(input)
        local control
        t:frame(input or {}, function(ugui)
            button(ugui)
            control = assert(ugui.internal.find_node(100)).control
        end)
        return t.ugui.get_visual_state(control)
    end
    visual()
    visual({mouse_events = t:click(30, 30)})
    t:equal(visual({mouse_position = {x = 200, y = 200},
        key_events = {t.host.key_event('space', true)}}), t.ugui.visual_states.active)
    t:equal(visual(), t.ugui.visual_states.active)
    t:equal(visual({mouse_position = {x = 30, y = 30}}), t.ugui.visual_states.hovered)
    t:equal(visual({key_events = {t.host.key_event('space', false)}}), t.ugui.visual_states.hovered)
end)

case('does not activate while held and activates on release', function(t)
    assert(not t:frame({mouse_events = {t:down(30, 30)}}, button))
    assert(not t:frame(button))
    assert(not t:frame(button))
    assert(not t:frame({mouse_events = {t:up(30, 30)}}, button))
    assert(t:frame(button))
    assert(not t:frame(button))
end)

case('ignores a release without a preceding press', function(t)
    t:frame({mouse_events = {t:up(30, 30)}}, button)
    assert(not t:frame(button))
end)

case('ignores a click outside its bounds', function(t)
    t:frame({mouse_events = t:click(200, 100)}, button)
    assert(not t:frame(button))
end)

case('does not activate when pressed outside and released inside', function(t)
    t:frame({mouse_events = {t:down(200, 100)}}, button)
    t:frame({mouse_events = {t:up(30, 30)}}, button)
    assert(not t:frame(button))
end)

case('does not activate when released outside', function(t)
    t:frame({mouse_events = {t:down(30, 30)}}, button)
    t:frame({mouse_position = {x = 200, y = 100}}, button)
    t:frame({mouse_events = {t:up(200, 100)}}, button)
    assert(not t:frame(button))
end)

case('can activate after dragging out and back before release', function(t)
    t:frame({mouse_events = {t:down(30, 30)}}, button)
    t:frame({mouse_position = {x = 200, y = 100}}, button)
    t:frame({mouse_position = {x = 30, y = 30}}, button)
    t:frame({mouse_events = {t:up(30, 30)}}, button)
    assert(t:frame(button))
end)

case('can be clicked again after its pulse clears', function(t)
    for _ = 1, 3 do
        assert(not t:frame({mouse_events = t:click(30, 30)}, button))
        assert(t:frame(button))
        assert(not t:frame(button))
    end
end)


case('autosized text buttons can be clicked', function(t)
    local function draw(ugui)
        return button(ugui, {w = ugui.auto(), h = ugui.auto(), p = 8})
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(t:frame(draw))
    assert(t.host.stats.calls.printf, 'real host painter must render the label')
end)

case('custom child slots preserve button activation', function(t)
    local function draw(ugui)
        return ugui.button({uid = 100, x = 20, y = 20, w = 120, h = 32, text = ''}, function()
            ugui.label({uid = 200, x = 4, y = 4, text = 'Child slot'})
        end)
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(t:frame(draw))
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
