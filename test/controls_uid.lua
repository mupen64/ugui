-- Composite controls must not reserve IDs from their callers or other siblings.
local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('controls_uid')

local controls = {
    button = {text = 'Button'},
    carrousel_button = {items = {'One', 'Two'}, selected_index = 1},
    checkbox = {text = 'Check', checked = true},
    colorpicker = {color = {r = 1, g = 0, b = 0, a = 1}},
    combobox = {items = {'One', 'Two'}, selected_index = 1, editable = true},
    joystick = {position = {x = 0, y = 0}},
    label = {text = 'Label'},
    listbox = {items = {'One', 'Two'}, selected_index = 1},
    menu = {items = {{text = 'Item'}}},
    numberbox = {value = 12, places = 3, show_negative = true},
    panel = {},
    scrollbar = {line = 0, lines = 100, line_size = 10},
    spinner = {value = 1},
    tabcontrol = {items = {'One', 'Two'}, selected_index = 1},
    textbox = {text = 'Text'},
    toggle_button = {text = 'Toggle', is_checked = false},
    trackbar = {value = 0.5},
    window = {title = 'Window'},
}

for name, props in pairs(controls) do
    suite.case(name .. ' scopes identical local IDs under different parents', function(t)
        local function draw(u)
            for parent = 1, 2 do
                u.panel({uid = parent, x = (parent - 1) * 250, w = 240, h = 200}, function()
                    local control = u.internal.deep_merge(props, {uid = 0, w = 160, h = 120})
                    u[name](control)
                    local internal = u.internal
                    local owner = assert(internal.find_node(parent .. '/0')).control
                    t:equal(owner.uid, 0, 'public ID stays sibling-local')
                    assert(internal.is_owned_uid(owner, internal.child_uid(owner, -3)))
                    assert(not internal.is_owned_uid(owner, parent .. '/1'))
                    u.button({uid = 1, x = 170, w = 60, h = 20, text = 'Sibling'})
                end)
            end
        end
        t:frame(draw)
        t:frame(draw)
        local internal = t.ugui.internal
        assert(internal.control_data['1/0'] ~= internal.control_data['2/0'])
        for parent = 1, 2 do
            assert(internal.control_data[parent .. '/1'], 'private children must not consume sibling 1')
        end
    end)
end

suite.case('private tab content ID remains stable when headers are appended', function(t)
    local items = {'One'}
    local function draw(u)
        u.tabcontrol({uid = 0, w = 200, h = 150, items = items, selected_index = 1}, function()
            u.textbox({uid = 0, w = 80, h = 20, text = 'Persistent'})
        end)
    end
    t:frame(draw)
    local uid = '0/-4/-6/-3/0'
    local data = assert(t.ugui.internal.control_data[uid])
    items = {'One', 'Two', 'Three'}
    t:frame(draw)
    t:equal(t.ugui.internal.control_data[uid], data)
end)

suite.case('automatic scrollbars retain their axis when shorter than their thickness', function(t)
    local function draw(u)
        u.panel({uid = 0, w = 10, h = 10, x_overflow = u.overflow.scroll,
            y_overflow = u.overflow.scroll}, function()
            u.panel({uid = 0, w = 100, h = 100})
        end)
        t:equal(u.internal.find_node('0/-1').control._ugui_scrollbar_axis, 'x')
        t:equal(u.internal.find_node('0/-2').control._ugui_scrollbar_axis, 'y')
    end
    t:frame(draw)
    t:frame(draw)
    assert(t.ugui.internal.control_data['0/0'])
end)

suite.case('input uses resolved IDs and inverse transforms inside a composite parent', function(t)
    local values = {0, 0}
    local function draw(u)
        for parent = 1, 2 do
            u.panel({uid = parent, x = (parent - 1) * 300, tx = 20, w = 200, h = 40}, function()
                values[parent] = u.trackbar({uid = 0, w = 100, h = 20,
                    sx = 2, cx = 0, value = values[parent]})
            end)
        end
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(420, 10)}, draw)
    t:frame(draw)
    t:equal(values[1], 0)
    t:equal(values[2], 0.5)
end)

suite.case('numberbox transforms apply once to both the digit field and sign button', function(t)
    local value = 12
    local function draw(u)
        value = u.numberbox({uid = 0, x = 10, y = 10, w = 200, h = 30,
            tx = 40, sx = 2, cx = 0, value = value, places = 3, show_negative = true})
    end
    t:frame(draw)
    t:frame({mouse_events = t:click(70, 20)}, draw)
    t:frame(draw)
    t:equal(value, -12)
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
