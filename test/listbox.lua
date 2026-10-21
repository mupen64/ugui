--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('listbox')
local case = suite.case

local function fixture(t, overrides)
    local props = {uid = 100, x = 20, y = 20, w = 180, h = 80, listbox_item_height = 20, items = {}}
    for i = 1, 12 do props.items[i] = 'Item ' .. i end
    for key, value in pairs(overrides or {}) do props[key] = value end
    local f = {selected_index = props.selected_index}

    function f:frame(input)
        return t:frame(input or {}, function(ugui)
            props.selected_index = self.selected_index
            local selected, meta = ugui.listbox(props)
            self.selected_index = selected
            return selected, meta
        end)
    end

    function f:input(input)
        self:frame(input)
        return self:frame()
    end

    function f:click(x, y, button)
        return self:input({mouse_events = t:click(x, y, button)})
    end

    function f:key(key, options)
        return self:input({key_events = {
            t.host.key_event(key, true, options),
            t.host.key_event(key, false, options),
        }})
    end

    function f:wheel(x, y, count)
        local events = {}
        for i = 1, count or 1 do events[i] = t.host.wheel_event(30, 30, x, y) end
        return self:input({mouse_events = events})
    end

    f:frame()
    f:frame()
    return f
end

local function text_position(t, text)
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == 'printf' and drawing.args[1] == text then
            return drawing.args[2], drawing.args[3]
        end
    end
    error('item was not drawn: ' .. text)
end

case('empty items stay unselected after mouse, keyboard and wheel input', function(t)
    local f = fixture(t, {items = {}})
    t:equal(f.selected_index, nil)
    t:equal(f:click(30, 30), nil, 'an empty list has no selectable row')
    for _, key in ipairs({'home', 'end', 'up', 'down', 'pageup', 'pagedown'}) do
        t:equal(f:key(key), nil, 'empty selection after ' .. key)
    end
    t:equal(f:wheel(0, -1), nil)
    t:equal(f:wheel(0, 1), nil)
end)

case('clearing all items drops selection and repopulating does not invent one', function(t)
    local items = {'One', 'Two'}
    local f = fixture(t, {items = items, selected_index = 2})
    t:equal(f.selected_index, 2)
    items[1], items[2] = nil, nil
    t:equal(f:frame(), nil, 'removed rows cannot remain selected')
    t:equal(f:click(30, 30), nil)
    items[1] = 'Restored'
    t:equal(f:frame(), nil, 'repopulation preserves no selection')
    t:equal(f:key('home'), 1, 'the restored row can be selected explicitly')
end)

case('nil selection ignores relative keys and Home or End initializes it', function(t)
    local f = fixture(t)
    t:equal(f.selected_index, nil)
    f:click(30, 30)
    f.selected_index = nil
    t:equal(f:frame(), nil, 'the caller can clear selection while retaining focus')
    for _, key in ipairs({'up', 'down', 'pageup', 'pagedown'}) do
        t:equal(f:key(key), nil, 'no implicit selection for ' .. key)
    end
    t:equal(f:key('home'), 1)
    f.selected_index = nil
    f:frame()
    t:equal(f:key('end'), 12)
end)

case('supplied selection is replaced by a click and fed back across real frames', function(t)
    local f = fixture(t, {selected_index = 2})
    local selected, meta = f:frame()
    t:equal(selected, 2)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    t:equal(f:frame({mouse_events = t:click(30, 70)}), 2, 'input is dispatched at end_frame')
    selected, meta = f:frame()
    t:equal(selected, 3)
    t:equal(meta.signal_change, t.ugui.signal_change_states.started)
    for _ = 1, 3 do selected, meta = f:frame() end
    t:equal(selected, 3, 'returned selection survives feedback')
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    f.selected_index = 1
    t:equal(f:frame(), 1, 'a supplied replacement is respected')
end)

case('only the primary button selects and selection begins on press', function(t)
    local f = fixture(t, {selected_index = 1})
    t:equal(f:click(30, 70, 1), 1)
    t:equal(f:click(30, 70, 2), 1)
    t:equal(f:input({mouse_events = {t:up(30, 70)}}), 1, 'release alone does not select')
    t:equal(f:input({mouse_events = {t:down(30, 50)}}), 2, 'press selects without waiting for release')
    t:equal(f:input({mouse_events = {t:up(30, 50)}}), 2)
end)

