--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('combobox')
local case = suite.case

local function fixture(t, overrides)
    local selected = 1
    local props = {
        uid = 100, x = 20, y = 20, w = 180, h = 32,
        items = {'Apple', 'Banana', 'Apricot', 'Grape'},
        combobox_listbox_base = {listbox_item_height = 20},
    }
    for key, value in pairs(overrides or {}) do props[key] = value end
    local function draw(ugui)
        props.selected_index = selected
        local meta
        selected, meta = ugui.combobox(props)
        return selected, meta
    end
    return function(input) return t:frame(input or {}, draw) end
end

local function popup_text(t, text)
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == 'printf' and drawing.args[1] == text and drawing.args[3] >= 52 then
            return true
        end
    end
    return false
end

local function open(t, frame, editable)
    frame()
    frame({mouse_events = t:click(editable and 185 or 30, 30)})
    local selected, meta = frame()
    assert(popup_text(t, editable and 'Apple' or 'Banana'), 'click must show dropdown items')
    return selected, meta
end

local function key(t, frame, name, options)
    frame({key_events = {t.host.key_event(name, true, options)}})
    return frame()
end

local function search(t, frame, text)
    frame({mouse_events = t:click(40, 30)})
    frame({key_events = {
        t.host.key_event('a', true, {ctrl = true}),
        {text = text},
    }})
    return frame()
end

case('clicking a dropdown row commits once and accepts returned state next frame', function(t)
    local frame = fixture(t)
    local states = t.ugui.signal_change_states
    local selected, meta = open(t, frame)
    t:equal(selected, 1)
    t:equal(meta.signal_change, states.none)
    frame({mouse_events = t:click(40, 82)})
    selected, meta = frame()
    t:equal(selected, 2, 'second row must select Banana')
    t:equal(meta.signal_change, states.ended)
    assert(not popup_text(t, 'Banana'), 'selection must dismiss the dropdown')
    selected, meta = frame()
    t:equal(selected, 2, 'caller feedback must retain the selection')
    t:equal(meta.signal_change, states.none, 'commit must not repeat')
    open(t, frame)
    frame({mouse_events = t:click(40, 122)})
    selected, meta = frame()
    t:equal(selected, 4, 'reopened dropdown must accept another selection')
    t:equal(meta.signal_change, states.ended)
end)

case('clicking the combobox again dismisses without changing selection', function(t)
    local frame = fixture(t)
    open(t, frame)
    frame({mouse_events = t:click(30, 30)})
    local selected, meta = frame()
    t:equal(selected, 1)
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    assert(not popup_text(t, 'Banana'), 'second click must close the dropdown')
    selected, meta = frame()
    t:equal(selected, 1)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
end)

case('right clicks neither open the dropdown nor commit a row', function(t)
    local frame = fixture(t)
    frame()
    frame({mouse_events = t:click(30, 30, 1)})
    local selected, meta = frame()
    t:equal(selected, 1)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    assert(not popup_text(t, 'Banana'), 'right click must not open the dropdown')
    open(t, frame)
    frame({mouse_events = t:click(40, 82, 1)})
    selected, meta = frame()
    t:equal(selected, 1)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    assert(popup_text(t, 'Banana'), 'right click must leave the dropdown open')
    frame({mouse_events = t:click(40, 82)})
    t:equal(frame(), 2, 'a subsequent left click must still commit')
end)

case('spacebar toggles the dropdown without changing selection', function(t)
    local frame = fixture(t)
    local selected, meta = open(t, frame)
    t:equal(selected, 1)
    selected, meta = key(t, frame, 'space')
    t:equal(selected, 1)
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    assert(not popup_text(t, 'Banana'), 'Space must close the dropdown')

    selected, meta = key(t, frame, 'space')
    t:equal(selected, 1)
    assert(popup_text(t, 'Banana'), 'Space must reopen the dropdown')
end)

