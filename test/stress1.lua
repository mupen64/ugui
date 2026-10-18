--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

-- Placement-only version of demos/demo.lua's stress page. The caller owns frames.
local instance_count, depth = 50, 10
local black = {r = 0, g = 0, b = 0}
local list_items = {'item 1', 'item 2', 'item 3'}
local tab_items = {'tab 1', 'tab 2'}
local menu_items = {{text = 'menu item 1'}, {text = 'menu item 2'}}
local builders = {
    {'checkbox', function(c, i)
        c.text = string.format('Check %02d', i); c.is_checked = i % 2 == 0
    end},
    {'colorpicker', function(c, i) c.color = {r = i / instance_count * 255, g = 128, b = 200} end},
    {'window', function(c, i) c.title = string.format('Window %02d', i) end},
    {'button', function(c, i) c.text = string.format('B%02d', i) end},
    {'carrousel_button', function(c, i)
        c.items = {'left', 'right'}; c.selected_index = i % 2 + 1
    end},
    {'combobox', function(c, i)
        c.items = list_items; c.selected_index = i % #list_items + 1
    end},
    {'joystick', function(c)
        c.position = {x = 0, y = 0}; c.mag = 0
    end},
    {'label', function(c, i)
        c.text = string.format('label_%02d', i); c.text_color = black
    end},
    {'listbox', function(c, i)
        c.items = list_items; c.selected_index = i % #list_items + 1
    end},
    {'menu', function(c) c.items = menu_items end},
    {'numberbox', function(c, i)
        c.value = i; c.places = 2; c.show_negative = true
    end},
    {'panel', function() end},
    {'scrollbar', function(c)
        c.value = 0.5; c.ratio = 0.35
    end},
    {'spinner', function(c, i)
        c.value = i; c.increment = 1; c.minimum_value = 0; c.maximum_value = 99
    end},
    {'tabcontrol', function(c)
        c.items = tab_items; c.selected_index = 1
    end},
    {'textbox', function(c, i) c.text = string.format('text_%02d', i) end},
    {'toggle_button', function(c, i)
        c.text = string.format('T%02d', i); c.is_checked = i % 2 == 0
    end},
    {'trackbar', function(c) c.value = 0.5 end},
}

-- Reserve public UID ranges, including room for composite controls' children.
local function uid_layout(u)
    local next_uid = 1
    local function allocate(count)
        local uid = next_uid
        next_uid = uid + count
        return uid
    end
    local ids = {viewport = allocate(u.panel_uids()), nested = {}, groups = {}}
    for level = 1, depth do ids.nested[level] = allocate(u.panel_uids()) end
    for _, builder in ipairs(builders) do
        local name = builder[1]
        local stride
        if name == 'menu' then
            stride = 256 -- Same reservation as the demo, including menu descendants.
        elseif name == 'tabcontrol' then
            stride = u.tabcontrol_uids(#tab_items)
        else
            stride = u[name .. '_uids']()
        end
        ids.groups[name] = {first = allocate(stride * instance_count), stride = stride}
    end
    return ids
end

local cached_u, cached_ids
local function ids_for(u)
    if cached_u ~= u then cached_u, cached_ids = u, uid_layout(u) end
    return cached_ids
end

local function place(u, frame_index)
    local ids = ids_for(u)
    local function controls(width, height)
        local x_step = math.max(1, (width - 120 - 8) / 9)
        local y_step = math.max(1, (height - 60) / 4)
        for _, builder in ipairs(builders) do
            local name = builder[1]
            local group = ids.groups[name]
            for index = 1, instance_count do
                local c = {
                    uid = group.first + (index - 1) * group.stride,
                    x = 4 + (index - 1) % 10 * x_step,
                    y = 4 + math.floor((index - 1) / 10) * y_step,
                    w = math.min(120, x_step + 24),
                    h = 52,
                }
                builder[2](c, index)
                u[name](c)
            end
        end
    end
    local function nested(level, width, height)
        if level > depth then
            controls(width, height); return
        end
        local w, h = math.max(1, width - 4), math.max(1, height - 4)
        u.panel({
            uid = ids.nested[level],
            x = 2,
            y = 2,
            w = w,
            h = h,
            x_overflow = 'clip',
            y_overflow = 'clip',
        }, function() nested(level + 1, w, h) end)
    end
    u.panel({
        uid = ids.viewport,
        x = 8,
        y = 8,
        w = 1264,
        h = u.pct(1) - u.px(16),
        fill = {r = 246, g = 247, b = 250},
        stroke = {r = 222, g = 225, b = 231},
        x_overflow = 'clip',
        y_overflow = 'clip',
        hittestable = false,
    }, function() nested(1, 1264, 884) end)
end

local function bounds(u, uid)
    local data = u.internal.control_data[uid]
    local r = data and data.render_rect
    assert(r, 'stress1: missing arranged bounds for UID ' .. uid)
    for _, key in ipairs({'x', 'y', 'width', 'height'}) do
        local value = r[key]
        assert(type(value) == 'number' and value == value and math.abs(value) < math.huge,
            'stress1: non-finite ' .. key .. ' for UID ' .. uid)
    end
    assert(r.width > 0 and r.height > 0, 'stress1: empty bounds for UID ' .. uid)
    return r
end

local function validate(u)
    local ids = ids_for(u)
    local parent = bounds(u, ids.viewport)
    assert(parent.x == 8 and parent.y == 8 and parent.width == 1264 and parent.height == 884,
        'stress1: expected a 1280x900 frame')
    for level = 1, depth do
        local child = bounds(u, ids.nested[level])
        assert(math.abs(child.x - parent.x - 2) < 0.001
            and math.abs(child.y - parent.y - 2) < 0.001
            and math.abs(child.width - parent.width + 4) < 0.001
            and math.abs(child.height - parent.height + 4) < 0.001,
            'stress1: nested panel inset mismatch')
        parent = child
    end
    for _, builder in ipairs(builders) do
        local group = ids.groups[builder[1]]
        for index = 1, instance_count do
            bounds(u, group.first + (index - 1) * group.stride)
        end
    end
    local buttons = ids.groups.button
    local x_step, y_step = (parent.width - 128) / 9, (parent.height - 60) / 4
    for index = 1, instance_count do
        local r = bounds(u, buttons.first + (index - 1) * buttons.stride)
        assert(math.abs(r.x - parent.x - 4 - (index - 1) % 10 * x_step) < 0.001
            and math.abs(r.y - parent.y - 4 - math.floor((index - 1) / 10) * y_step) < 0.001
            and math.abs(r.width - 120) < 0.001 and math.abs(r.height - 52) < 0.001,
            'stress1: overlapping 10x5 grid mismatch')
    end
    return true
end

return {
    name = 'stress1',
    description = '50 of each of 18 public controls in an overlapping 10x5 grid, inside ten clipped panels and a viewport.',
    expected_controls = 911, -- 18 * 50 + 10 nested panels + viewport; excludes generated children.
    place = place,
    validate = validate,
}
