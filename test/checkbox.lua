--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('checkbox')
local case = suite.case

local function checkbox(ugui, overrides, children)
    local props = {uid = 100, x = 20, y = 20, w = 160, h = 32, text = 'Remember me'}
    for key, value in pairs(overrides or {}) do props[key] = value end
    return ugui.checkbox(props, children)
end

case('toggles on and off through its label and persists with caller feedback', function(t)
    local checked
    local function draw(ugui)
        checked = checkbox(ugui, {checked = checked})
        return checked
    end
    t:equal(t:frame(draw), false)
    for _, expected in ipairs({true, false, true, false}) do
        t:equal(t:frame({mouse_events = t:click(70, 36)}, draw), not expected)
        t:equal(t:frame(draw), expected)
        t:equal(t:frame(draw), expected)
        t:equal(t:frame(draw), expected)
    end
end)

case('toggles with spacebar while keyboard focused', function(t)
    local checked = false
    local function draw(ugui)
        checked = checkbox(ugui, {checked = checked})
        return checked
    end
    t:equal(t:frame(draw), false)
    t:frame({mouse_events = t:click(70, 36)}, draw)
    t:equal(t:frame(draw), true)
    t:equal(t:frame({key_events = {t.host.key_event('space', true)}}, draw), true)
    t:equal(t:frame(draw), false)
    t:equal(t:frame({key_events = {t.host.key_event('space', false)}}, draw), false)
    t:equal(t:frame({key_events = {t.host.key_event('space', true)}}, draw), false)
    t:equal(t:frame(draw), true)
end)

case('waits for indicator release without toggling repeatedly while held', function(t)
    local checked = true
    local function draw(ugui)
        checked = checkbox(ugui, {checked = checked, checkbox_indicator_max_size = 24})
        return checked
    end
    t:equal(t:frame(draw), true)
    t:equal(t:frame({mouse_events = {t:down(30, 36)}}, draw), true)
    t:equal(t:frame(draw), true)
    t:equal(t:frame(draw), true)
    t:equal(t:frame({mouse_events = {t:up(30, 36)}}, draw), true)
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
end)

case('honors externally supplied checked changes after a user toggle', function(t)
    local supplied = false
    local function draw(ugui) return checkbox(ugui, {checked = supplied}) end
    t:equal(t:frame(draw), false)
    supplied = true
    t:equal(t:frame(draw), true)
    t:equal(t:frame({mouse_events = t:click(70, 36)}, draw), true)
    t:equal(t:frame(draw), false)
    supplied = false
    t:equal(t:frame(draw), false)
    supplied = true
    t:equal(t:frame(draw), true)
    supplied = nil
    t:equal(t:frame(draw), false)
end)

case('ignores non-primary clicks in either checked state', function(t)
    local checked = false
    local function draw(ugui)
        checked = checkbox(ugui, {checked = checked})
        return checked
    end
    for _, initial in ipairs({false, true}) do
        checked = initial
        t:equal(t:frame(draw), initial)
        for _, button in ipairs({1, 2}) do
            t:equal(t:frame({mouse_events = t:click(70, 36, button)}, draw), initial)
            t:equal(t:frame(draw), initial)
            t:equal(t:frame(draw), initial)
        end
    end
end)

case('two complete clicks in one frame cancel each other', function(t)
    local checked = false
    local function draw(ugui)
        checked = checkbox(ugui, {checked = checked})
        return checked
    end
    t:equal(t:frame(draw), false)
    t:equal(t:frame({mouse_events = {
        t:down(70, 36), t:up(70, 36), t:down(70, 36), t:up(70, 36),
    }}, draw), false)
    t:equal(t:frame(draw), false)
    t:equal(t:frame(draw), false)
    t:frame({mouse_events = t:click(70, 36)}, draw)
    t:equal(t:frame(draw), true)
end)

case('custom text children replace the default label and still toggle the checkbox', function(t)
    local checked = false
    local function draw(ugui)
        checked = checkbox(ugui, {checked = checked, text = 'Replaced text'}, function()
            ugui.label({uid = 1000, w = 120, h = 32, text = 'Custom text'})
        end)
        return checked
    end
    t:equal(t:frame(draw), false)
    local custom_drawn = false
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == 'printf' then
            local text = drawing.args[1]
            assert(text ~= 'Replaced text', 'custom children must replace the default label')
            custom_drawn = custom_drawn or text == 'Custom text'
        end
    end
    assert(custom_drawn, 'the real host painter must render the custom text')
    t:equal(t:frame({mouse_events = t:click(70, 36)}, draw), false)
    t:equal(t:frame(draw), true)
    t:equal(t:frame(draw), true)
    t:frame({mouse_events = t:click(70, 36)}, draw)
    t:equal(t:frame(draw), false)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
