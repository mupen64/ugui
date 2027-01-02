-- Run from the repository root with: lua5.4 test/transitions.lua

local function load_ugui()
    local chunks = {}
    for _, path in ipairs({
        'src/ugui/ugui.lua',
        'src/ugui/core.lua',
        'src/ugui/internal.lua',
        'src/ugui/helpers.lua',
        'src/ugui/transitions.lua',
        'src/ugui/controls/button.lua',
        'src/ugui/controls/toggle_button.lua',
    }) do
        local file = assert(io.open(path, 'r'))
        chunks[#chunks + 1] = file:read('*a')
        file:close()
    end
    chunks[#chunks + 1] = 'return ugui'
    return assert(load(table.concat(chunks, '\n'), '@transition-test'))()
end

local function check_exit_visual(options)
    local ugui = load_ugui()
    local internal = ugui.internal
    local states = ugui.visual_states
    local root = internal.scene_root
    local parent = {
        control = {
            _uid = 1,
            rectangle = {x = 0, y = 0, width = 100, height = 100},
            _render_rect = {x = 0, y = 0, width = 100, height = 100},
            out_transition = ugui.transition.fade({duration = 1}),
        },
        children = {},
        parent = root,
        is_enabled = not options.disabled,
    }
    local control = {
        _uid = 2,
        text = 'Toggle',
        is_checked = options.checked or false,
        rectangle = {x = 0, y = 0, width = 50, height = 20},
        _render_rect = {x = 0, y = 0, width = 50, height = 20},
    }
    local node = {control = control, children = {}, parent = parent, is_enabled = parent.is_enabled}
    parent.children = {node}
    root.children = {parent}
    internal.scene_nodes_by_uid = {[1] = parent, [2] = node}
    internal.hovered_control = options.hovered and 2 or nil
    internal.mouse_captured_control = options.active and 2 or nil

    internal.control = function() return {primary = control.is_checked, meta = {}} end
    ugui.toggle_button(control)
    local drawn_state
    ugui.standard_styler = {
        draw_raised_frame = function(_, state) drawn_state = state end,
        draw_rich_text = function() end,
        params = {button = {text = {}}},
    }
    local expected = states[options.expected]
    control.draw(control)
    assert(drawn_state == expected, 'unexpected live toggle appearance')
    internal.save_transition_scene()

    for frame = 1, 3 do
        root.children = {}
        internal.scene_nodes_by_uid = {}
        internal.hovered_control, internal.mouse_captured_control = nil, nil
        internal.frame_index = frame
        internal.transition_time = (frame - 1) * 0.25
        internal.finish_transitions()
        local retained = assert(internal.scene_nodes_by_uid[2], 'exit descendant was not retained')
        assert(retained.exiting, 'exit descendant must be marked exiting')
        assert(not internal.is_control_enabled(retained.control), 'exit descendant must not accept input')
        assert(retained.control.hittestable == false, 'exit descendant must not be hit-testable')
        retained.control.draw(retained.control)
        assert(drawn_state == expected, 'toggle appearance changed during exit')
        assert(ugui.get_visual_state(retained.control) == states[options.base], 'base visual state changed during exit')
        internal.save_transition_scene()
    end

    internal.scene_nodes_by_uid[2] = node
    internal.mouse_captured_control = 2
    assert(ugui.get_visual_state(control) == (options.disabled and states.disabled or states.active),
        'live control inherited the retained exit visual state')
end

check_exit_visual({checked = true, expected = 'active', base = 'normal'})
check_exit_visual({expected = 'normal', base = 'normal'})
check_exit_visual({hovered = true, expected = 'hovered', base = 'hovered'})
check_exit_visual({active = true, expected = 'active', base = 'active'})
check_exit_visual({checked = true, disabled = true, expected = 'disabled', base = 'disabled'})

local function check_scoped_transitions(factory, scoped, animated_parent)
    local ugui = load_ugui()
    local internal = ugui.internal
    local root = internal.scene_root
    local transition = ugui.transition[factory]({
        duration = 1,
        easing = ugui.easing.linear,
        scoped = scoped,
    })
    scoped = scoped ~= false
    assert(transition.scoped == scoped, 'factory did not apply scoped parameter or default')
    assert(ugui.transition[factory]().scoped == true, 'factory must default to scoped without params')

    local function frame(time, show_parent, show_child)
        internal.frame_index = (internal.frame_index or 0) + 1
        internal.transition_time = time
        root.children = {}
        internal.scene_nodes_by_uid = {}
        local function place(uid, parent, animation)
            local control = {
                _uid = uid,
                rectangle = {x = 0, y = 0, width = 100, height = 100},
                _render_rect = {x = 0, y = 0, width = 100, height = 100},
                transition = animation,
            }
            internal.current_parent = parent
            internal.prepare_transition(control)
            local node = {control = control, children = {}, parent = parent, is_enabled = true}
            parent.children[#parent.children + 1] = node
            internal.scene_nodes_by_uid[uid] = node
            return node
        end
        if show_parent then
            local parent = place(1, root, animated_parent and ugui.transition.fade({duration = 1}))
            local middle = place(2, parent)
            if show_child then place(3, middle, transition) end
        end
        internal.current_parent = nil
        internal.finish_transitions()
        internal.save_transition_scene()
        return internal.scene_nodes_by_uid[3]
    end

    local child = assert(frame(0, true, true))
    if scoped then
        assert(child.control._t_opacity == nil, 'scoped intro played with entering ancestor')
        assert(child.control._t_ty == nil, 'scoped fly translated with entering ancestor')
    else
        assert(child.control._t_opacity == 0, 'unscoped intro was suppressed')
    end
    frame(1, true, true)
    child = frame(2, false, false)
    if scoped then
        if animated_parent then
            assert(child, 'scoped child must remain visible during parent outro')
            assert(child.control._t_opacity == nil, 'scoped outro played with leaving ancestor')
            assert(child.control._t_ty == nil, 'scoped fly translated with leaving ancestor')
        else
            assert(not child, 'scoped outro retained a disappearing unanimated ancestor')
        end
    else
        assert(child and child.control._t_opacity == 1, 'unscoped outro was suppressed')
    end
    frame(3, false, false)

    frame(4, true, false)
    child = assert(frame(5, true, true))
    assert(child.control._t_opacity == 0, 'child-only intro did not play')
    child = assert(frame(5.5, true, true))
    assert(child.control._t_opacity == 0.5, 'child-only intro did not advance')
    frame(6, true, true)
    child = assert(frame(7, true, false))
    assert(child.control._t_opacity == 1, 'child-only outro did not play')
    child = assert(frame(7.5, true, false))
    assert(child.control._t_opacity == 0.5, 'child-only outro did not advance')
    assert(not frame(8, true, false), 'completed child-only outro was retained')
end

for _, factory in ipairs({'fade', 'fly'}) do
    check_scoped_transitions(factory, nil, false)
    check_scoped_transitions(factory, nil, true)
    for _, scoped in ipairs({false, true}) do
        check_scoped_transitions(factory, scoped, false)
        check_scoped_transitions(factory, scoped, true)
    end
end

print('Transition tests passed')
