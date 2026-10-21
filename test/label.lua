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

case('preserves rich segment boundaries, colors and malformed trailing markup', function(t)
    local segments = t.ugui.internal.parse_rich_text(
        'pre[icon:checkmark:#abc]mid[icon:missing:]tail[icon:]')
    local expected = {
        {'text', 'pre'}, {'icon', 'checkmark', '#abc'},
        {'text', 'mid'}, {'icon', 'missing'}, {'text', 'tail[icon:]'},
    }
    t:equal(#segments, #expected)
    for index, segment in ipairs(segments) do
        t:equal(segment.type, expected[index][1])
        t:equal(segment.value, expected[index][2])
        t:equal(segment.color, expected[index][3])
    end
end)

case('size-only measurement agrees with drawing layout including fallback fonts', function(t)
    local internal = t.ugui.internal
    local contents = {
        '', 'Aé猫', '[', '[not an icon]', '[icon:]', '[icon:checkmark',
        'A[icon:checkmark]B', '[icon:checkmark][icon:missing:#abc]',
        'pre[icon:checkmark:]mid[icon:missing:rgba(1:2:3)]post',
        'bad[icon:][icon:checkmark]tail', '[icon:[icon:checkmark]',
        'line\nbreak[icon:checkmark]tail\n', string.rep('unmatched [ text ', 64),
    }
    for _, font in ipairs({{name = 'Headless monospace', size = 10.75}, {}}) do
        for _, plaintext in ipairs({false, true}) do
            for _, icon_size in ipairs({0, 8, 20}) do
                for _, text in ipairs(contents) do
                    local expected = internal.compute_rich_text(text, plaintext,
                        font.name, font.size, icon_size).size
                    local actual = internal.measure_rich_text(text, plaintext,
                        font.name, font.size, icon_size)
                    near(actual.x, expected.x, 'measured width for ' .. text)
                    near(actual.y, expected.y, 'measured height for ' .. text)
                end
            end
        end
    end
    local size = internal.measure_rich_text(nil, nil, nil, nil, 20)
    values({size.x, size.y}, {0, 0}, 'nil text')
    size = internal.measure_rich_text('[icon:missing]', nil, nil, nil, 20)
    values({size.x, size.y}, {20, 20}, 'default rich formatting')
end)

case('label measurement skips drawing layout and retains core and inherited properties', function(t)
    local internal, painter = t.ugui.internal, t.env.painter
    local compute, parse, measure = internal.compute_rich_text, internal.parse_rich_text, painter.measure_text
    internal.compute_rich_text = function() error('measurement must not build drawing layout') end
    internal.parse_rich_text = function() error('measurement must not allocate parsed segments') end
    local inherited_runs = 0
    painter.measure_text = function(text, style)
        if text == 'A' or text == 'B' then
            t:equal(style.family, 'Inherited font')
            t:equal(style.size, 30)
            inherited_runs = inherited_runs + 1
        end
        return measure(text, style)
    end
    t:frame(function(u)
        local size = u.label_base.measure({uid = 200, text = 'Core'})
        values({size.x, size.y}, {28.8, 12}, 'core font measurement')
        size = u.label_base.measure({uid = 201})
        values({size.x, size.y}, {0, 0}, 'nil label measurement')
        label(u, {uid = 1000, text = '', plaintext = false, font_name = 'Inherited font',
            font_size = 30, icon_size = 20, draw = function() end}, function()
            u.label({uid = 100, x = 0, y = 0, w = u.auto(), h = u.auto(),
                text = 'A[icon:checkmark]B', draw = function() end})
        end)
    end)
    local size = internal.control_data['1000/100'].desired_size
    values({size.x, size.y}, {56, 30}, 'inherited font and icon measurement')
    assert(inherited_runs >= 2, 'each text run must use the inherited font')
    internal.compute_rich_text, internal.parse_rich_text, painter.measure_text = compute, parse, measure
end)

local text_measure_properties = {'plaintext', 'font_name', 'font_size', 'icon_size'}
local function resolved_text_values(internal, control)
    local props = internal.resolve_props(control, text_measure_properties)
    return {props.plaintext, props.font_name, props.font_size, props.icon_size}
end

case('batched text properties preserve local, ancestor and core precedence without caching', function(t)
    local internal = t.ugui.internal
    internal.core_properties = {plaintext = true, font_name = 'Core font', font_size = 12, icon_size = 19}
    local far = {control = {plaintext = true, font_name = 'Far font', font_size = 24},
        parent = internal.scene_root}
    local near_parent = {control = {plaintext = false, font_size = 18}, parent = far}
    internal.current_parent = {control = {plaintext = true, font_name = 'Placement font',
        font_size = 11, icon_size = 7}, parent = internal.scene_root}
    local control = {uid = 100, font_size = 10}
    internal.scene_nodes_by_uid = {[100] = {control = control, parent = near_parent}}

    values(resolved_text_values(internal, control), {false, 'Far font', 10, 19})
    near_parent.control.plaintext, far.control.plaintext = nil, nil
    internal.core_properties.plaintext = false
    internal.core_properties.icon_size = 23
    far.control.font_name = 'Changed font'
    values(resolved_text_values(internal, control), {false, 'Changed font', 10, 23})
    control.plaintext = true
    values(resolved_text_values(internal, control), {true, 'Changed font', 10, 23})

    -- A new control sharing an old UID must inherit from the placement parent, not the old node.
    values(resolved_text_values(internal, {uid = 100}), {true, 'Placement font', 11, 7})
    values(resolved_text_values(internal, {uid = 200}), {true, 'Placement font', 11, 7})
end)

case('batched text properties traverse ancestor links once and stop when resolved', function(t)
    local internal = t.ugui.internal
    local parent, visits = internal.scene_root, 0
    for _ = 1, 6 do
        local next_parent = parent
        parent = setmetatable({control = {}}, {__index = function(_, key)
            if key == 'parent' then
                visits = visits + 1
                return next_parent
            end
        end})
    end
    internal.current_parent, internal.scene_nodes_by_uid = parent, {}
    internal.core_properties = {plaintext = false, font_name = 'Core font', font_size = 12, icon_size = 20}
    local control = {uid = 100}
    values(resolved_text_values(internal, control), {false, 'Core font', 12, 20})
    t:equal(visits, 6, 'batched ancestor-link reads')
    visits = 0
    local size = t.ugui.label_base.measure({uid = 101, text = 'A'})
    values({size.x, size.y}, {7.2, 12}, 'measurement through batched resolver')
    t:equal(visits, 6, 'label measurement ancestor-link reads')
    visits = 0
    for _, property in ipairs({'plaintext', 'font_name', 'font_size', 'icon_size'}) do
        internal.resolve_prop(control, property)
    end
    t:equal(visits, 24, 'individual ancestor-link reads')

    visits = 0
    parent.control = {plaintext = false, font_name = 'Near font', font_size = 8, icon_size = 0}
    values(resolved_text_values(internal, control), {false, 'Near font', 8, 0})
    t:equal(visits, 0, 'fully resolved ancestor must stop traversal')
    control.plaintext, control.font_name, control.font_size, control.icon_size = true, 'Local font', 9, 1
    values(resolved_text_values(internal, control), {true, 'Local font', 9, 1})
    t:equal(visits, 0, 'fully local properties must not traverse ancestors')
end)

case('batched text properties retain missing-property errors and their order', function(t)
    local internal = t.ugui.internal
    internal.current_parent, internal.scene_nodes_by_uid, internal.core_properties = nil, {}, nil
    local control = {uid = 345}
    local ok, message = pcall(internal.resolve_props, control, text_measure_properties)
    t:equal(ok, false)
    assert(message:find("'plaintext' property resolved", 1, true), 'missing core must still report plaintext')

    local defaults = {plaintext = false, font_name = 'Core font', font_size = 12, icon_size = 20}
    internal.core_properties = {}
    for _, property in ipairs({'plaintext', 'font_name', 'font_size', 'icon_size'}) do
        ok, message = pcall(internal.resolve_props, control, text_measure_properties)
        local single_ok, single_message = pcall(internal.resolve_prop, control, property)
        t:equal(ok, false)
        t:equal(single_ok, false)
        t:equal(message:match('The control.*'), single_message:match('The control.*'))
        internal.core_properties[property] = defaults[property]
    end
    values(resolved_text_values(internal, control), {false, 'Core font', 12, 20})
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
    bounds(t, '100/1000/2000', 26, 36, 50, 12)
    local found = {}
    for _, text in ipairs(drawings(t, 'printf')) do found[text.args[1]] = text end
    assert(found.Parent, 'label must still render its own text with children')
    assert(found.Child, 'custom child text must be rendered')
    values(found.Child.args, {'Child', 26, 36, 50, 'center'})
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
