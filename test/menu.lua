--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('menu')
local case = suite.case

local function fixture(t, items)
    return function(input)
        return t:frame(input or {}, function(ugui)
            return ugui.menu({
                uid = 100, x = 20, y = 20, items = items,
                font_size = 10, menu_item_height = 20,
            })
        end)
    end
end

local function expect(t, result, item, dismissed)
    t:equal(type(result), 'table', 'menu must return a MenuResult')
    t:equal(result.item, item, 'selected item must preserve caller identity')
    t:equal(result.dismissed, dismissed or false, 'dismissal must be independent of selection')
end

local function drawn_text(t, text)
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == 'printf' and drawing.args[1] == text then return true end
    end
    return false
end

case('arrow keys move between enabled items and Enter selects the highlight', function(t)
    local items = {{text = 'Locked', enabled = false}, {text = 'Open'}, {text = 'Save'}}
    local frame = fixture(t, items)
    local function key(name)
        expect(t, frame({key_events = {t.host.key_event(name, true)}}), nil)
        return frame()
    end

    expect(t, frame({mouse_events = t:click(30, 30)}), nil)
    expect(t, frame(), nil)
    expect(t, key('down'), nil)
    expect(t, key('down'), nil)
    expect(t, key('return'), items[3])
    expect(t, frame(), nil)
end)

case('a leaf returns once after release, not while held', function(t)
    local items = {{text = 'Open'}, {text = 'Save'}}
    local frame = fixture(t, items)
    expect(t, frame(), nil)
    expect(t, frame({mouse_events = {t:down(30, 50)}}), nil)
    expect(t, frame(), nil)
    expect(t, frame({mouse_events = {t:up(30, 50)}}), nil)
    expect(t, frame(), items[2])
    expect(t, frame(), nil)
    expect(t, frame(), nil)
end)

case('an empty child list is a selectable leaf', function(t)
    local item = {text = 'Empty', items = {}}
    local frame = fixture(t, {item})
    expect(t, frame({mouse_events = t:click(30, 30)}), nil)
    expect(t, frame(), item)
    expect(t, frame(), nil)
    t:equal(#item.items, 0)
end)

case('checked and unchecked leaves select without toggling caller state', function(t)
    local items = {{text = 'Pinned', checked = true}, {text = 'Plain', checked = false}}
    local frame = fixture(t, items)
    for index, y in ipairs({30, 50}) do
        expect(t, frame({mouse_events = t:click(30, y)}), nil)
        expect(t, frame(), items[index])
        expect(t, frame(), nil)
        t:equal(items[1].checked, true, 'selection must not clear a checkmark')
        t:equal(items[2].checked, false, 'selection must not add a checkmark')
    end
end)

case('a disabled item cannot select but an explicitly enabled sibling can', function(t)
    local items = {{text = 'Locked', enabled = false}, {text = 'Open', enabled = true}}
    local frame = fixture(t, items)
    expect(t, frame({mouse_events = t:click(30, 30)}), nil)
    expect(t, frame(), nil)
    expect(t, frame(), nil)
    expect(t, frame({mouse_events = t:click(30, 50)}), nil)
    expect(t, frame(), items[2])
    expect(t, frame(), nil)
    t:equal(items[1].enabled, false)
end)

case('a branch opens by hover and its child selects outside the root bounds', function(t)
    local children = {{text = 'First child'}, {text = 'Second child'}, {text = 'Third child'}}
    local items = {{text = 'More', items = children}, {text = 'Exit'}}
    local frame = fixture(t, items)
    expect(t, frame({mouse_position = {x = 30, y = 30}}), nil)
    expect(t, frame({mouse_events = t:click(30, 30)}), nil)
    expect(t, frame(), nil, false)
    expect(t, frame({mouse_position = {x = 130, y = 70}}), nil, false)
    expect(t, frame({mouse_events = t:click(130, 70)}), nil, false)
    expect(t, frame(), children[3], false)
    expect(t, frame(), nil, false)
end)

case('hovering a branch renders its own child labels and row count', function(t)
    local children = {{text = 'First child'}, {text = 'Second child'}, {text = 'Third child'}}
    local frame = fixture(t, {{text = 'More', items = children}, {text = 'Exit'}})
    expect(t, frame({mouse_position = {x = 30, y = 30}}), nil)
    expect(t, frame(), nil)
    local counts = {}
    for _, drawing in ipairs(t.host.drawings) do
        if drawing.kind == 'printf' then
            local text = drawing.args[1]
            counts[text] = (counts[text] or 0) + 1
        end
    end
    for _, text in ipairs({'More', 'Exit', 'First child', 'Second child', 'Third child'}) do
        t:equal(counts[text], 1, 'each visible row must render exactly once: ' .. text)
    end
end)

case('a disabled branch neither opens its submenu nor selects itself', function(t)
    local items = {
        {text = 'More', enabled = false, items = {{text = 'Hidden child'}}},
        {text = 'Exit'},
    }
    local frame = fixture(t, items)
    expect(t, frame({mouse_position = {x = 30, y = 30}}), nil)
    expect(t, frame({mouse_events = t:click(30, 30)}), nil)
    expect(t, frame(), nil)
    assert(not drawn_text(t, 'Hidden child'), 'disabled branch must not show its submenu')
    expect(t, frame({mouse_events = t:click(30, 50)}), nil)
    expect(t, frame(), items[2])
    expect(t, frame(), nil)
end)

case('an outside click dismisses a focused menu once without selecting', function(t)
    local frame = fixture(t, {{text = 'More', items = {{text = 'Child'}}}, {text = 'Exit'}})
    expect(t, frame({mouse_events = t:click(30, 30)}), nil)
    expect(t, frame(), nil)
    expect(t, frame({mouse_events = t:click(400, 300)}), nil)
    expect(t, frame(), nil)
    expect(t, frame(), nil, true)
    expect(t, frame(), nil, false)
    expect(t, frame(), nil, false)
end)

case('a right click does not select a leaf or prevent a later left click', function(t)
    local item = {text = 'Open'}
    local frame = fixture(t, {item})
    expect(t, frame({mouse_events = t:click(30, 30, 1)}), nil)
    expect(t, frame(), nil)
    expect(t, frame(), nil)
    expect(t, frame({mouse_events = t:click(30, 30)}), nil)
    expect(t, frame(), item)
    expect(t, frame(), nil)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
