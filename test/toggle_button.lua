--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('toggle_button')
local case = suite.case

local function toggle_button(ugui, overrides, fn)
    local props = {uid = 100, x = 20, y = 20, w = 120, h = 32, text = 'Toggle me'}
    for key, value in pairs(overrides or {}) do props[key] = value end
    return ugui.toggle_button(props, fn)
end

case('toggles on and off and persists when the returned state is supplied', function(t)
    local checked = false
    local function draw(ugui)
        checked = toggle_button(ugui, {is_checked = checked})
        return checked
    end
    t:equal(t:frame(draw), false)
    for _, expected in ipairs({true, false, true, false}) do
        t:equal(t:frame({mouse_events = t:click(30, 30)}, draw), not expected)
        t:equal(t:frame(draw), expected)
        t:equal(t:frame(draw), expected)
        t:equal(t:frame(draw), expected)
    end
end)

case('toggles with the spacebar while focused', function(t)
    local checked = false
    local function draw(ugui)
        checked = toggle_button(ugui, {is_checked = checked})
        return checked
    end

    t:equal(t:frame({mouse_events = t:click(30, 30)}, draw), false)
    t:equal(t:frame(draw), true)
    t:equal(t:frame({key_events = {
        t.host.key_event('space', true),
        t.host.key_event('space', false),
    }}, draw), true)
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
end)

case('starts checked and persists unchecked after a click', function(t)
    local checked = true
    local function draw(ugui)
        checked = toggle_button(ugui, {is_checked = checked})
        return checked
    end
    t:equal(t:frame(draw), true)
    t:equal(t:frame(draw), true)
    t:equal(t:frame({mouse_events = t:click(30, 30)}, draw), true)
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
end)

case('honors supplied state changes after a click result has been consumed', function(t)
    local checked = false
    local function draw(ugui)
        checked = toggle_button(ugui, {is_checked = checked})
        return checked
    end
    t:equal(t:frame({mouse_events = t:click(30, 30)}, draw), false)
    t:equal(t:frame(draw), true)
    t:equal(t:frame(draw), true)
    checked = false
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
    checked = true
    t:equal(t:frame(draw), true)
    t:equal(t:frame({mouse_events = t:click(30, 30)}, draw), true)
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
end)

case('keeps its checked state while held and toggles once after release', function(t)
    local checked = true
    local function draw(ugui)
        checked = toggle_button(ugui, {is_checked = checked})
        return checked
    end
    t:equal(t:frame({mouse_events = {t:down(30, 30)}}, draw), true)
    t:equal(t:frame(draw), true)
    t:equal(t:frame(draw), true)
    t:equal(t:frame({mouse_events = {t:up(30, 30)}}, draw), true)
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
end)

case('non-primary clicks preserve both unchecked and checked states', function(t)
    local checked = false
    local function draw(ugui)
        checked = toggle_button(ugui, {is_checked = checked})
        return checked
    end
    for _, expected in ipairs({false, true}) do
        checked = expected
        t:equal(t:frame(draw), expected)
        for _, button in ipairs({1, 2}) do
            t:equal(t:frame({mouse_events = t:click(30, 30, button)}, draw), expected)
            t:equal(t:frame(draw), expected)
            t:equal(t:frame(draw), expected)
        end
    end
end)

case('custom child slots preserve toggling and checked state persistence', function(t)
    local checked = false
    local function draw(ugui)
        checked = toggle_button(ugui, {is_checked = checked, text = ''}, function()
            ugui.label({uid = 200, x = 4, y = 4, text = 'Child slot'})
        end)
        return checked
    end
    for _, expected in ipairs({true, false}) do
        t:equal(t:frame({mouse_events = t:click(30, 30)}, draw), not expected)
        t:equal(t:frame(draw), expected)
        t:equal(t:frame(draw), expected)
        t:equal(t:frame(draw), expected)
    end
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