case('keyboard navigation stays uncommitted until Return', function(t)
    local frame = fixture(t)
    open(t, frame)
    t:equal(key(t, frame, 'down'), 1)
    t:equal(key(t, frame, 'end'), 1)
    t:equal(key(t, frame, 'home'), 1)
    t:equal(key(t, frame, 'down'), 1)
    assert(popup_text(t, 'Banana'), 'navigation must leave the dropdown open')
    local selected, meta = key(t, frame, 'return')
    t:equal(selected, 2, 'Return must commit the navigated row')
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    assert(not popup_text(t, 'Banana'))
    selected, meta = frame()
    t:equal(selected, 2)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
end)

case('preview selection feeds back while open and Return ends the change', function(t)
    local frame = fixture(t, {preview_change = true})
    open(t, frame)
    local selected, meta = key(t, frame, 'down')
    t:equal(selected, 2, 'preview must expose the navigated selection')
    t:equal(meta.signal_change, t.ugui.signal_change_states.ongoing)
    assert(popup_text(t, 'Banana'), 'preview must not close the dropdown')
    selected, meta = frame()
    t:equal(selected, 2)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    selected, meta = key(t, frame, 'down')
    t:equal(selected, 3, 'navigation must continue after caller feedback')
    t:equal(meta.signal_change, t.ugui.signal_change_states.ongoing)
    selected, meta = key(t, frame, 'return')
    t:equal(selected, 3)
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    assert(not popup_text(t, 'Banana'))
    selected, meta = frame()
    t:equal(selected, 3)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
end)

case('clicking outside cancels an uncommitted keyboard selection', function(t)
    local frame = fixture(t)
    open(t, frame)
    key(t, frame, 'down')
    frame({mouse_events = t:click(350, 250)})
    local selected, meta = frame()
    t:equal(selected, 1, 'focus loss must discard the pending Banana selection')
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    assert(not popup_text(t, 'Banana'), 'outside click must dismiss the dropdown')
    selected, meta = frame()
    t:equal(selected, 1)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    open(t, frame)
    selected = key(t, frame, 'return')
    t:equal(selected, 1, 'reopening must not restore the cancelled selection')
end)

case('editable search opens automatically and maps filtered rows to original indices', function(t)
    local frame = fixture(t, {editable = true})
    frame()
    local selected = search(t, frame, 'AP')
    t:equal(selected, 1, 'search must not commit before selection')
    assert(popup_text(t, 'Apple'), 'search must match case insensitively')
    assert(popup_text(t, 'Apricot'))
    assert(popup_text(t, 'Grape'), 'search must match substrings, not just prefixes')
    assert(not popup_text(t, 'Banana'), 'nonmatching rows must be filtered out')
    frame({mouse_events = t:click(40, 82)})
    local meta
    selected, meta = frame()
    t:equal(selected, 3, 'second filtered row must return original index 3')
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    assert(not popup_text(t, 'Apricot'), 'filtered row selection must close the dropdown')
    selected, meta = frame()
    t:equal(selected, 3)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    frame({mouse_events = t:click(185, 30)})
    frame()
    assert(popup_text(t, 'Apricot'), 'arrow must reopen using the committed item text')
    assert(not popup_text(t, 'Apple'), 'the previous search must be cleared on commit')
end)

case('Return on an editable search with no matches retains the committed item', function(t)
    local frame = fixture(t, {editable = true})
    open(t, frame, true)
    local selected = search(t, frame, 'zzz')
    t:equal(selected, 1)
    for _, text in ipairs({'Apple', 'Banana', 'Apricot', 'Grape'}) do
        assert(not popup_text(t, text), 'unmatched search must not show ' .. text)
    end
    local meta
    selected, meta = key(t, frame, 'return')
    t:equal(selected, 1, 'no match must not clear the committed selection')
    t:equal(meta.signal_change, t.ugui.signal_change_states.ended)
    selected, meta = frame()
    t:equal(selected, 1)
    t:equal(meta.signal_change, t.ugui.signal_change_states.none)
    frame({mouse_events = t:click(185, 30)})
    frame()
    assert(popup_text(t, 'Apple'), 'reopening must reset the unmatched search')
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
