--
-- Copyright (c) 2027, Mupen64 Organization (https://mupen64.com)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--
--

---@alias UguiEasingFunc fun(t: number): number

ugui.easing = {}

ugui.easing.linear = function(t)
    return t
end
ugui.easing.in_sine = function(t)
    if t == 0 or t == 1 then return t end
    return 1 - math.cos((t * math.pi) / 2)
end
ugui.easing.out_sine = function(t)
    if t == 0 or t == 1 then return t end
    return math.sin((t * math.pi) / 2)
end
ugui.easing.in_out_sine = function(t)
    return -(math.cos(math.pi * t) - 1) / 2
end
ugui.easing.in_quad = function(t)
    return t * t
end
ugui.easing.out_quad = function(t)
    return 1 - (1 - t) * (1 - t)
end
ugui.easing.in_out_quad = function(t)
    if t < 0.5 then return 2 * t * t end
    return 1 - (-2 * t + 2) ^ 2 / 2
end
ugui.easing.in_cubic = function(t)
    return t * t * t
end
ugui.easing.out_cubic = function(t)
    return 1 - (1 - t) ^ 3
end
ugui.easing.in_out_cubic = function(t)
    if t < 0.5 then return 4 * t * t * t end
    return 1 - (-2 * t + 2) ^ 3 / 2
end
ugui.easing.in_quart = function(t)
    return t * t * t * t
end
ugui.easing.out_quart = function(t)
    return 1 - (1 - t) ^ 4
end
ugui.easing.in_out_quart = function(t)
    if t < 0.5 then return 8 * t * t * t * t end
    return 1 - (-2 * t + 2) ^ 4 / 2
end
ugui.easing.in_quint = function(t)
    return t * t * t * t * t
end
ugui.easing.out_quint = function(t)
    return 1 - (1 - t) ^ 5
end
ugui.easing.in_out_quint = function(t)
    if t < 0.5 then return 16 * t * t * t * t * t end
    return 1 - (-2 * t + 2) ^ 5 / 2
end
ugui.easing.in_expo = function(t)
    if t == 0 or t == 1 then return t end
    return 2 ^ (10 * t - 10)
end
ugui.easing.out_expo = function(t)
    if t == 0 or t == 1 then return t end
    return 1 - 2 ^ (-10 * t)
end
ugui.easing.in_out_expo = function(t)
    if t == 0 or t == 1 then return t end
    if t < 0.5 then return 2 ^ (20 * t - 10) / 2 end
    return (2 - 2 ^ (-20 * t + 10)) / 2
end
ugui.easing.in_circ = function(t)
    return 1 - math.sqrt(1 - t ^ 2)
end
ugui.easing.out_circ = function(t)
    return math.sqrt(1 - (t - 1) ^ 2)
end
ugui.easing.in_out_circ = function(t)
    if t < 0.5 then return (1 - math.sqrt(1 - (2 * t) ^ 2)) / 2 end
    return (math.sqrt(1 - (-2 * t + 2) ^ 2) + 1) / 2
end
ugui.easing.in_back = function(t)
    if t == 0 or t == 1 then return t end
    local c1 = 1.70158
    local c3 = c1 + 1
    return c3 * t * t * t - c1 * t * t
end
ugui.easing.out_back = function(t)
    if t == 0 or t == 1 then return t end
    local c1 = 1.70158
    local c3 = c1 + 1
    return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2
end
ugui.easing.in_out_back = function(t)
    if t == 0 or t == 1 then return t end
    local c2 = 1.70158 * 1.525
    if t < 0.5 then return ((2 * t) ^ 2 * ((c2 + 1) * 2 * t - c2)) / 2 end
    return ((2 * t - 2) ^ 2 * ((c2 + 1) * (t * 2 - 2) + c2) + 2) / 2
end
ugui.easing.in_elastic = function(t)
    if t == 0 or t == 1 then return t end
    local c4 = (2 * math.pi) / 3
    return -2 ^ (10 * t - 10) * math.sin((t * 10 - 10.75) * c4)
end
ugui.easing.out_elastic = function(t)
    if t == 0 or t == 1 then return t end
    local c4 = (2 * math.pi) / 3
    return 2 ^ (-10 * t) * math.sin((t * 10 - 0.75) * c4) + 1
end
ugui.easing.in_out_elastic = function(t)
    if t == 0 or t == 1 then return t end
    local c5 = (2 * math.pi) / 4.5
    if t < 0.5 then
        return -(2 ^ (20 * t - 10) * math.sin((20 * t - 11.125) * c5)) / 2
    end
    return (2 ^ (-20 * t + 10) * math.sin((20 * t - 11.125) * c5)) / 2 + 1
end

local function out_bounce(t)
    local n1 = 7.5625
    local d1 = 2.75
    if t < 1 / d1 then
        return n1 * t * t
    elseif t < 2 / d1 then
        t = t - 1.5 / d1
        return n1 * t * t + 0.75
    elseif t < 2.5 / d1 then
        t = t - 2.25 / d1
        return n1 * t * t + 0.9375
    end
    t = t - 2.625 / d1
    return n1 * t * t + 0.984375
end

ugui.easing.in_bounce = function(t)
    return 1 - out_bounce(1 - t)
end
ugui.easing.out_bounce = out_bounce
ugui.easing.in_out_bounce = function(t)
    if t < 0.5 then return (1 - out_bounce(1 - 2 * t)) / 2 end
    return (1 + out_bounce(2 * t - 1)) / 2
end


---@class UguiTransition
---@field public duration number The duration of the transition in seconds. Interrupted transitions restart with the new transition's full duration and blend from the displayed opacity and translation.
---@field public delay number The delay before the transition starts in seconds.
---@field public easing UguiEasingFunc The easing function, applied exactly once by tick. Callers must not pre-ease progress.
---@field public scoped boolean? Whether the transition plays only when the control itself enters/leaves the scene, not when a parent does.
---@field public tick fun(control: UguiControl, t: number): number? Receives raw normalized progress: 0 uses the transition parameter values, 1 uses the control's current values. May return eased progress so interruption blending follows the same easing. Otherwise blending uses raw progress.

ugui.transition = {}

local function default(value, fallback)
    if value == nil then return fallback end
    return value
end

local function transition_params(params)
    local duration = default(params.duration, 0.25)
    local delay = default(params.delay, 0)
    local easing = default(params.easing, ugui.easing.in_out_cubic)
    return duration, delay, easing
end

---@class UguiFadeParams
---@field public scoped boolean? Whether the transition plays only when the control itself enters/leaves the scene, not when a parent does.
---@field public duration number? The duration of the transition in seconds. Defaults to `0.25`.
---@field public delay number? The delay before the transition starts in seconds. Defaults to `0`.
---@field public easing UguiEasingFunc? The easing function for the transition. Defaults to `ugui.easing.in_out_cubic`.
---@field public opacity number? The starting opacity for enter and ending opacity for exit. The other endpoint is `control.opacity`. Defaults to `0`.
---@param params UguiFadeParams? Optional transition parameters.
---@return UguiTransition transition
function ugui.transition.fade(params)
    params = default(params, {})
    local duration, delay, easing = transition_params(params)
    local opacity = default(params.opacity, 0)
    return {
        duration = duration,
        delay = delay,
        easing = easing,
        scoped = default(params.scoped, true),
        tick = function(control, t)
            local progress = easing(t)
            local to_opacity = default(control.opacity, 1)
            control._t_opacity = opacity + (to_opacity - opacity) * progress
            return progress
        end,
    }
end

---@class UguiFlyParams
---@field public scoped boolean? Whether the transition plays only when the control itself enters/leaves the scene, not when a parent does.
---@field public duration number? The duration of the transition in seconds. Defaults to `0.25`.
---@field public delay number? The delay before the transition starts in seconds. Defaults to `0`.
---@field public easing UguiEasingFunc? The easing function for the transition. Defaults to `ugui.easing.in_out_cubic`.
---@field public opacity number? The starting opacity for enter and ending opacity for exit. The other endpoint is `control.opacity`. Defaults to `0`.
---@field public x number? The starting horizontal translation for enter and ending translation for exit. The other endpoint is `control.tx. Defaults to `0`.
---@field public y number? The starting vertical translation for enter and ending translation for exit. The other endpoint is `control.ty`. Defaults to `20`.
---@param params UguiFlyParams? Optional transition parameters.
---@return UguiTransition transition
function ugui.transition.fly(params)
    params = default(params, {})
    local duration, delay, easing = transition_params(params)
    local opacity = default(params.opacity, 0)
    local x = default(params.x, 0)
    local y = default(params.y, 20)
    return {
        duration = duration,
        delay = delay,
        easing = easing,
        scoped = default(params.scoped, true),
        tick = function(control, t)
            local progress = easing(t)
            local to_opacity = default(control.opacity, 1)
            local to_x = default(control.tx, 0)
            local to_y = default(control.ty, 0)
            control._t_opacity = opacity + (to_opacity - opacity) * progress
            control._t_tx = x + (to_x - x) * progress
            control._t_ty = y + (to_y - y) * progress
            return progress
        end,
    }
end

local transition_states = {}
local previous_transition_scene = {}
-- A UguiUID was live in the previous frame when its entry equals `saved_frames`. Entries are overwritten in place
-- rather than collected into a new set every frame.
local scene_uid_frames = {}
local saved_frames = 0

local function clear_transition_values(control)
    control._t_opacity, control._t_tx, control._t_ty = nil, nil, nil
end

local function advance_transition(state, now)
    local transition = state.transition
    if not transition then return end
    local elapsed = now - state.started - (transition.delay or 0)
    if elapsed < 0 then return end
    local duration = transition.duration or 0.25
    local distance = duration == 0 and 1 or elapsed / duration
    state.progress = ugui.internal.clamp(state.from + state.direction * distance, 0, 1)
end

local function start_transition(state, transition, direction, now)
    local interrupted = state.values and (direction == 1 and state.direction == -1
        or direction == -1 and state.direction == 1 and state.progress < 1)
    if interrupted and transition then
        state.rebase = state.values
        state.offsets = nil
        state.progress = direction == 1 and 0 or 1
    else
        state.rebase, state.offsets = nil, nil
    end
    state.transition = transition
    state.direction = direction
    state.started = now
    state.from = state.progress
end

local transition_fields = {
    {override = '_t_opacity', field = 'opacity', default = 1},
    {override = '_t_tx', field = 'tx', default = 0},
    {override = '_t_ty', field = 'ty', default = 0},
}

local function tick_transition(state, control)
    local progress = default(state.transition.tick(control, state.progress), state.progress)
    local weight = state.direction == 1 and 1 - progress or progress
    local values = {}
    if state.rebase and not state.offsets then
        state.offsets = {}
        for _, field in ipairs(transition_fields) do
            local value = default(control[field.override], default(control[field.field], field.default))
            state.offsets[field.override] = state.rebase[field.override] - value
        end
    end
    for _, field in ipairs(transition_fields) do
        local value = default(control[field.override], default(control[field.field], field.default))
        if state.offsets then
            -- Fade the interruption correction away over the new transition's full duration.
            value = value + state.offsets[field.override] * weight
            control[field.override] = value
        end
        values[field.override] = value
    end
    state.values = values
    if state.progress == (state.direction == 1 and 1 or 0) then
        state.rebase, state.offsets = nil, nil
    end
end

local function remove_transitions(control)
    control.in_transition, control.out_transition, control.transition = nil, nil, nil
    clear_transition_values(control)
end

ugui.internal.prepare_transition = function(control)
    clear_transition_values(control)
    if ugui.PREFERS_REDUCED_MOTION then
        remove_transitions(control)
    end
    local uid = control._uid
    local intro = control.in_transition or control.transition
    local outro = control.out_transition or control.transition
    if not intro and not outro then
        transition_states[uid] = nil
        return
    end
    if intro and intro.scoped then
        local parent = ugui.internal.current_parent
        while parent and parent ~= ugui.internal.scene_root do
            if scene_uid_frames[parent.control._uid] ~= saved_frames then
                intro = nil
                break
            end
            parent = parent.parent
        end
    end
    local now = ugui.internal.transition_time
    local state = transition_states[uid]
    if not state then
        state = {progress = intro and 0 or 1}
        transition_states[uid] = state
        start_transition(state, intro, 1, now)
    elseif state.direction == -1 then
        advance_transition(state, now)
        start_transition(state, intro, 1, now)
    else
        state.transition = intro
    end
    if not intro then state.progress = 1 end
    state.seen = ugui.internal.frame_index
    advance_transition(state, now)
    if intro then tick_transition(state, control) end
end

ugui.internal.finish_transitions = function()
    if ugui.PREFERS_REDUCED_MOTION then
        transition_states, previous_transition_scene = {}, {}
        saved_frames = saved_frames + 1
        for _, node in pairs(ugui.internal.scene_nodes_by_uid) do
            remove_transitions(node.control)
        end
        return
    end
    local now = ugui.internal.transition_time
    local frame = ugui.internal.frame_index
    local nodes = ugui.internal.scene_nodes_by_uid
    local function restore(previous, parent, inherited_exit, ancestor_leaving)
        local control = previous.control
        local uid = control._uid
        local current = nodes[uid]
        if current then
            for _, child in ipairs(previous.children) do
                restore(child, current, false, false)
            end
            return
        end
        local outro = control.out_transition or control.transition
        if outro and outro.scoped and ancestor_leaving then
            outro = nil
            transition_states[uid] = nil
            clear_transition_values(control)
        end
        local shell = not outro and not inherited_exit
        local state = transition_states[uid]
        if outro then
            if not state then
                state = {progress = 1}
                transition_states[uid] = state
            end
            if state.direction ~= -1 then
                advance_transition(state, now)
                start_transition(state, outro, -1, now)
            end
            advance_transition(state, now)
            if state.progress <= 0 and now >= state.started + (outro.delay or 0) then
                shell = true
            end
        end
        previous.parent = parent
        previous.transition_shell = shell
        previous.children, previous.sorted_children = previous.children or {}, nil
        previous.exiting, previous.is_enabled = true, false
        control.hittestable = false
        parent.children[#parent.children + 1] = previous
        parent.sorted_children = nil
        nodes[uid] = previous
        local old_children = previous.children
        previous.children = {}
        for _, child in ipairs(old_children) do
            restore(child, previous, not shell, true)
        end
        if shell and #previous.children == 0 then
            nodes[uid] = nil
            table.remove(parent.children)
            return
        end
        if outro then
            clear_transition_values(control)
            tick_transition(state, control)
        end
        if state then state.kept = frame end
        ugui.internal.update_render_rect(control)
    end
    for _, previous in ipairs(previous_transition_scene) do
        restore(previous, ugui.internal.scene_root, false, false)
    end
    for uid, state in pairs(transition_states) do
        if state.seen ~= frame and state.kept ~= frame then
            transition_states[uid] = nil
        end
    end
end

local function shallow_copy(value)
    local result = {}
    for key, item in pairs(value) do result[key] = item end
    return result
end

---Copies the parts of a subtree that an exit transition could need, or returns nil when none of it is animated.
---Nothing is allocated for a subtree without transitions.
local function snapshot(node, inherited)
    local control = node.control
    if not node.exiting then scene_uid_frames[control._uid] = saved_frames end
    local animated = inherited or control.in_transition or control.out_transition or control.transition
    local children
    for i = 1, #node.children do
        local saved = snapshot(node.children[i], animated)
        if saved then
            children = children or {}
            children[#children + 1] = saved
        end
    end
    if not animated and not children then return nil end
    local saved = shallow_copy(node)
    saved.visual_state = ugui.get_visual_state(control)
    saved.children, saved.sorted_children, saved.parent = children or {}, nil, nil
    saved.control = shallow_copy(control)
    saved.control.rectangle = shallow_copy(control.rectangle)
    saved.control._render_rect = shallow_copy(control._render_rect)
    return saved
end

ugui.internal.save_transition_scene = function()
    saved_frames = saved_frames + 1
    if #previous_transition_scene > 0 then
        previous_transition_scene = {}
    end
    if ugui.PREFERS_REDUCED_MOTION then
        -- Entries were stamped with an earlier count, so nothing counts as live.
        return
    end
    local roots = ugui.internal.scene_root.children
    for i = 1, #roots do
        local saved = snapshot(roots[i], false)
        if saved then previous_transition_scene[#previous_transition_scene + 1] = saved end
    end
end
