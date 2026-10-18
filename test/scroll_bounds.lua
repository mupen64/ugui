-- Focused scroll-stage regressions. Run: python build.py && lua test/scroll_bounds.lua
local source = debug.getinfo(1, 'S').source:sub(2)
local root = source:match('^(.*[/\\])test[/\\]scroll_bounds%.lua$') or './'
local function upvalue(fn, name)
    for i = 1, math.huge do
        local key, value = debug.getupvalue(fn, i)
        assert(key, 'missing scroll-stage upvalue: ' .. name)
        if key == name then return value end
    end
end

local function fixture()
    local u = assert(loadfile(root .. 'build/ugui-amalgamated.lua'))()
    local layout = upvalue(u.end_frame, 'layout_scene')
    local prepare = upvalue(layout, 'layout_include_scroll_descendants')
    local update = upvalue(layout, 'layout_update_scroll_metrics')
    local uid = 0
    local function node(x, y, w, h, properties, children)
        uid = uid + 1000
        local control = properties or {}
        control.uid = uid
        u.internal.control_data[uid] = {render_rect = {x = x, y = y, width = w, height = h}}
        return {control = control, order = uid, children = children or {}}
    end
    return u, node, prepare, update
end

local function equal(actual, expected, label)
    assert(actual == expected, label .. ': expected ' .. tostring(expected) .. ', got ' .. tostring(actual))
end

-- Original recursive bounds oracle: deliberately independent of the cache.
local function expected_metrics(u, node)
    local expected = {}
    local function visit(owner)
        local c = owner.control
        local d = u.internal.control_data[c.uid]
        local r = d.render_rect
        local right, bottom = r.x + r.width, r.y + r.height
        local function include(child)
            if child.control._ugui_scrollbar_owner_uid == c.uid then return end
            local cr = u.internal.control_data[child.control.uid].render_rect
            right = math.max(right, cr.x + cr.width)
            bottom = math.max(bottom, cr.y + cr.height)
            for _, nested in ipairs(child.children) do include(nested) end
        end
        for _, child in ipairs(owner.children) do include(child) end
        if d.desired_size then
            right = math.max(right, r.x + d.desired_size.x)
            bottom = math.max(bottom, r.y + d.desired_size.y)
        end
        local w, h = math.max(r.width, right - r.x), math.max(r.height, bottom - r.y)
        local hx = c.x_overflow == 'scroll' and w > r.width
        local hy = c.y_overflow == 'scroll' and h > r.height
        local corner = hx and hy and u.scrollbar_base.scrollbar_thickness or 0
        if not c._ugui_scrollbar_owner_uid then
            expected[c.uid] = {
                ugui_scroll_content_width = w + corner,
                ugui_scroll_content_height = h + corner,
                ugui_scroll_range_x = c.x_overflow == 'scroll' and w + corner - r.width or 0,
                ugui_scroll_range_y = c.y_overflow == 'scroll' and h + corner - r.height or 0,
                ugui_scroll_has_x = hx,
                ugui_scroll_has_y = hy,
                ugui_scroll_x = hx and u.internal.clamp(d.ugui_scroll_x or 0, 0, 1) or 0,
                ugui_scroll_y = hy and u.internal.clamp(d.ugui_scroll_y or 0, 0, 1) or 0,
            }
        end
        for _, child in ipairs(owner.children) do visit(child) end
    end
    visit(node)
    return expected
end

local function check(u, tree, prepare, update)
    local expected = expected_metrics(u, tree)
    prepare(tree)
    update(tree)
    for uid, fields in pairs(expected) do
        for key, value in pairs(fields) do
            equal(u.internal.control_data[uid][key], value, uid .. ' ' .. key)
        end
    end
end

