-- Run from the repository root with: lua5.4 test/transitions.lua

local function load_ugui()
    local chunks = {}
    for _, path in ipairs({
        'src/ugui/ugui.lua',
        'src/ugui/core.lua',
        'src/ugui/internal.lua',
        'src/ugui/helpers.lua',
        'src/ugui/transitions.lua',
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

print('Transition visual state tests passed')
