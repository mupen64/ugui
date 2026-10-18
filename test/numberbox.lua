--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('numberbox')
local case = suite.case

local function editor(t, initial, overrides)
    local value = initial
    local function draw(ugui)
        local props = {uid = 100, x = 20, y = 20, w = 200, h = 32, places = 4}
        for key, item in pairs(overrides or {}) do props[key] = item end
        props.value = value
        local meta
        value, meta = ugui.numberbox(props)
        return value, meta
    end
    local function frame(input)
        return t:frame(input or {}, draw)
    end
    local function input(events)
        frame(events)
        return frame()
    end
    local function key(name, options)
        return input({key_events = {
            t.host.key_event(name, true, options),
            t.host.key_event(name, false, options),
        }})
    end
    local function type_text(text)
        return input({key_events = {{text = text}}})
    end
    t:equal(frame(), initial)
    return frame, input, key, type_text
end

case('typing replaces digits advances selection and truncates at the last place', function(t)
    local frame, input, _, type_text = editor(t, 1234)
    input({mouse_events = t:click(21, 30)})
    t:equal(type_text('56'), 5634)
    t:equal(type_text('789'), 5678)
    t:equal(type_text('9'), 5679)
    t:equal(frame(), 5679)
    t:equal(frame(), 5679)
end)

case('clicking a displayed padded digit selects that place for replacement', function(t)
    local frame, input, _, type_text = editor(t, 12)
    input({mouse_events = t:click(114.6, 30)})
    t:equal(type_text('7'), 712)
    input({mouse_events = t:click(125.4, 30)})
    t:equal(type_text('8'), 782)
    input({mouse_events = t:click(219, 30)})
    t:equal(type_text('5'), 785)
    input({mouse_events = t:click(21, 30)})
    t:equal(type_text('9'), 9785)
    t:equal(frame(), 9785)
end)

case('left and right navigation stop at the first and last digit', function(t)
    local _, input, key, type_text = editor(t, 1234)
    input({mouse_events = t:click(21, 30)})
    t:equal(key('left'), 1234)
    t:equal(type_text('5'), 5234)
    key('right')
    key('right')
    key('right')
    t:equal(type_text('6'), 5236)
    key('left')
    t:equal(type_text('7'), 5276)
end)

case('up and down carry borrow and wrap within the configured places', function(t)
    local frame, input, key = editor(t, 9999)
    input({mouse_events = t:click(219, 30)})
    t:equal(key('up'), 0)
    t:equal(key('down'), 9999)
    key('left')
    t:equal(key('up'), 9)
    t:equal(key('down'), 9999)
    t:equal(frame(), 9999)
end)

case('rejects nondigit text without changing the value or selected digit', function(t)
    local _, input, _, type_text = editor(t, 1234)
    input({mouse_events = t:click(114.6, 30)})
    for _, text in ipairs({'x', '5x', '-7', '1.5', ' 8', ''}) do
        t:equal(type_text(text), 1234, 'rejects ' .. string.format('%q', text))
    end
    t:equal(type_text('0'), 1034)
end)

case('wheel edits the selected digit only while focused and uses vertical delta', function(t)
    local frame, input = editor(t, 1234)
    local function wheel(x, y)
        return input({mouse_events = {t.host.wheel_event(114.6, 30, x, y)}})
    end
    t:equal(wheel(0, 1), 1234)
    input({mouse_events = t:click(114.6, 30)})
    t:equal(wheel(0, 2), 1334)
    t:equal(wheel(0, -1), 1234)
    t:equal(wheel(3, 0), 1234)
    input({mouse_events = t:click(300, 100)})
    t:equal(wheel(0, 1), 1234)
    t:equal(frame(), 1234)
end)

case('sign button toggles the sign and digit edits preserve a negative value', function(t)
    local frame, input, key, type_text = editor(t, 1234, {show_negative = true})
    t:equal(input({mouse_events = t:click(30, 30)}), -1234)
    input({mouse_events = t:click(51, 30)})
    t:equal(type_text('5'), -5234)
    t:equal(key('up'), -5334)
    t:equal(input({mouse_events = {t.host.wheel_event(130, 30, 0, -1)}}), -5234)
    t:equal(input({mouse_events = t:click(30, 30)}), 5234)
    t:equal(frame(), 5234)
    t:equal(input({mouse_events = t:click(30, 30)}), -5234)
    t:equal(frame(), -5234)
end)

case('control C copies only the selected magnitude digit without editing', function(t)
    local frame, input, key = editor(t, -12)
    input({mouse_events = t:click(21, 30)})
    t:equal(key('c', {ctrl = true}), -12)
    t:equal(t.env.clipboard.get('text'), '0')
    key('right')
    key('right')
    t:equal(key('c', {ctrl = true}), -12)
    t:equal(t.env.clipboard.get('text'), '1')
    key('right')
    t:equal(key('c', {ctrl = true}), -12)
    t:equal(t.env.clipboard.get('text'), '2')
    t:equal(frame(), -12)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
