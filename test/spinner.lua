--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('spinner')
local case = suite.case

local function spinner(t, overrides)
    local props = {uid = 100, x = 20, y = 20, w = 120, h = 40, value = 0}
    for key, value in pairs(overrides or {}) do props[key] = value end
    local f = {value = props.value}
    function f:frame(input)
        return t:frame(input, function(ugui)
            props.value = self.value
            local value, meta = ugui.spinner(props)
            self.value = value
            return value, meta
        end)
    end
    function f:click(x, y)
        self:frame({mouse_events = t:click(x, y)})
        return self:frame()
    end
    function f:wheel(x, y, dx, dy)
        self:frame({mouse_events = {t.host.wheel_event(x, y, dx, dy)}})
        return self:frame()
    end
    function f:replace(text)
        self:click(30, 30)
        self:frame({key_events = {
            t.host.key_event('a', true, {ctrl = true}),
            t.host.key_event('a', false, {ctrl = true}),
        }})
        self:frame()
        self:frame({key_events = {{text = text}}})
        return self:frame()
    end
    f:frame()
    return f
end

local function expect_text(t, text)
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == 'printf' and drawing.args[1] == text then return end
    end
    error('real host painter did not render ' .. string.format('%q', text))
end

case('vertical buttons step once on release and feed the value back across frames', function(t)
    local f = spinner(t, {value = 4})
    expect_text(t, '4')
    expect_text(t, '+')
    expect_text(t, '-')
    t:equal(f:frame({mouse_events = {t:down(147, 30)}}), 4)
    t:equal(f:frame(), 4)
    t:equal(f:frame(), 4)
    t:equal(f:frame({mouse_events = {t:up(147, 30)}}), 4)
    t:equal(f:frame(), 5)
    t:equal(f:frame(), 5)
    expect_text(t, '5')
    t:equal(f:click(147, 50), 4)
    t:equal(f:click(147, 50), 3)
    t:equal(f:frame(), 3)
    expect_text(t, '3')
end)

case('horizontal layout puts decrement before increment and honors button size', function(t)
    local f = spinner(t, {value = 10, increment = 3, is_horizontal = true, spinner_button_size = 24})
    t:equal(f:click(160, 50), 7)
    t:equal(f:click(185, 50), 10)
    t:equal(f:click(185, 50), 13)
    t:equal(f:frame(), 13)
    expect_text(t, '13')
end)

case('fractional steps cross zero without digit wrapping or a sign toggle', function(t)
    local f = spinner(t, {value = -0.5, increment = 0.25})
    t:equal(f:click(147, 30), -0.25)
    t:equal(f:click(147, 30), 0)
    t:equal(f:click(147, 30), 0.25)
    t:equal(f:click(147, 50), 0)
    t:equal(f:click(147, 50), -0.25)
    t:equal(f:frame(), -0.25)
    expect_text(t, '-0.25')
end)

case('button steps clamp overshoots at both bounds and can step away again', function(t)
    local f = spinner(t, {value = 4, increment = 3, minimum_value = -2, maximum_value = 5})
    t:equal(f:click(147, 30), 5)
    t:equal(f:click(147, 30), 5)
    t:equal(f:frame(), 5)
    t:equal(f:click(147, 50), 2)
    t:equal(f:click(147, 50), -1)
    t:equal(f:click(147, 50), -2)
    t:equal(f:click(147, 50), -2)
    t:equal(f:click(147, 30), 1)
    t:equal(f:frame(), 1)
end)

case('wheel steps only over the textbox and clamps at both bounds', function(t)
    local f = spinner(t, {value = 0, increment = 2, minimum_value = -3, maximum_value = 3})
    t:equal(f:wheel(30, 30, 0, 1), 2)
    t:equal(f:wheel(30, 30, 0, 1), 3)
    t:equal(f:wheel(30, 30, 0, 1), 3)
    t:equal(f:wheel(30, 30, 0, -1), 1)
    t:equal(f:wheel(30, 30, 0, -1), -1)
    t:equal(f:wheel(30, 30, 0, -1), -3)
    t:equal(f:wheel(30, 30, 0, -1), -3)
    t:equal(f:wheel(147, 30, 0, 1), -3)
    t:equal(f:wheel(300, 200, 0, 1), -3)
    t:equal(f:wheel(30, 30, 1, 0), -3)
    t:equal(f:wheel(30, 30, 0, 1), -1)
    t:equal(f:frame(), -1)
end)

case('arrow keys nudge the focused textbox by the increment and clamp to bounds', function(t)
    local f = spinner(t, {value = 1, increment = 0.5, minimum_value = 0, maximum_value = 2})
    f:click(30, 30)
    local function key(name)
        f:frame({key_events = {t.host.key_event(name, true)}})
        return f:frame()
    end
    t:equal(key('up'), 1.5)
    t:equal(key('up'), 2)
    t:equal(key('up'), 2)
    t:equal(key('down'), 1.5)
    t:equal(f:frame(), 1.5)
end)

case('textbox replacement accepts signed decimals and subsequent steps use the edit', function(t)
    local f = spinner(t, {value = 12, increment = 0.5})
    t:equal(f:replace('-3.25'), -3.25)
    t:equal(f:frame(), -3.25)
    expect_text(t, '-3.25')
    t:equal(f:click(147, 30), -2.75)
    t:equal(f:click(147, 50), -3.25)
    t:equal(f:replace('10.5'), 10.5)
    t:equal(f:wheel(30, 30, 0, -1), 10)
    t:equal(f:frame(), 10)
end)

case('edited numbers clamp while invalid and empty edits retain the last numeric value', function(t)
    local f = spinner(t, {value = 2, minimum_value = -5, maximum_value = 5})
    t:equal(f:replace('99'), 5)
    t:equal(f:click(147, 50), 4)
    t:equal(f:replace('-99'), -5)
    t:equal(f:click(147, 30), -4)
    t:equal(f:replace('not a number'), -4)
    t:equal(f:frame(), -4)
    t:equal(f:click(147, 30), -3)
    t:equal(f:replace(''), -3)
    t:equal(f:frame(), -3)
    t:equal(f:click(147, 50), -4)
    t:equal(f:frame(), -4)
end)

case('public change signals settle after feedback and stay idle for a clamped step', function(t)
    local f = spinner(t, {value = 0, maximum_value = 1})
    local signals = t.ugui.signal_change_states
    local function expect(input, expected_value, expected_signal)
        local value, meta = f:frame(input)
        t:equal(value, expected_value)
        t:equal(meta.signal_change, expected_signal)
    end
    expect(nil, 0, signals.none)
    expect({mouse_events = t:click(147, 30)}, 0, signals.none)
    expect(nil, 1, signals.started)
    expect(nil, 1, signals.ongoing)
    expect(nil, 1, signals.ended)
    expect(nil, 1, signals.none)
    expect({mouse_events = {t.host.wheel_event(30, 30, 0, 1)}}, 1, signals.none)
    expect(nil, 1, signals.none)
    expect({mouse_events = t:click(147, 50)}, 1, signals.none)
    expect(nil, 0, signals.started)
    expect(nil, 0, signals.ongoing)
    expect(nil, 0, signals.ended)
    expect(nil, 0, signals.none)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
