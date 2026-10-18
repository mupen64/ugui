--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('carrousel_button')
local case = suite.case

local function carrousel(t, overrides, slot)
    local state = {selected_index = 2, items = {'Alpha', 'Bravo', 'Charlie'}}
    local function draw(ugui)
        local props = {uid = 100, x = 20, y = 20, w = 120, h = 32}
        for key, value in pairs(overrides or {}) do props[key] = value end
        props.items, props.selected_index = state.items, state.selected_index
        local selected_index, meta = ugui.carrousel_button(props, slot and function()
            slot(ugui, state)
        end)
        state.selected_index = selected_index
        return selected_index, meta
    end
    function state:frame(input)
        return t:frame(input or {}, draw)
    end
    function state:click(x, y, expected)
        local previous = self.selected_index
        t:equal(self:frame({mouse_events = t:click(x, y)}), previous, 'click frame')
        t:equal(self:frame(), expected, 'returned selection after click')
        t:equal(self:frame(), expected, 'fed-back selection persists')
    end
    return state
end

local function painted(t, text)
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == 'printf' and drawing.args[1] == text then return true end
    end
    return false
end

case('arrow clicks cycle in both directions and wrap at both ends', function(t)
    local state = carrousel(t)
    t:equal(state:frame(), 2)
    state:click(133, 30, 3)
    state:click(133, 30, 1)
    state:click(27, 30, 3)
    state:click(27, 30, 2)
    state:click(27, 30, 1)
end)

case('focused arrow keys cycle selection and wrap in both directions', function(t)
    local state = carrousel(t)
    state:frame()
    state:frame({mouse_events = t:click(70, 30)})
    t:equal(state:frame({key_events = {t.host.key_event('right', true)}}), 3)
    t:equal(state:frame({key_events = {t.host.key_event('right', true)}}), 1)
    t:equal(state:frame({key_events = {t.host.key_event('left', true)}}), 3)
    t:equal(state:frame({key_events = {t.host.key_event('left', true)}}), 2)
    t:equal(state:frame({key_events = {t.host.key_event('up', true)}}), 2, 'vertical arrows do not change selection')
end)

case('center label clicks use the local midpoint with the boundary on the left', function(t)
    local midpoint
    local state = carrousel(t, {draw = function(_, data)
        midpoint = data.render_rect.x + data.render_rect.width / 2
    end})
    state:frame()
    state:click(midpoint + 8, 36, 3)
    state:click(midpoint - 8, 36, 2)
    state:click(midpoint, 36, 1)
    state:click(midpoint + 1, 36, 2)
end)

case('a single item remains selected through arrow and center clicks', function(t)
    local state = carrousel(t)
    state.items, state.selected_index = {'Only item'}, 1
    t:equal(state:frame(), 1)
    state:click(27, 30, 1)
    state:click(133, 30, 1)
    state:click(70, 36, 1)
    state:click(90, 36, 1)
    assert(painted(t, 'Only item'), 'single item should remain visible')
end)

case('item replacement and external selection changes are clamped before cycling', function(t)
    local state = carrousel(t)
    state:frame()
    state:click(133, 30, 3)
    state.items = {'Red', 'Blue'}
    t:equal(state:frame(), 2, 'shrinking the item list clamps the selection')
    t:equal(state:frame(), 2)
    assert(painted(t, 'Blue'), 'replacement items should be displayed')
    state:click(133, 30, 1)
    state.selected_index = -4
    t:equal(state:frame(), 1, 'selection below the first item is clamped')
    state.selected_index = 99
    t:equal(state:frame(), 2, 'selection above the last item is clamped')
    state:click(27, 30, 1)
end)

case('the default label follows the returned item without rendering other items', function(t)
    local state = carrousel(t)
    state:frame()
    assert(painted(t, 'Bravo'), 'initial selected item should be drawn')
    assert(not painted(t, 'Alpha') and not painted(t, 'Charlie'), 'unselected items must not be drawn')
    state:click(133, 30, 3)
    assert(painted(t, 'Charlie'), 'new selected item should be drawn')
    assert(not painted(t, 'Bravo'), 'previous item must not remain visible')
    state.items = {'Alpha', 'Bravo', 'Replacement'}
    t:equal(state:frame(), 3)
    assert(painted(t, 'Replacement'), 'changing an item should refresh its label')
end)

case('autosized arrows remain clickable as the selected text changes width', function(t)
    local bounds
    local state = carrousel(t, {
        w = t.ugui.auto(), h = t.ugui.auto(), p = 8,
        draw = function(_, data)
            local rect = data.render_rect
            bounds = {x = rect.x, y = rect.y, width = rect.width, height = rect.height}
        end,
    })
    state.items, state.selected_index = {'Short', 'A much longer item'}, 1
    t:equal(state:frame(), 1)
    assert(bounds.width > 40 and bounds.height > 0, 'autosizing must provide room for arrows and text')
    local short_width = bounds.width
    state:click(bounds.x + bounds.width - 10, bounds.y + bounds.height / 2, 2)
    assert(bounds.width > short_width, 'autosizing should account for the selected item text')
    assert(painted(t, 'A much longer item'), 'autosized selected item should be drawn')
    state:click(bounds.x + 10, bounds.y + bounds.height / 2, 1)
    t:equal(bounds.width, short_width, 'returning to the short item restores its width')
end)

case('a custom label slot replaces the item label and preserves cycling', function(t)
    local slot_calls = 0
    local state = carrousel(t, nil, function(ugui, current)
        slot_calls = slot_calls + 1
        ugui.label({
            uid = 1000, layout = ugui.flex():grow(1), h = ugui.pct(1),
            text = 'Custom ' .. current.items[current.selected_index],
        })
    end)
    state:frame()
    assert(painted(t, 'Custom Bravo'), 'custom content should be drawn')
    assert(not painted(t, 'Bravo'), 'default item label should be replaced')
    state:click(90, 36, 3)
    assert(painted(t, 'Custom Charlie'), 'custom content should follow fed-back selection')
    state:click(27, 30, 2)
    state:click(133, 30, 3)
    assert(slot_calls > 1, 'custom slot should be placed on successive frames')
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
