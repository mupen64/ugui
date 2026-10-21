local source = debug.getinfo(1, 'S').source:sub(2)
local root = source:match('^(.*[/\\])test[/\\]flex%.lua$') or './'
local amalgamation = root .. 'build/ugui-amalgamated.lua'
local filter = arg and arg[1]

local function noop() end
local renderer = {
    save = noop,
    restore = noop,
    scale = noop,
    set_alpha = noop,
    clip = noop,
    begin_path = noop,
    rect = noop,
    fill = noop,
    stroke = noop,
}

painter = {current = function() return renderer end}

local cases = {}
local function case(name, run)
    cases[#cases + 1] = {name = name, run = run}
end

local function near(actual, expected, label)
    assert(type(actual) == 'number' and actual == actual
        and math.abs(actual - expected) <= 1e-6,
        ('%s: expected %.10g, got %s'):format(label, expected, tostring(actual)))
end

local next_uid
local function panel(properties, children)
    properties = properties or {}
    next_uid = next_uid + 1000
    properties.uid = next_uid
    return {control = properties, children = children or {}}
end

local function measured(w, h, properties)
    properties = properties or {}
    properties.measure = function() return {x = w, y = h} end
    return panel(properties)
end

local function mount(u, node)
    node._uid = u.internal.resolve_uid(node.control.uid)
    local place = node.place or u.panel
    place(node.control, function()
            for _, child in ipairs(node.children) do mount(u, child) end
        end)
end

local function frame(u, tree, width, height)
    u.begin_frame({
        mouse_position = {x = -10000, y = -10000},
        mouse_events = {},
        key_events = {},
        window_size = {x = width or 800, y = height or 600},
        scale = 1,
    }, {
        plaintext = true,
        text_antialiased = false,
        text_color = '#000000',
        font_size = 12,
        font_name = 'unused',
        icon_size = 12,
    })
    mount(u, tree)
    u.end_frame()
end

local function data(u, node)
    return assert(u.internal.control_data[node._uid or node.control._uid], 'missing control data')
end

local function rect(u, node, x, y, w, h)
    local actual = assert(data(u, node).render_rect, 'missing arranged rectangle')
    local label = 'uid ' .. node.control.uid .. ' '
    near(actual.x, x, label .. 'x')
    near(actual.y, y, label .. 'y')
    near(actual.width, w, label .. 'width')
    near(actual.height, h, label .. 'height')
end

local function container(u, children, properties)
    properties = properties or {}
    properties.w = properties.w or 100
    properties.h = properties.h or 60
    properties.layout = properties.layout or u.flex():align_items('start')
    return panel(properties, children)
end

for _, spec in ipairs({
    {'row', 0, 0, 25, 0}, {'row-reverse', 80, 0, 45, 0},
    {'column', 0, 0, 0, 15}, {'column-reverse', 0, 50, 0, 25},
}) do
    case('direction ' .. spec[1], function(u)
        local a, b = panel({w = 20, h = 10}), panel({w = 30, h = 20})
        local tree = container(u, {a, b}, {
            layout = u.flex():direction(spec[1]):gap(5):align_items('start'),
        })
        frame(u, tree)
        rect(u, a, spec[2], spec[3], 20, 10)
        rect(u, b, spec[4], spec[5], 30, 20)
    end)
end

for _, reverse in ipairs({false, true}) do
    for _, direction in ipairs({'row', 'column'}) do
        case(direction .. ' ' .. (reverse and 'wrap-reverse' or 'wrap'), function(u)
            local a, b, c = panel({w = 40, h = 20}), panel({w = 40, h = 20}), panel({w = 40, h = 20})
            local row = direction == 'row'
            if not row then
                for _, n in ipairs({a, b, c}) do n.control.w, n.control.h = 20, 40 end
            end
            local tree = container(u, {a, b, c}, {
                w = row and 90 or 70,
                h = row and 70 or 90,
                layout = u.flex():direction(direction):wrap(reverse and 'wrap-reverse' or 'wrap')
                    :gap(10, 5):align_content('start'):align_items('start'),
            })
            frame(u, tree)
            if row then
                rect(u, a, 0, reverse and 50 or 0, 40, 20)
                rect(u, b, 50, reverse and 50 or 0, 40, 20)
                rect(u, c, 0, 25, 40, 20)
            else
                rect(u, a, reverse and 50 or 0, 0, 20, 40)
                rect(u, b, reverse and 50 or 0, 50, 20, 40)
                rect(u, c, 25, 0, 20, 40)
            end
        end)
    end
end

case('wrap boundary fits exactly and oversized first item stays on first line', function(u)
    local a, b, c = panel({w = 45, h = 10}), panel({w = 45, h = 10}),
        panel({w = 120, h = 10, layout = u.flex():shrink(0)})
    local tree = container(u, {a, b, c}, {
        layout = u.flex():wrap(true):gap(10, 4)
            :align_items('start'):align_content('start'),
    })
    frame(u, tree)
    rect(u, a, 0, 0, 45, 10)
    rect(u, b, 55, 0, 45, 10)
    rect(u, c, 0, 14, 120, 10)
end)

for _, kind in ipairs({'number', 'px', 'pct', 'mixed'}) do
    case('gap units ' .. kind, function(u)
        local gap = kind == 'number' and 10 or kind == 'px' and u.px(10)
            or kind == 'pct' and u.pct(0.1) or u.pct(0.05) + u.px(5)
        local a, b, c = panel({w = 40, h = 10}), panel({w = 40, h = 10}), panel({w = 40, h = 10})
        local tree = container(u, {a, b, c}, {
            w = 100,
            h = 100,
            layout = u.flex():gap(gap):wrap(true):align_items('start'):align_content('start'),
        })
        frame(u, tree)
        rect(u, a, 0, 0, 40, 10)
        rect(u, b, 50, 0, 40, 10)
        rect(u, c, 0, 20, 40, 10)
    end)
end

case('percentage cross gap resolves against cross axis', function(u)
    local a, b = panel({w = 60, h = 10}), panel({w = 60, h = 10})
    local tree = container(u, {a, b}, {
        h = 80,
        layout = u.flex():wrap(true):gap(u.pct(0.1), u.pct(0.25))
            :align_content('start'):align_items('start'),
    })
    frame(u, tree)
    rect(u, b, 0, 30, 60, 10)
end)

for _, spec in ipairs({
    {'start', 0, 30}, {'flex-start', 0, 30}, {'end', 50, 80},
    {'flex-end', 50, 80}, {'center', 25, 55}, {'space-between', 0, 80},
    {'space-around', 12.5, 67.5}, {'space-evenly', 50 / 3, 190 / 3},
}) do
    case('justify ' .. spec[1], function(u)
        local a, b = panel({w = 20, h = 10}), panel({w = 20, h = 10})
        frame(u, container(u, {a, b}, {
            layout = u.flex():gap(10)
                :justify_content(spec[1]):align_items('start'),
        }))
        rect(u, a, spec[2], 0, 20, 10)
        rect(u, b, spec[3], 0, 20, 10)
    end)
end

case('justify space-between singleton', function(u)
    local a = panel({w = 20, h = 10})
    frame(u, container(u, {a}, {layout = u.flex():justify_content('space-between'):align_items('start')}))
    rect(u, a, 0, 0, 20, 10)
end)

for _, spec in ipairs({{'start', 0}, {'flex-start', 0}, {'end', 50}, {'flex-end', 50}, {'center', 25}}) do
    case('align_items ' .. spec[1], function(u)
        local a = panel({w = 20, h = 10})
        frame(u, container(u, {a}, {layout = u.flex():align_items(spec[1])}))
        rect(u, a, 0, spec[2], 20, 10)
    end)
end

case('stretch only auto cross dimensions and respects cross constraints', function(u)
    local a, b, c = measured(20, 10), panel({w = 20, h = 10}), measured(20, 10, {maxh = 30, py = 2})
    frame(u, container(u, {a, b, c}, {layout = u.flex()}))
    rect(u, a, 0, 0, 20, 60)
    rect(u, b, 20, 0, 20, 10)
    rect(u, c, 40, 0, 20, 34)
end)

case('align_self overrides and auto inherits', function(u)
    local a = panel({w = 20, h = 10, layout = u.flex():align_self('end')})
    local b = panel({w = 20, h = 10, layout = u.flex():align_self('auto')})
    local c = measured(20, 10, {layout = u.flex():align_self('stretch')})
    frame(u, container(u, {a, b, c}, {layout = u.flex():align_items('center')}))
    rect(u, a, 0, 50, 20, 10)
    rect(u, b, 20, 25, 20, 10)
    rect(u, c, 40, 0, 20, 60)
end)

for _, spec in ipairs({
    {'start', 0, 15, 10}, {'end', 35, 50, 10}, {'center', 17.5, 32.5, 10},
    {'space-between', 0, 50, 10}, {'space-around', 8.75, 41.25, 10},
    {'space-evenly', 35 / 3, 115 / 3, 10}, {'stretch', 0, 32.5, 27.5},
}) do
    case('align_content ' .. spec[1], function(u)
        local a, b = measured(60, 10), measured(60, 10)
        frame(u, container(u, {a, b}, {layout = u.flex():wrap(true):gap(0, 5):align_content(spec[1])}))
        rect(u, a, 0, spec[2], 60, spec[4])
        rect(u, b, 0, spec[3], 60, spec[4])
    end)
end

case('grow weighted distribution excludes gaps', function(u)
    local a = panel({w = 20, h = 10, layout = u.flex():grow(1)})
    local b = panel({w = 20, h = 10, layout = u.flex():grow(3)})
    frame(u, container(u, {a, b}, {layout = u.flex():gap(20):align_items('start')}))
    rect(u, a, 0, 0, 30, 10)
    rect(u, b, 50, 0, 50, 10)
end)

case('grow max freezing redistributes remaining space', function(u)
    local a = panel({w = 20, h = 10, maxw = 30, layout = u.flex():grow(1)})
    local b = panel({w = 20, h = 10, layout = u.flex():grow(1)})
    frame(u, container(u, {a, b}))
    rect(u, a, 0, 0, 30, 10)
    rect(u, b, 30, 0, 70, 10)
end)

case('fractional grow leaves unused space for justify', function(u)
    local a = panel({w = 20, h = 10, layout = u.flex():grow(0.25)})
    local b = panel({w = 20, h = 10, layout = u.flex():grow(0.25)})
    frame(u, container(u, {a, b}, {layout = u.flex():justify_content('end'):align_items('start')}))
    rect(u, a, 30, 0, 35, 10)
    rect(u, b, 65, 0, 35, 10)
end)

case('shrink weights multiply basis', function(u)
    local a = panel({w = 80, h = 10, layout = u.flex():shrink(1)})
    local b = panel({w = 40, h = 10, layout = u.flex():shrink(2)})
    frame(u, container(u, {a, b}, {w = 90}))
    rect(u, a, 0, 0, 65, 10)
    rect(u, b, 65, 0, 25, 10)
end)

case('shrink min freezing redistributes deficit', function(u)
    local a, b = panel({w = 80, h = 10, minw = 70}), panel({w = 80, h = 10})
    frame(u, container(u, {a, b}))
    rect(u, a, 0, 0, 70, 10)
    rect(u, b, 70, 0, 30, 10)
end)

case('shrink zero permits overflow', function(u)
    local a = panel({w = 70, h = 10, layout = u.flex():shrink(0)})
    local b = panel({w = 70, h = 10, layout = u.flex():shrink(0)})
    frame(u, container(u, {a, b}))
    rect(u, a, 0, 0, 70, 10)
    rect(u, b, 70, 0, 70, 10)
end)

case('basis pixel percentage and auto use content sizes', function(u)
    local a = measured(90, 10, {layout = u.flex():basis(u.px(20))})
    local b = panel({w = 90, h = 10, layout = u.flex():basis(u.pct(0.25))})
    local c = measured(30, 10, {layout = u.flex():basis(u.auto())})
    frame(u, container(u, {a, b, c}, {w = 200}))
    rect(u, a, 0, 0, 20, 10)
    rect(u, b, 20, 0, 50, 10)
    rect(u, c, 70, 0, 30, 10)
end)

case('basis auto prefers explicit dimension over measured content', function(u)
    local a = measured(70, 10, {w = 25, layout = u.flex():basis(u.auto())})
    frame(u, container(u, {a}))
    rect(u, a, 0, 0, 25, 10)
end)

case('padding and percentage constraints use parent content box', function(u)
    local a = measured(90, 10, {px = 3, py = 2, maxw = u.pct(0.25), layout = u.flex():grow(1)})
    local b = measured(10, 10, {px = 5, minw = u.pct(0.25), layout = u.flex():grow(1)})
    local tree = container(u, {a, b}, {
        x = 7,
        y = 11,
        w = 200,
        h = 40,
        pl = 10,
        pr = 20,
        pt = 3,
        pb = 7,
        layout = u.flex():gap(4):align_items('start'),
    })
    frame(u, tree)
    rect(u, tree, 7, 11, 230, 50)
    rect(u, a, 17, 14, 56, 14)
    rect(u, b, 77, 14, 140, 10)
end)

case('basis excludes padding and min max constrain content', function(u)
    local a = measured(1, 1, {p = 5, maxw = 30, layout = u.flex():basis(20):grow(1)})
    local b = measured(1, 1, {layout = u.flex():basis(20):grow(1)})
    frame(u, container(u, {a, b}))
    rect(u, a, 0, 0, 40, 11)
    rect(u, b, 40, 0, 60, 1)
end)

case('auto container measures flex extents including gaps and padding', function(u)
    local a, b = measured(20, 10), measured(30, 15)
    local tree = panel({p = 4, layout = u.flex():gap(5):align_items('start')}, {a, b})
    frame(u, tree)
    rect(u, tree, 0, 0, 63, 23)
    rect(u, a, 4, 4, 20, 10)
    rect(u, b, 29, 4, 30, 15)
end)

case('auto wrapped height under definite width', function(u)
    local a, b, c = measured(40, 10), measured(40, 20), measured(40, 30)
    local tree = panel({w = 90, p = 2, layout = u.flex():wrap(true):gap(10, 5):align_items('start')}, {a, b, c})
    frame(u, tree)
    rect(u, tree, 0, 0, 94, 59)
    rect(u, c, 2, 27, 40, 30)
end)

case('auto width max constraint determines wrapped intrinsic height', function(u)
    local a, b, c = measured(40, 10), measured(40, 20), measured(40, 30)
    local tree = panel({maxw = 90, layout = u.flex():wrap(true):gap(10, 5):align_items('start')}, {a, b, c})
    frame(u, tree)
    rect(u, tree, 0, 0, 90, 55)
    rect(u, c, 0, 25, 40, 30)
end)

case('nested wrapped auto cross size follows assigned shrunken width', function(u)
    local a, b, c = measured(40, 10), measured(40, 10), measured(40, 10)
    local inner = panel({layout = u.flex():wrap(true):gap(5):align_items('start')}, {a, b, c})
    local sibling = panel({w = 10, h = 5, layout = u.flex():shrink(0)})
    local tree = panel({w = 100, layout = u.flex():align_items('start')}, {inner, sibling})
    frame(u, tree)
    rect(u, inner, 0, 0, 90, 25)
    rect(u, c, 0, 15, 40, 10)
    rect(u, tree, 0, 0, 100, 25)
end)

case('nested auto column containing wrapped row', function(u)
    local a, b = measured(60, 10), measured(60, 20)
    local inner = panel({w = 100, layout = u.flex():wrap(true):gap(0, 5):align_items('start')}, {a, b})
    local tail = measured(30, 7)
    local tree = panel({layout = u.flex():direction('column'):gap(3):align_items('start')}, {inner, tail})
    frame(u, tree)
    rect(u, inner, 0, 0, 100, 35)
    rect(u, tail, 0, 38, 30, 7)
    rect(u, tree, 0, 0, 100, 45)
end)

case('outer column stretch remeasures nested wrapped row auto height', function(u)
    local a, b, c = measured(40, 10), measured(40, 10), measured(40, 10)
    local inner = panel({layout = u.flex():direction('row'):wrap(true)}, {a, b, c})
    local tree = panel({w = 100, layout = u.flex():direction('column')}, {inner})
    frame(u, tree)
    rect(u, tree, 0, 0, 100, 20)
    rect(u, inner, 0, 0, 100, 20)
    rect(u, a, 0, 0, 40, 10)
    rect(u, b, 40, 0, 40, 10)
    rect(u, c, 0, 10, 40, 10)
end)

case('outer row stretch remeasures nested wrapped column auto width', function(u)
    local a, b, c = measured(10, 40), measured(10, 40), measured(10, 40)
    local inner = panel({layout = u.flex():direction('column'):wrap(true)}, {a, b, c})
    local tree = panel({h = 100, layout = u.flex():direction('row')}, {inner})
    frame(u, tree)
    rect(u, tree, 0, 0, 20, 100)
    rect(u, inner, 0, 0, 20, 100)
    rect(u, a, 0, 0, 10, 40)
    rect(u, b, 0, 40, 10, 40)
    rect(u, c, 10, 0, 10, 40)
end)

case('plain nonflex keeps offsets and measures child extents', function(u)
    local a = measured(20, 10, {x = 7, y = 9})
    local b = measured(30, 15, {x = 4, y = 2})
    local tree = panel({x = 3, y = 5, p = 2}, {a, b})
    frame(u, tree)
    rect(u, tree, 3, 5, 38, 23)
    rect(u, a, 12, 16, 20, 10)
    rect(u, b, 9, 9, 30, 15)
end)

case('reused controls resolve percentage basis gaps and dimensions every frame', function(u)
    local a = panel({w = u.pct(0.25), h = 10})
    local b = panel({w = 1, h = 10, layout = u.flex():basis(u.pct(0.25))})
    local tree = container(u, {a, b}, {w = u.pct(0.5), layout = u.flex():gap(u.pct(0.1)):align_items('start')})
    for _, width in ipairs({400, 800, 400}) do
        frame(u, tree, width)
        rect(u, a, 0, 0, width / 8, 10)
        rect(u, b, width * 0.175, 0, width / 8, 10)
    end
end)

case('reused controls switch flex direction and then plain layout', function(u)
    local a, b = panel({w = 20, h = 10}), panel({w = 30, h = 15})
    local layout = u.flex():gap(5):align_items('start')
    local tree = container(u, {a, b}, {layout = layout})
    frame(u, tree)
    rect(u, b, 25, 0, 30, 15)
    layout:direction('column')
    frame(u, tree)
    rect(u, b, 0, 15, 30, 15)
    tree.control.layout = nil
    b.control.x, b.control.y = 3, 4
    frame(u, tree)
    rect(u, b, 3, 4, 30, 15)
end)

case('scrolling flex overflow preserves item sizing across repeated frames', function(u)
    local a = panel({w = 20, h = 50, layout = u.flex():shrink(0)})
    local b = panel({w = 20, h = 50, layout = u.flex():shrink(0)})
    local tree = container(u, {a, b}, {
        w = 100,
        h = 60,
        y_overflow = 'scroll',
        layout = u.flex():direction('column'):gap(10):align_items('start'),
    })
    frame(u, tree)
    near(data(u, tree).ugui_scroll_range_y, 50, 'vertical scroll range')
    rect(u, a, 0, 0, 20, 50)
    rect(u, b, 0, 60, 20, 50)
    data(u, tree).ugui_scroll_y = 1
    for _ = 1, 2 do
        frame(u, tree)
        rect(u, tree, 0, 0, 100, 60)
        rect(u, a, 0, -50, 20, 50)
        rect(u, b, 0, 10, 20, 50)
        near(data(u, tree).ugui_scroll_range_y, 50, 'stable vertical scroll range')
    end
end)

case('column grow freezes max height and includes padding', function(u)
    local a = measured(10, 10, {py = 5, maxh = 20, layout = u.flex():grow(1)})
    local b = measured(10, 10, {layout = u.flex():grow(1)})
    frame(u, container(u, {a, b}, {
        h = 100,
        layout = u.flex():direction('column'):gap(10):align_items('start'),
    }))
    rect(u, a, 0, 0, 10, 30)
    rect(u, b, 0, 40, 10, 60)
end)

case('column shrink freezes min height', function(u)
    local a, b = panel({w = 10, h = 80, minh = 70}), panel({w = 10, h = 80})
    frame(u, container(u, {a, b}, {
        h = 100,
        layout = u.flex():direction('column'):align_items('start'),
    }))
    rect(u, a, 0, 0, 10, 70)
    rect(u, b, 0, 70, 10, 30)
end)

case('multiple max freezes leave surplus to remaining grow item', function(u)
    local a = panel({w = 10, h = 10, maxw = 20, layout = u.flex():grow(1)})
    local b = panel({w = 10, h = 10, maxw = 30, layout = u.flex():grow(1)})
    local c = panel({w = 10, h = 10, layout = u.flex():grow(1)})
    frame(u, container(u, {a, b, c}, {w = 120}))
    rect(u, a, 0, 0, 20, 10)
    rect(u, b, 20, 0, 30, 10)
    rect(u, c, 50, 0, 70, 10)
end)

case('simultaneous min max violations freeze only the appropriate side', function(u)
    local a = panel({w = 50, h = 10, minw = 80, layout = u.flex():basis(50):grow(1)})
    local b = panel({w = 50, h = 10, maxw = 55, layout = u.flex():basis(50):grow(1)})
    local c = panel({w = 50, h = 10, layout = u.flex():basis(50):grow(1)})
    frame(u, container(u, {a, b, c}, {w = 210}))
    rect(u, a, 0, 0, 80, 10)
    rect(u, b, 80, 0, 55, 10)
    rect(u, c, 135, 0, 75, 10)
end)

case('reverse main axis honors end justification', function(u)
    local a, b = panel({w = 20, h = 10}), panel({w = 30, h = 10})
    frame(u, container(u, {a, b}, {
        layout = u.flex():direction('row-reverse')
            :gap(5):justify_content('end'):align_items('start'),
    }))
    rect(u, a, 35, 0, 20, 10)
    rect(u, b, 0, 0, 30, 10)
end)

case('wrap reverse flips cross start and align_self end', function(u)
    local a = panel({w = 60, h = 10, layout = u.flex():align_self('end')})
    local b = panel({w = 60, h = 10})
    frame(u, container(u, {a, b}, {
        layout = u.flex():wrap('wrap-reverse')
            :align_items('start'):align_content('stretch'),
    }))
    rect(u, a, 0, 30, 60, 10)
    rect(u, b, 0, 20, 60, 10)
end)

case('column stretch and align_self center use horizontal cross axis', function(u)
    local a = measured(10, 20)
    local b = measured(10, 20, {layout = u.flex():align_self('center')})
    frame(u, container(u, {a, b}, {layout = u.flex():direction('column')}))
    rect(u, a, 0, 0, 100, 20)
    rect(u, b, 45, 20, 10, 20)
end)

case('empty auto flex contains only padding', function(u)
    local tree = panel({p = 3, layout = u.flex():wrap(true):gap(10)})
    frame(u, tree)
    rect(u, tree, 0, 0, 6, 6)
end)

case('flex item offsets contribute to siblings and auto container size', function(u)
    local a = panel({x = 3, y = 4, w = 20, h = 10})
    local b = panel({w = 20, h = 10})
    local tree = panel({layout = u.flex():gap(5):align_items('start')}, {a, b})
    frame(u, tree)
    rect(u, tree, 0, 0, 48, 14)
    rect(u, a, 3, 4, 20, 10)
    rect(u, b, 28, 0, 20, 10)
end)

-- Mirror main/cross axes without reproducing any layout calculations.
for _, direction in ipairs({'row', 'column'}) do
    local row = direction == 'row'
    local main, cross = row and 'w' or 'h', row and 'h' or 'w'
    local function axis_rect(u, node, position, main_size, cross_size)
        if row then
            rect(u, node, position, 0, main_size, cross_size)
        else
            rect(u, node, 0, position, cross_size, main_size)
        end
    end

    case(direction .. ' auto bases stay unclamped before max freezing', function(u)
        local a = panel({[main] = 100, [cross] = 10, ['max' .. main] = 60})
        local b = panel({[main] = 100, [cross] = 10})
        frame(u, container(u, {a, b}, {
            [main] = 120,
            layout = u.flex():direction(direction):align_items('start'),
        }))
        axis_rect(u, a, 0, 60, 10)
        axis_rect(u, b, 60, 60, 10)
    end)

    case(direction .. ' auto bases stay unclamped before min grow freezing', function(u)
        local a = panel({[main] = 20, [cross] = 10, ['min' .. main] = 60, layout = u.flex():grow(1)})
        local b = panel({[main] = 20, [cross] = 10, layout = u.flex():grow(1)})
        frame(u, container(u, {a, b}, {
            [main] = 120,
            layout = u.flex():direction(direction):align_items('start'),
        }))
        axis_rect(u, a, 0, 60, 10)
        axis_rect(u, b, 60, 60, 10)
    end)

    case(direction .. ' shrink weights exclude main axis padding', function(u)
        local a = panel({[main] = 80, [cross] = 10, [row and 'px' or 'py'] = 10})
        local b = panel({[main] = 40, [cross] = 10})
        frame(u, container(u, {a, b}, {
            [main] = 110,
            layout = u.flex():direction(direction):align_items('start'),
        }))
        axis_rect(u, a, 0, 80, 10)
        axis_rect(u, b, 80, 30, 10)
    end)

    case(direction .. ' explicit main size capped by max remeasures wrapped cross size', function(u)
        local a = measured(row and 40 or 10, row and 10 or 40)
        local b = measured(row and 40 or 10, row and 10 or 40)
        local c = measured(row and 40 or 10, row and 10 or 40)
        local tree = panel({
            [main] = 200,
            ['max' .. main] = 90,
            layout = u.flex():direction(direction):wrap(true):align_items('start'),
        }, {a, b, c})
        frame(u, tree)
        axis_rect(u, tree, 0, 90, 20)
        axis_rect(u, a, 0, 40, 10)
        axis_rect(u, b, 40, 40, 10)
        if row then rect(u, c, 0, 10, 40, 10) else rect(u, c, 10, 0, 10, 40) end
    end)

    case(direction .. ' auto wrap percentage max resolves against window', function(u)
        local a = measured(row and 40 or 10, row and 10 or 40)
        local b = measured(row and 40 or 10, row and 10 or 40)
        local c = measured(row and 40 or 10, row and 10 or 40)
        local tree = panel({
            ['max' .. main] = u.pct(0.5),
            layout = u.flex():direction(direction):wrap(true):align_items('start'),
        }, {a, b, c})
        frame(u, tree, row and 200 or 100, row and 100 or 200)
        axis_rect(u, tree, 0, 80, 20)
        axis_rect(u, a, 0, 40, 10)
        axis_rect(u, b, 40, 40, 10)
        if row then rect(u, c, 0, 10, 40, 10) else rect(u, c, 10, 0, 10, 40) end
    end)

    case(direction .. ' nested auto wrap honors max without cross stretch', function(u)
        local a = measured(row and 40 or 10, row and 10 or 40)
        local b = measured(row and 40 or 10, row and 10 or 40)
        local c = measured(row and 40 or 10, row and 10 or 40)
        local inner = panel({
            ['max' .. main] = 90,
            layout = u.flex():direction(direction):wrap(true):align_items('start'),
        }, {a, b, c})
        local tree = panel({
            [main] = 100,
            layout = u.flex():direction(row and 'column' or 'row'):align_items('start'),
        }, {inner})
        frame(u, tree)
        axis_rect(u, inner, 0, 80, 20)
        axis_rect(u, tree, 0, 100, 20)
        if row then rect(u, c, 0, 10, 40, 10) else rect(u, c, 10, 0, 10, 40) end
    end)
end

for _, invalid in ipairs({
    {'direction', 'diagonal'}, {'direction', false}, {'wrap', 'reverse'},
    {'justify_content', 'stretch'}, {'align_items', 'space-between'},
    {'align_content', 'auto'}, {'align_self', 'space-evenly'},
    {'gap', '10px'}, {'gap', {}}, {'basis', 'auto'}, {'basis', {}},
    {'grow', -1}, {'grow', '1'}, {'shrink', -1}, {'shrink', false},
}) do
    local value_label = type(invalid[2]) == 'table' and '{}' or tostring(invalid[2])
    case('builder rejects ' .. invalid[1] .. ' ' .. value_label, function(u)
        local builder = u.flex()
        local ok = pcall(builder[invalid[1]], builder, invalid[2])
        assert(not ok, 'invalid builder argument was accepted')
    end)
end

case('builder rejects invalid cross gap', function(u)
    local ok = pcall(function() u.flex():gap(5, 'bad') end)
    assert(not ok, 'invalid cross gap was accepted')
end)

case('builder setters are fluent and repeated setters replace previous values', function(u)
    local builder = u.flex()
    for _, setter in ipairs({
        {'direction', 'column', 'row'}, {'wrap', false, true},
        {'justify_content', 'end', 'flex-start'}, {'align_items', 'end', 'flex-start'},
        {'align_content', 'end', 'flex-start'}, {'basis', u.px(99), u.auto()},
        {'grow', 2, 0}, {'shrink', 0, 1}, {'align_self', 'end', 'auto'},
    }) do
        assert(builder[setter[1]](builder, setter[2]) == builder, setter[1] .. ' must return self')
        assert(builder[setter[1]](builder, setter[3]) == builder, setter[1] .. ' must return self')
    end
    assert(builder:gap(9, 99) == builder, 'gap must return self')
    assert(builder:gap(5) == builder, 'repeated gap must return self')
    local a, b, c = measured(40, 10), measured(40, 10), measured(40, 10)
    local tree = panel({w = 90, h = 40, layout = builder}, {a, b, c})
    frame(u, tree)
    rect(u, a, 0, 0, 40, 10)
    rect(u, b, 45, 0, 40, 10)
    rect(u, c, 0, 15, 40, 10)
    -- Exercise the same builder's replaced item settings in a parent flex.
    frame(u, container(u, {tree}, {w = 100, layout = u.flex():align_items('start')}))
    rect(u, tree, 0, 0, 90, 40)
    frame(u, container(u, {tree}, {w = 80, layout = u.flex():align_items('start')}))
    rect(u, tree, 0, 0, 80, 40)
end)

case('autosized card absolute content coordinates are relative to the card', function(u)
    local title = panel({x = 16, y = 0, w = 268, h = 21})
    local subtitle = panel({x = 16, y = 21, w = 268, h = 28})
    local item = panel({x = 8, y = 76, w = 100, h = 30})
    local content = panel({y = 0, w = 300}, {item})
    local card = panel({w = 300, pb = 16}, {title, subtitle, content})
    frame(u, card)
    rect(u, title, 16, 0, 268, 21)
    rect(u, subtitle, 16, 21, 268, 28)
    rect(u, content, 0, 0, 300, 106)
    rect(u, item, 8, 76, 100, 30)
    rect(u, card, 0, 0, 300, 122)
end)

case('flex item with absolute children does not reflow them without a container layout', function(u)
    local first = panel({x = 8, y = 20, w = 30, h = 10})
    local second = panel({x = 8, y = 45, w = 40, h = 10})
    local content = panel({w = 100}, {first, second})
    local tree = panel({
        w = 120,
        h = 100,
        layout = u.flex():direction('column'):align_items('start'),
    }, {content})
    frame(u, tree)
    rect(u, content, 0, 0, 100, 55)
    rect(u, first, 8, 20, 30, 10)
    rect(u, second, 8, 45, 40, 10)
end)

case('builder instances do not share mutable settings', function(u)
    local changed = u.flex():direction('column'):wrap(true):gap(20):grow(2):basis(70)
    local fresh = u.flex()
    assert(changed ~= fresh, 'flex must return a fresh builder')
    local a = measured(20, 10, {layout = fresh})
    local b = measured(20, 10)
    frame(u, container(u, {a, b}))
    rect(u, a, 0, 0, 20, 10)
    rect(u, b, 20, 0, 20, 10)
end)

local function assert_layout_identity(actual, expected)
    assert(actual == expected, 'deep_merge must preserve the selected layout builder identity')
    assert(getmetatable(actual) == getmetatable(expected), 'layout metatable was lost')
    assert(actual._basis == expected._basis, 'basis unit identity was lost')
    assert(actual._gap == expected._gap, 'main gap unit identity was lost')
    assert(actual._cross_gap == expected._cross_gap, 'cross gap unit identity was lost')
    assert(type(actual.direction) == 'function', 'layout builder methods were lost')
end

case('deep_merge default layout preserves builder and unit identities', function(u)
    local gap, cross_gap, basis = u.pct(0.1), u.px(3), u.auto()
    local builder = u.flex():gap(gap, cross_gap):basis(basis)
    local base = {layout = builder, style = {left = 1, right = 2}}
    for _, override in ipairs({false, {}, {style = {right = 9}}}) do
        local merged = u.internal.deep_merge(base, override or nil)
        assert_layout_identity(merged.layout, builder)
        assert(merged.layout._gap == gap and merged.layout._cross_gap == cross_gap
            and merged.layout._basis == basis, 'default layout units changed')
        near(merged.style.left, 1, 'ordinary nested property preserved')
        near(merged.style.right, override and override.style and 9 or 2, 'ordinary nested override')
    end
end)

case('deep_merge override layout is atomic and preserves builder and unit identities', function(u)
    local base_builder = u.flex():direction('column'):gap(99):grow(3):basis(88)
    local gap, cross_gap, basis = u.px(5), u.pct(0.2), u.pct(0.25)
    local override_builder = u.flex():gap(gap, cross_gap):basis(basis)
    local base = {layout = base_builder, style = {left = 1, right = 2}}
    local merged = u.internal.deep_merge(base, {layout = override_builder, style = {right = 9}})
    assert_layout_identity(merged.layout, override_builder)
    assert(merged.layout._gap == gap and merged.layout._cross_gap == cross_gap
        and merged.layout._basis == basis, 'override layout units changed')
    assert(merged.layout._direction == 'row' and merged.layout._grow == 0,
        'base layout settings leaked into the complete override builder')
    near(merged.style.left, 1, 'ordinary nested base property')
    near(merged.style.right, 9, 'ordinary nested override property')
    assert(base.layout == base_builder and base_builder._gap == 99, 'merge mutated base layout')
    local added = u.internal.deep_merge({}, {layout = override_builder})
    assert_layout_identity(added.layout, override_builder)
end)

for _, kind in ipairs({'checkbox', 'carrousel_button'}) do
    for _, explicit in ipairs({false, true}) do
        case(kind .. ' composition ' .. (explicit and 'explicit' or 'default') .. ' layout', function(u)
            -- Avoid any dependency on font metrics or rich-text/icon rendering.
            -- Keep each built-in's placement, logic, composition, and drawing real.
            local measure_calls = 0
            u.label_base.measure = function()
                measure_calls = measure_calls + 1
                return {x = 200, y = 10}
            end
            u.label_base.draw = noop
            local base = u[kind .. '_base']
            local layout = explicit and u.flex():gap(u.px(2)):align_items('start') or base.layout
            local properties = {w = 100, h = 20}
            if explicit then properties.layout = layout end
            if kind == 'checkbox' then
                properties.text, properties.checked = 'fixed measured text', true
            else
                properties.items, properties.selected_index = {'first', 'second'}, 1
            end
            local tree = panel(properties)
            local composed
            tree.place = function(control)
                u[kind](control)
                composed = assert(u.internal.find_node(control.uid), 'missing built-in scene node')
                assert_layout_identity(composed.control.layout, layout)
            end
            local widths = kind == 'checkbox' and {100, 20} or {100, 30}
            for _, width in ipairs(widths) do
                tree.control.w = width
                frame(u, tree)
                assert(measure_calls > 0, 'built-in labels were not measured')
                local children = composed.children
                local gap = explicit and 2 or (kind == 'checkbox' and 4 or 0)
                if kind == 'checkbox' then
                    assert(#children == 2, 'checkbox must compose indicator and text')
                    rect(u, tree, 0, 0, width, 20)
                    rect(u, children[1], 0, 4, 12, 12)
                    rect(u, children[2], 12 + gap, 0, width - 12 - gap, 20)
                    near(data(u, tree).primary and 1 or 0, 1, 'checked state')
                else
                    assert(#children == 3, 'carrousel must compose left arrow, text, right arrow')
                    rect(u, tree, 0, 0, width + 4, 20)
                    rect(u, children[1], 2, 0, 12, 20)
                    rect(u, children[2], 14 + gap, 0, width - 24 - 2 * gap, 20)
                    rect(u, children[3], width - 10, 0, 12, 20)
                    near(data(u, tree).primary, 1, 'selected index')
                end
            end
        end)
    end
end

case('autosized carrousel retains measured center-label width and height', function(u)
    u.label_base.measure = function() return {x = 30, y = 10} end
    u.label_base.draw = noop
    local tree = panel({w = u.auto(), h = u.auto(), items = {'middle label'}, selected_index = 1})
    local composed
    tree.place = function(control)
        u.carrousel_button(control)
        composed = assert(u.internal.find_node(control.uid), 'missing carrousel scene node')
    end
    frame(u, tree)
    rect(u, tree, 0, 0, 58, 10)
    rect(u, composed.children[1], 2, 0, 12, 10)
    rect(u, composed.children[2], 14, 0, 30, 10)
    rect(u, composed.children[3], 44, 0, 12, 10)
end)

case('carrousel keeps arrows at both edges around explicit custom slot content', function(u)
    u.label_base.measure = function() return {x = 160, y = 26} end
    u.label_base.draw = noop
    local tree = panel({w = 300, h = 52, items = {'First item', 'Second item'}, selected_index = 1})
    local composed
    tree.place = function(control)
        u.carrousel_button(control, function()
            u.label({uid = control.uid + 20, x = 8, y = 8, w = 160, h = 26, text = 'Slot'})
        end)
        composed = assert(u.internal.find_node(control.uid), 'missing carrousel scene node')
    end
    frame(u, tree)
    rect(u, tree, 0, 0, 304, 52)
    rect(u, composed.children[1], 2, 0, 12, 52)
    rect(u, composed.children[2], 76, 8, 160, 26)
    rect(u, composed.children[3], 290, 0, 12, 52)
end)

for _, direction in ipairs({'row', 'column'}) do
    case(direction .. ' freezing preserves small factors beside very large factors', function(u)
        local row = direction == 'row'
        local a = panel({w = row and 0 or 10, h = row and 10 or 0,
            layout = u.flex():grow(1e16)})
        local b = panel({w = row and 0 or 10, h = row and 10 or 0,
            layout = u.flex():grow(1)})
        a.control[row and 'maxw' or 'maxh'] = 10
        local tree = container(u, {a, b}, {w = 100, h = 100,
            layout = u.flex():direction(direction):align_items('start')})
        frame(u, tree)
        near(data(u, a).render_rect[row and 'width' or 'height'], 10, 'large grow factor freezes')
        near(data(u, b).render_rect[row and 'width' or 'height'], 90, 'small grow factor receives remaining space')

        a.control[row and 'maxw' or 'maxh'] = nil
        a.control[row and 'minw' or 'minh'] = 90
        a.control[row and 'w' or 'h'] = 100
        b.control[row and 'w' or 'h'] = 100
        a.control.layout, b.control.layout = u.flex():shrink(1e16), u.flex():shrink(1)
        frame(u, tree)
        near(data(u, a).render_rect[row and 'width' or 'height'], 90, 'large shrink factor freezes')
        near(data(u, b).render_rect[row and 'width' or 'height'], 10, 'small shrink factor receives remaining deficit')
    end)
end

case('absolute arrange retains independent sizes but resolves dependent bounds after resizing', function(u)
    local content_width, content_height = 30, 12
    local fixed = measured(30, 12, {w = 40, h = 18, minw = 50, maxh = 15})
    local intrinsic = panel({x = 2, y = 3, w = u.auto() + u.px(7), h = u.auto() + u.px(3),
        px = 2, py = 1, measure = function() return {x = content_width, y = content_height} end})
    local relative = measured(30, 12, {w = u.pct(0.5) + u.px(2), maxw = u.pct(0.4), minh = u.pct(0.25)})
    local tree = panel({x = 10, y = 20, w = 100, h = 80, p = 5}, {fixed, intrinsic, relative})
    frame(u, tree)
    rect(u, fixed, 15, 25, 50, 15)
    rect(u, intrinsic, 17, 28, 41, 17)
    rect(u, relative, 15, 25, 40, 20)

    tree.control.w, tree.control.h = 200, 120
    content_width, content_height = 60, 22
    frame(u, tree)
    rect(u, fixed, 15, 25, 50, 15)
    rect(u, intrinsic, 17, 28, 71, 27)
    rect(u, relative, 15, 25, 80, 30)
end)

local passed, failed = 0, 0
for _, test in ipairs(cases) do
    if not filter or test.name:find(filter, 1, true) then
        next_uid = 0
        local ok, err = xpcall(function()
            local u = assert(loadfile(amalgamation))()
            test.run(u)
        end, debug.traceback)
        if ok then
            passed = passed + 1
            print('PASS ' .. test.name)
        else
            failed = failed + 1
            io.stderr:write('FAIL ' .. test.name .. '\n' .. err .. '\n')
        end
    end
end
print(('%d passed, %d failed'):format(passed, failed))
if passed + failed == 0 then
    io.stderr:write('No cases matched the filter.\n')
    os.exit(1)
end
os.exit(failed == 0 and 0 or 1)
