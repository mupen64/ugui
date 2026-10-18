local source = debug.getinfo(1, 'S').source:sub(2):gsub('\\', '/')
local directory = source:match('^(.*)/') or 'test'
local suite = dofile(directory .. '/harness.lua').suite('button')
local case = suite.case

local function button(ugui, overrides)
    local props = {uid = 100, x = 20, y = 20, w = 120, h = 32, text = 'Click me'}
    for key, value in pairs(overrides or {}) do props[key] = value end
    return ugui.button(props)
end

case('returns true once on the frame after a click', function(t)
    assert(not t:frame({mouse_events = t:click(30, 30)}, button))
    assert(t:frame(button))
    assert(not t:frame(button))
    assert(not t:frame(button))
end)

case('does not activate while held and activates on release', function(t)
    assert(not t:frame({mouse_events = {t:down(30, 30)}}, button))
    assert(not t:frame(button))
    assert(not t:frame(button))
    assert(not t:frame({mouse_events = {t:up(30, 30)}}, button))
    assert(t:frame(button))
    assert(not t:frame(button))
end)

case('ignores a release without a preceding press', function(t)
    t:frame({mouse_events = {t:up(30, 30)}}, button)
    assert(not t:frame(button))
end)

case('ignores a click outside its bounds', function(t)
    t:frame({mouse_events = t:click(200, 100)}, button)
    assert(not t:frame(button))
end)

case('does not activate when pressed outside and released inside', function(t)
    t:frame({mouse_events = {t:down(200, 100)}}, button)
    t:frame({mouse_events = {t:up(30, 30)}}, button)
    assert(not t:frame(button))
end)

case('does not activate when released outside', function(t)
    t:frame({mouse_events = {t:down(30, 30)}}, button)
    t:frame({mouse_position = {x = 200, y = 100}}, button)
    t:frame({mouse_events = {t:up(200, 100)}}, button)
    assert(not t:frame(button))
end)

case('can activate after dragging out and back before release', function(t)
    t:frame({mouse_events = {t:down(30, 30)}}, button)
    t:frame({mouse_position = {x = 200, y = 100}}, button)
    t:frame({mouse_position = {x = 30, y = 30}}, button)
    t:frame({mouse_events = {t:up(30, 30)}}, button)
    assert(t:frame(button))
end)

case('can be clicked again after its pulse clears', function(t)
    for _ = 1, 3 do
        assert(not t:frame({mouse_events = t:click(30, 30)}, button))
        assert(t:frame(button))
        assert(not t:frame(button))
    end
end)

case('disabled buttons do not activate or dispatch click handlers', function(t)
    local clicks = 0
    local function draw(ugui)
        return button(ugui, {is_enabled = false, onclick = function() clicks = clicks + 1 end})
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(not t:frame(draw))
    t:equal(clicks, 0)
end)

case('a disabled parent disables its button', function(t)
    local function draw(ugui)
        local clicked
        ugui.panel({uid = 1000, w = 300, h = 200, is_enabled = false}, function()
            clicked = button(ugui)
        end)
        return clicked
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(not t:frame(draw))
end)

case('non-hittestable buttons do not activate', function(t)
    local function draw(ugui) return button(ugui, {hittestable = false}) end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(not t:frame(draw))
end)

case('only the topmost overlapping button activates', function(t)
    local function draw(ugui)
        local back = button(ugui, {uid = 100, z_index = 0})
        local front = button(ugui, {uid = 200, z_index = 1})
        return back, front
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    local back, front = t:frame(draw)
    assert(not back)
    assert(front)
end)

case('a capture handler can stop a click before it reaches the button', function(t)
    local clicks = 0
    local function draw(ugui)
        local clicked
        ugui.panel({uid = 1000, w = 300, h = 200,
            onclickcapture = function(e) clicks = clicks + 1; e.handled = true end}, function()
            clicked = button(ugui)
        end)
        return clicked
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(not t:frame(draw))
    t:equal(clicks, 1)
end)

case('click events carry local coordinates and modifiers', function(t)
    local received
    local function draw(ugui)
        return button(ugui, {onclick = function(e) received = e end})
    end
    t:frame({mouse_events = t:click(35, 27, 0, {ctrl = true, shift = true})}, draw)
    assert(received)
    t:equal(received.type, 'click')
    t:equal(received.target.uid, 100)
    t:equal(received.button, 0)
    t:equal(received.position.x, 15)
    t:equal(received.position.y, 7)
    t:equal(received.ctrl, true)
    t:equal(received.shift, true)
    t:equal(received.alt, false)
end)

case('uses scaled screen coordinates for hit testing', function(t)
    local function frame(input)
        input = input or {}
        input.scale = 2
        return t:frame(input, button)
    end
    frame({mouse_events = t:click(60, 60)})
    assert(frame())
    assert(not frame())
end)

case('autosized text buttons can be clicked', function(t)
    local function draw(ugui)
        return button(ugui, {w = ugui.auto(), h = ugui.auto(), p = 8})
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(t:frame(draw))
    assert(t.host.stats.calls.printf, 'real host painter must render the label')
end)

case('custom child slots preserve button activation', function(t)
    local function draw(ugui)
        return ugui.button({uid = 100, x = 20, y = 20, w = 120, h = 32, text = ''}, function()
            ugui.label({uid = 200, x = 4, y = 4, text = 'Child slot'})
        end)
    end
    t:frame({mouse_events = t:click(30, 30)}, draw)
    assert(t:frame(draw))
end)

os.exit(suite.run(arg and arg[1]) and 0 or 1)
