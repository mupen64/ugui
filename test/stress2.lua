--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

-- Placement-only version of demos/demo.lua's stress2 page. The caller owns frames.
local instance_count, depth = 50, 10
local black = {r = 0, g = 0, b = 0}
local directions = {'row', 'row-reverse', 'column', 'column-reverse'}
local distributions = {'start', 'center', 'space-between', 'space-around', 'space-evenly'}
local alignments = {'start', 'center', 'end', 'stretch'}
local chip_text = {'Auto size', '30% + px', 'Min / max', 'Grow / shrink'}

local function uid_layout(u)
    local p, l = 1, 1
    return {
        viewport = 1,
        caption = 1 + p,
        columns = 1 + p + l,
        panel = p,
        label = l,
        column_stride = depth * (p * 3 + l * 7),
        level_stride = p * 3 + l * 6,
    }
end

local resolved_uids = {}

local function place_control(u, name, control, children)
    resolved_uids[control.uid] = u.internal.resolve_uid(control.uid)
    return u[name](control, children)
end

local function place_column(u, first_uid, column, time)
    local next_uid = first_uid
    local function allocate(count)
        local uid = next_uid
        next_uid = uid + count
        return uid
    end
    local function place_level(level)
        local phase = time * 1.4 + level * 0.7 + column * 0.23
        local animated = level % 3 == 0
        -- Wrapper padding provides the demo's animated margin-like spacing.
        local margin_x = animated and 4 + 4 * math.sin(phase) or 2
        local margin_y = animated and 3 + 3 * math.cos(phase * 0.8) or 2
        place_control(u, 'panel', {
            uid = allocate(1),
            layout = u.flex():direction('column'):gap(3):shrink(0),
            w = level == 1 and 580 or u.pct(1),
            h = u.auto(),
            minw = level == 1 and 580 or 0,
            px = margin_x,
            py = margin_y,
            fill = {r = 225 + level * 2, g = 232 + level, b = 250 - level},
            stroke = {r = 130 + level * 6, g = 155, b = 190},
        }, function()
            place_control(u, 'panel', {
                uid = allocate(1),
                layout = u.flex():direction(level % 2 == 0 and 'row-reverse' or 'row')
                    :gap(u.pct(0.01) + u.px(2)):align_items('center'),
                w = u.pct(1),
                h = u.auto(),
                p = 2,
            }, function()
                place_control(u, 'label', {
                    uid = allocate(1),
                    layout = u.flex():basis(u.pct(0.6)):grow(1):shrink(1),
                    minw = 60,
                    maxw = 360,
                    h = u.auto(),
                    text = string.format('Column %02d / level %02d', column, level),
                    wrap = true,
                })
                place_control(u, 'label', {
                    uid = allocate(1),
                    layout = u.flex():basis(80):grow(1):shrink(2):align_self('end'),
                    minw = 40,
                    maxw = 160,
                    h = u.auto(),
                    text = animated and 'Moving x/y spacing' or 'Intrinsic + flex',
                    wrap = true,
                    text_color = {r = 65, g = 90, b = 130},
                })
            end)
            place_control(u, 'panel', {
                uid = allocate(1),
                layout = u.flex():direction(directions[(level - 1) % #directions + 1])
                    :wrap(level % 2 == 0 and 'wrap-reverse' or 'wrap')
                    :gap(4, 3):justify_content(distributions[(level - 1) % #distributions + 1])
                    :align_items(alignments[(level - 1) % #alignments + 1]):align_content('space-around'),
                w = u.pct(1) - u.px(4),
                h = level % 4 < 2 and 58 or 76,
                p = 2,
            }, function()
                for item = 1, 4 do
                    place_control(u, 'label', {
                        uid = allocate(1),
                        layout = u.flex():basis(u.pct(0.3) + u.px(item * 2))
                            :grow(item % 2):shrink(item):align_self(item == 4 and 'center' or 'auto'),
                        w = u.auto(),
                        h = u.auto(),
                        minw = 42,
                        maxw = 150,
                        minh = 16,
                        maxh = 30,
                        px = 3,
                        py = 1,
                        text = chip_text[item],
                        fill = {r = 248 - item * 8, g = 245, b = 220 + item * 6},
                        text_color = black,
                        wrap = true,
                    })
                end
            end)
            if level < depth then
                place_level(level + 1)
            else
                place_control(u, 'label', {
                    uid = allocate(1),
                    layout = u.flex():align_self('center'):shrink(0),
                    w = u.pct(0.75) + u.px(8),
                    h = u.auto(),
                    p = 4,
                    text = 'Ten levels deep: percentage sizing, intrinsic measurement, wrapping and animated spacing.',
                    wrap = true,
                    fill = {r = 210, g = 239, b = 221},
                })
            end
        end)
    end
    place_level(1)
end

local function place(u, frame_index)
    local ids = uid_layout(u)
    local time = frame_index / 60
    place_control(u, 'label', {
        uid = ids.caption,
        x = 8,
        y = 4,
        w = 1264,
        h = 32,
        text = '50 horizontal flex columns / 10 levels each / animated x-y spacing. Scroll to explore.',
        wrap = true,
        hittestable = false,
    })
    place_control(u, 'panel', {
        uid = ids.viewport,
        x = 8,
        y = 40,
        w = 1264,
        h = 852,
        layout = u.flex():direction('row'):gap(12):align_items('start'),
        p = 8,
        x_overflow = 'scroll',
        y_overflow = 'scroll',
        fill = {r = 246, g = 247, b = 250},
    }, function()
        for column = 1, instance_count do
            place_column(u, ids.columns + (column - 1) * ids.column_stride, column, time)
        end
    end)
end

local function bounds(u, uid)
    local data = u.internal.control_data[resolved_uids[uid] or uid]
    local r = data and data.render_rect
    assert(r, 'stress2: missing arranged bounds for UID ' .. uid)
    for _, key in ipairs({'x', 'y', 'width', 'height'}) do
        local value = r[key]
        assert(type(value) == 'number' and value == value and math.abs(value) < math.huge,
            'stress2: non-finite ' .. key .. ' for UID ' .. uid)
    end
    assert(r.width > 0 and r.height > 0, 'stress2: empty bounds for UID ' .. uid)
    return r
end

-- Arranged rectangles include padding; the demo's widths and min/max constrain content.
local function content_size(u, uid, r)
    local data = u.internal.control_data[resolved_uids[uid] or uid]
    return r.width - data.ugui_padding_left - data.ugui_padding_right,
        r.height - data.ugui_padding_top - data.ugui_padding_bottom
end

local function validate(u)
    local ids = uid_layout(u)
    local viewport = bounds(u, ids.viewport)
    bounds(u, ids.caption)
    local viewport_width, viewport_height = content_size(u, ids.viewport, viewport)
    assert(viewport.x == 8 and viewport.y == 40 and viewport_width == 1264 and viewport_height == 852,
        'stress2: expected a 1280x900 frame')
    local previous
    for column = 1, instance_count do
        local first = ids.columns + (column - 1) * ids.column_stride
        local outer = bounds(u, first)
        local outer_width = content_size(u, first, outer)
        assert(math.abs(outer_width - 580) < 0.001, 'stress2: column content width must be 580')
        if previous then
            assert(math.abs(outer.x - previous.x - previous.width - 12) < 0.001
                and math.abs(outer.y - previous.y) < 0.001,
                'stress2: columns must be side-by-side with a 12px gap')
        end
        previous = outer
        local parent
        for level = 1, depth do
            local uid = first + (level - 1) * ids.level_stride
            local panel = bounds(u, uid)
            if parent then
                assert(panel.y > parent.y and math.abs(content_size(u, uid, panel) - 580) < 0.001,
                    'stress2: nested column geometry mismatch')
            end
            parent = panel
            bounds(u, uid + ids.panel)                     -- Header wrapper.
            bounds(u, uid + ids.panel * 2)                 -- Header title.
            bounds(u, uid + ids.panel * 2 + ids.label)     -- Header subtitle.
            bounds(u, uid + ids.panel * 2 + ids.label * 2) -- Chip wrapper.
            for item = 0, 3 do
                local chip_uid = uid + ids.panel * 3 + ids.label * (2 + item)
                local chip = bounds(u, chip_uid)
                local width, height = content_size(u, chip_uid, chip)
                assert(width >= 42 - 0.001 and width <= 150 + 0.001
                    and height >= 16 - 0.001 and height <= 30 + 0.001,
                    'stress2: chip min/max bounds mismatch')
            end
        end
        local leaf = bounds(u, first + depth * ids.level_stride)
        assert(leaf.y > parent.y and leaf.width < parent.width,
            'stress2: deepest intrinsic label geometry mismatch')
    end
    local data = u.internal.control_data[ids.viewport]
    assert(data.ugui_scroll_has_x and data.ugui_scroll_has_y,
        'stress2: viewport must overflow on both axes')
    assert(data.ugui_scroll_range_x > 27000 and data.ugui_scroll_range_y > 0,
        'stress2: missing scrollable column extent')
    return true
end

return {
    name = 'stress2',
    description = '50 side-by-side 580px flex columns, ten levels deep, with headers, wrapping chips, intrinsic labels and deterministic animated padding in a scrolling viewport.',
    expected_controls = 4552, -- 50 * (10 * (3 panels + 6 labels) + leaf label) + caption + viewport.
    place = place,
    validate = validate,
}