local function semantics()
    local u, node, prepare, update = fixture()
    local leaf = node(-80, -70, 10, 10)
    local clipped = node(20, 30, 40, 50, {x_overflow = 'hidden', y_overflow = 'hidden'}, {leaf})
    local nested = node(10, 20, 60, 70, {x_overflow = 'scroll', y_overflow = 'scroll'}, {clipped})
    local tree = node(5, 7, 100, 110, {x_overflow = 'scroll', y_overflow = 'scroll'}, {nested})
    local function bar(owner, axis, x, y, w, h)
        local b = node(x, y, w, h, {
            _ugui_scrollbar_owner_uid = owner.control.uid, _ugui_scrollbar_axis = axis,
        })
        owner.children[#owner.children + 1] = b
        return b
    end
    -- Stale nested bars extend far past the content. Their owner must ignore
    -- them, but ancestors must see them BEFORE update collapses the bars.
    local nested_x = bar(nested, 'x', 400, 30, 90, 12)
    bar(nested, 'y', 30, 500, 12, 80)
    bar(tree, 'x', 900, 900, 300, 300)
    bar(tree, 'y', 900, 900, 300, 300)
    check(u, tree, prepare, update)
    equal(u.internal.control_data[nested.control.uid].ugui_scroll_has_x, false, 'own stale bar excluded')
    equal(u.internal.control_data[nested_x.control.uid].render_rect.width, 0, 'nested bar collapses')
    equal(u.internal.control_data[tree.control.uid].ugui_scroll_has_x, true, 'ancestor sees old nested bar')

    -- Recompute from new rectangles, not persistent cached extents. Desired
    -- sizes affect only their owner; hidden descendants still contribute.
    u.internal.control_data[leaf.control.uid].render_rect = {x = 200, y = 240, width = 10, height = 20}
    u.internal.control_data[clipped.control.uid].desired_size = {x = 1000, y = 2000}
    u.internal.control_data[nested.control.uid].ugui_scroll_x = 2
    u.internal.control_data[nested.control.uid].ugui_scroll_y = -1
    tree.control.x_overflow = 'hidden'
    check(u, tree, prepare, update)
    equal(u.internal.control_data[tree.control.uid].ugui_scroll_range_x, 0, 'disabled horizontal range')
    equal(u.internal.control_data[nested.control.uid].ugui_scroll_x, 1, 'horizontal clamp')
    equal(u.internal.control_data[nested.control.uid].ugui_scroll_y, 0, 'vertical clamp')
end

local function operation_count(size, enabled)
    local u, node, prepare, update = fixture()
    local tree = node(0, 0, 10, 10)
    for _ = 2, size do
        tree = node(0, 0, 10, 10, enabled and {y_overflow = 'scroll'} or {}, {tree})
    end
    local original_max, count = math.max, 0
    math.max = function(...)
        count = count + 1
        return original_max(...)
    end
    local ok, err = xpcall(function()
        prepare(tree); update(tree)
    end, debug.traceback)
    math.max = original_max
    assert(ok, err)
    assert(count <= 12 * size, 'scroll bounds work must remain linear: ' .. count)
    return count
end

local function offsets()
    local u, node, prepare, update = fixture()
    local content = node(300, 250, 50, 40)
    local nested = node(30, 40, 80, 60, {x_overflow = 'scroll', y_overflow = 'scroll'}, {content})
    local tree = node(10, 20, 100, 100, {x_overflow = 'scroll', y_overflow = 'scroll'}, {nested})
    local function bar(owner, axis)
        local result = node(0, 0, 0, 0, {_ugui_scrollbar_owner_uid = owner.control.uid,
            _ugui_scrollbar_axis = axis})
        owner.children[#owner.children + 1] = result
        return result
    end
    local root_x, root_y = bar(tree, 'x'), bar(tree, 'y')
    local nested_x, nested_y = bar(nested, 'x'), bar(nested, 'y')
    local function data(n) return u.internal.control_data[n.control.uid] end
    data(tree).ugui_scroll_x, data(tree).ugui_scroll_y = 0.5, 0.25
    data(nested).ugui_scroll_x, data(nested).ugui_scroll_y = 0.25, 0.5
    local expected = expected_metrics(u, tree)
    prepare(tree)
    update(tree)
    for uid, fields in pairs(expected) do
        for key, value in pairs(fields) do equal(u.internal.control_data[uid][key], value, key) end
    end
    local dx = data(tree).ugui_scroll_range_x * 0.5
    local dy = data(tree).ugui_scroll_range_y * 0.25
    local nx = data(nested).ugui_scroll_range_x * 0.25
    local ny = data(nested).ugui_scroll_range_y * 0.5
    equal(data(tree).render_rect.x, 10, 'root stays fixed')
    equal(data(nested).render_rect.x, 30 - dx, 'nested inherits horizontal offset')
    equal(data(nested).render_rect.y, 40 - dy, 'nested inherits vertical offset')
    equal(data(content).render_rect.x, 300 - dx - nx, 'content accumulates horizontal offsets')
    equal(data(content).render_rect.y, 250 - dy - ny, 'content accumulates vertical offsets')
    for _, pair in ipairs({{tree, root_x}, {tree, root_y}, {nested, nested_x}, {nested, nested_y}}) do
        local owner, scrollbar = pair[1], pair[2]
        equal(data(scrollbar).render_rect.x, data(owner).render_rect.x + scrollbar.control.x,
            'bar follows owner, not content horizontal scroll')
        equal(data(scrollbar).render_rect.y, data(owner).render_rect.y + scrollbar.control.y,
            'bar follows owner, not content vertical scroll')
    end
end

semantics()
print('PASS old rectangle bounds, scrollbar ownership, clipping, desired sizes, disabled axes and cache refresh')
offsets()
print('PASS fused metrics and offsets preserve nested scrolling and scrollbar ownership')
for _, enabled in ipairs({false, true}) do
    local small, large = operation_count(64, enabled), operation_count(256, enabled)
    assert(large <= small * 4 + 16, 'quadrupling depth must not cause quadratic bounds work')
end
print('PASS deterministic linear bounds operation count (disabled and vertical-only axes)')
