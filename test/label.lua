--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('label')
local case = suite.case

local function label(ugui, overrides, children)
    local props = {uid = 100, x = 20, y = 30, w = 120, h = 40, text = 'Label'}
    for key, value in pairs(overrides or {}) do props[key] = value end
    return ugui.label(props, children)
end

local function drawings(t, kind)
    local result = {}
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == kind then result[#result + 1] = drawing end
    end
    return result
end

local function near(actual, expected, message)
    assert(type(actual) == 'number' and math.abs(actual - expected) < 1e-8,
        (message or 'numbers differ') .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end

local function values(actual, expected, message)
    assert(actual, (message or 'record') .. ' is missing')
    for index, value in ipairs(expected) do
        if type(value) == 'number' then
            near(actual[index], value, (message or 'record') .. '[' .. index .. ']')
        else
            assert(actual[index] == value, (message or 'record') .. '[' .. index .. '] differs')
        end
    end
end

local function bounds(t, uid, x, y, w, h)
    local rect = assert(t.ugui.internal.control_data[uid].render_rect)
    values({rect.x, rect.y, rect.width, rect.height}, {x, y, w, h}, 'label bounds')
end

case('renders literal text with default centering and explicit alignment and color', function(t)
    t:frame(function(u)
        return label(u, {text = '[icon:checkmark]', text_color = '#33669980'})
    end)
    local text = drawings(t, 'printf')
    t:equal(#text, 1)
    values(text[1].args, {'[icon:checkmark]', 20, 44, 120, 'center'}, 'centered text')
    t:equal(text[1].font_size, 12)
    values(text[1].color, {0.2, 0.4, 0.6, 128 / 255}, 'text color')
    t:equal(#drawings(t, 'line'), 0)

    t:frame(function(u)
        label(u, {text = 'Aligned', font_size = 20,
            align_x = u.alignment['end'], align_y = u.alignment['end']})
    end)
    text = drawings(t, 'printf')
    t:equal(#text, 1)
    values(text[1].args, {'Aligned', 20, 50, 120, 'right'}, 'bottom-right text')
    t:equal(text[1].font_size, 20)
end)

case('autosizes Unicode text using the real measure and updates when text changes', function(t)
    local content = 'Aé猫'
    local function draw(u)
        return label(u, {text = content, w = u.auto(), h = u.auto(), font_size = 10})
    end
    t:frame(draw)
    bounds(t, 100, 20, 30, 18, 10)
    local text = drawings(t, 'printf')
    t:equal(#text, 1)
    values(text[1].args, {content, 20, 30, 18, 'center'})

    content = 'Longer'
    t:frame(draw)
    bounds(t, 100, 20, 30, 36, 10)
    text = drawings(t, 'printf')
    t:equal(#text, 1)
    values(text[1].args, {content, 20, 30, 36, 'center'})
end)

case('wraps at fixed bounds without changing the intrinsic measurement', function(t)
    local wrap = false
    local function draw(u)
        label(u, {text = 'abcdefghij', w = 24, h = 40, font_size = 10,
            align_x = u.alignment.start, align_y = u.alignment.start, wrap = wrap})
    end
    t:frame(draw)
    local text = drawings(t, 'printf')
    t:equal(#text, 1)
    values(text[1].args, {'abcdefghij', 20, 30, 24, 'left'})

    wrap = true
    t:frame(draw)
    text = drawings(t, 'printf')
    t:equal(#text, 3)
    for index, line in ipairs({'abcd', 'efgh', 'ij'}) do
        values(text[index].args, {line, 20, 30 + (index - 1) * 10, 24, 'left'}, 'wrapped line')
        t:equal(text[index].font_size, 10)
    end
    local size = t.ugui.internal.control_data[100].desired_size
    near(size.x, 60)
    near(size.y, 10)
    bounds(t, 100, 20, 30, 24, 40)
end)

case('measures and renders rich icons between text segments instead of literal markup', function(t)
    local plaintext = false
    local function draw(u)
        label(u, {text = 'A[icon:checkmark]B', plaintext = plaintext,
            w = u.auto(), h = u.auto(), font_size = 10, icon_size = 20,
            align_x = u.alignment.start, align_y = u.alignment.start})
    end
    t:frame(draw)
    bounds(t, 100, 20, 30, 32, 20)
    local text, lines = drawings(t, 'printf'), drawings(t, 'line')
    t:equal(#text, 2)
    values(text[1].args, {'A', 20, 29, 7, 'left'})
    values(text[2].args, {'B', 46, 29, 7, 'left'})
    t:equal(#lines, 1)
    values(lines[1].args[1], {28, 39.6, 34, 45.2, 44, 34.8}, 'checkmark path')
    near(lines[1].line_width, 1.44)

    plaintext = true
    t:frame(draw)
    bounds(t, 100, 20, 30, 108, 10)
    text = drawings(t, 'printf')
    t:equal(#text, 1)
    t:equal(text[1].args[1], 'A[icon:checkmark]B')
    t:equal(#drawings(t, 'line'), 0)
end)

case('fit shrinks plain text and rich icon runs but never enlarges them', function(t)
    local width = 30
    local function draw_plain(u)
        label(u, {text = 'abcdefghij', w = width, h = 20, font_size = 10, fit = true})
    end
    t:frame(draw_plain)
    local text = drawings(t, 'printf')
    t:equal(#text, 1)
    t:equal(text[1].font_size, 5)
    values(text[1].args, {'abcdefghij', 20, 37.5, 30, 'center'})
    width = 120
    t:frame(draw_plain)
    text = drawings(t, 'printf')
    t:equal(text[1].font_size, 10)

    t:frame(function(u)
        label(u, {text = 'A[icon:checkmark]B', plaintext = false, w = 16, h = 10,
            font_size = 10, icon_size = 20, fit = true,
            align_x = u.alignment.start, align_y = u.alignment.start})
    end)
    text = drawings(t, 'printf')
    t:equal(#text, 2)
    t:equal(text[1].font_size, 5)
    t:equal(text[2].font_size, 5)
    near(text[1].args[2], 20)
    near(text[2].args[2], 33)
    local lines = drawings(t, 'line')
    t:equal(#lines, 1)
    values(lines[1].args[1], {24, 34.8, 27, 37.6, 32, 32.4}, 'fitted checkmark path')
end)

case('clips overflowing text only when requested and restores the following label', function(t)
    for _, clip in ipairs({false, true}) do
        t:frame(function(u)
            label(u, {text = 'Overflowing', w = 18, h = 8, font_size = 10, clip = clip,
                align_x = u.alignment.start, align_y = u.alignment.start})
            label(u, {uid = 200, x = 80, text = 'After', font_size = 10})
        end)
        local text = drawings(t, 'printf')
        t:equal(#text, 2)
        values(text[1].args, {'Overflowing', 20, 30, 18, 'left'})
        if clip then
            values(text[1].scissor, {20, 30, 18, 8}, 'label clip')
        else
            t:equal(text[1].scissor, nil)
        end
        t:equal(text[2].args[1], 'After')
        t:equal(text[2].scissor, nil)
    end
end)

case('passes clicks through by default and supports an explicit public hit region', function(t)
    local interactive, label_clicks, hit_calls = false, 0, 0
    local function draw(u)
        local clicked = u.button({uid = 1000, x = 20, y = 30, w = 120, h = 40, text = ''})
        label(u, {hittestable = interactive, onclick = function() label_clicks = label_clicks + 1 end,
            hittest = function(control, point)
                hit_calls = hit_calls + 1
                t:equal(control.uid, 100)
                return point.x >= 20 and point.x < 40 and point.y >= 30 and point.y < 70
            end})
        return clicked
    end
    t:frame({mouse_events = t:click(25, 35)}, draw)
    assert(t:frame(draw), 'default label must not swallow the button click')
    t:equal(label_clicks, 0)
    t:equal(hit_calls, 0)

    interactive = true
    t:frame({mouse_events = t:click(25, 35)}, draw)
    assert(not t:frame(draw), 'opted-in label must receive its own click')
    t:equal(label_clicks, 1)
    assert(hit_calls > 0, 'public hittest callback must be used')

    t:frame({mouse_events = t:click(60, 35)}, draw)
    assert(t:frame(draw), 'excluded part of the label must pass clicks through')
    t:equal(label_clicks, 1)
end)

case('renders its own text and custom child text while allowing an interactive child', function(t)
    local function draw(u)
        local clicked
        local primary, meta = label(u, {text = 'Parent'}, function()
            clicked = u.button({uid = 1000, x = 4, y = 4, w = 70, h = 24, text = ''}, function()
                u.label({uid = 2000, x = 2, y = 2, w = 50, h = 12, text = 'Child'})
            end)
        end)
        t:equal(primary, nil)
        assert(type(meta) == 'table', 'label must return metadata without a primary signal')
        return clicked
    end
    t:frame({mouse_events = t:click(30, 40)}, draw)
    assert(t:frame(draw), 'a non-hittestable label must not disable its interactive children')
    bounds(t, 2000, 26, 36, 50, 12)
    local found = {}
    for _, text in ipairs(drawings(t, 'printf')) do found[text.args[1]] = text end
    assert(found.Parent, 'label must still render its own text with children')
    assert(found.Child, 'custom child text must be rendered')
    values(found.Child.args, {'Child', 26, 36, 50, 'center'})
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