case('drag selects rows, clamps outside the list and stops on release', function(t)
    local f = fixture(t, {items = {'One', 'Two', 'Three', 'Four'}, selected_index = 1})
    t:equal(f:input({mouse_events = {t:down(30, 30)}}), 1)
    t:equal(f:input({mouse_position = {x = 30, y = 70}}), 3)
    t:equal(f:input({mouse_position = {x = 30, y = 130}}), 4)
    t:equal(f:input({mouse_position = {x = 30, y = 5}}), 1)
    t:equal(f:input({mouse_events = {t:up(30, 90)}}), 4, 'release selects its final row')
    t:equal(f:input({mouse_position = {x = 30, y = 30}}), 4, 'movement after release does not select')
end)

case('focused arrows clamp, repeat, copy the selected item and stop after focus loss', function(t)
    local f = fixture(t, {selected_index = 2})
    t:equal(f:key('down'), 2, 'unfocused keys do not change selection')
    f:click(30, 50)
    t:equal(f:key('up'), 1)
    t:equal(f:key('up'), 1)
    t:equal(f:key('down'), 2)
    t:equal(f:key('down', {['repeat'] = true}), 3)
    t:equal(f:key('c', {ctrl = true}), 3)
    t:equal(t.env.clipboard.get('text'), 'Item 3')
    t:equal(f:key('end'), 12)
    t:equal(f:key('down'), 12)
    f:click(400, 200)
    t:equal(f:key('up'), 12, 'outside click removes keyboard focus')
end)

case('page keys move by visible rows and Home or End reveals the selected endpoint', function(t)
    local f = fixture(t, {selected_index = 2})
    f:click(30, 50)
    t:equal(f:key('pagedown'), 6)
    t:equal(f:key('pageup'), 2)
    t:equal(f:key('pageup'), 1)
    t:equal(f:key('end'), 12)
    local _, bottom_y = text_position(t, 'Item 12')
    assert(bottom_y >= 20 and bottom_y + 12 <= 100, 'End must reveal the last item')
    t:equal(f:click(30, 30), 9, 'hit testing includes the keyboard scroll offset')
    t:equal(f:key('home'), 1)
    local _, top_y = text_position(t, 'Item 1')
    assert(top_y >= 20 and top_y + 12 <= 40, 'Home must reveal the first item')
    t:equal(f:click(30, 30), 1)
end)

case('vertical wheel preserves selection, clamps scroll and offsets subsequent row clicks', function(t)
    local f = fixture(t, {selected_index = 3})
    t:equal(f:wheel(0, -1), 3, 'wheel scroll does not select')
    t:equal(f:click(30, 30), 2, 'wheel offset contributes to mouse selection')
    t:equal(f:wheel(0, -1, 30), 2)
    t:equal(f:click(30, 30), 9, 'scroll clamps at the bottom')
    t:equal(f:wheel(0, -1, 30), 9)
    t:equal(f:click(30, 30), 9, 'further downward wheel cannot overscroll')
    t:equal(f:wheel(0, 1, 30), 9)
    t:equal(f:click(30, 30), 1, 'upward wheel returns to the first row')
    t:equal(f:wheel(0, 1, 30), 1)
    t:equal(f:click(30, 30), 1, 'further upward wheel cannot overscroll')
end)

case('horizontal wheel moves measured long text without changing selection', function(t)
    local text = string.rep('Wide item ', 8)
    local f = fixture(t, {items = {text}, selected_index = 1, horizontal_scroll = true})
    local initial_x = text_position(t, text)
    t:equal(f:wheel(-1, 0), 1)
    local scrolled_x = text_position(t, text)
    assert(scrolled_x < initial_x, 'horizontal overflow must move the rendered text left')
    t:equal(f:wheel(-1, 0, 100), 1)
    local end_x = text_position(t, text)
    t:equal(f:wheel(-1, 0, 100), 1)
    t:equal(text_position(t, text), end_x, 'horizontal scrolling clamps at the end')
    t:equal(f:wheel(1, 0, 100), 1)
    t:equal(text_position(t, text), initial_x, 'horizontal scrolling returns to the start')
    t:equal(f:click(30, 30), 1)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
