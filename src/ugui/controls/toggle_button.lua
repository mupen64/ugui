--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiToggleButton : UguiButton
---@field public is_checked boolean? Whether the button is checked. If nil, the UguiToggleButton is considered unchecked.

---A button which can be toggled on and off.

ugui.internal.register_validator('UguiToggleButton', function(control)
    ugui.internal.validate_many({
        {'string', control.text},
        {'boolean', control.is_checked},
    })
end)

local toggle_button_uids<const> = {
    label = -3,
}

---@param control UguiToggleButton
---@param data UguiControlData
function ugui.toggle_button_logic(control, data)
    if data.event_is_checked_pending then
        data.event_is_checked_pending = nil
    else
        data.is_checked = control.is_checked or false
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        data.is_checked ~= (control.is_checked or false))

    data.primary = data.is_checked
end

---@param e UguiClickEvent
function ugui.toggle_button_click(e)
    if e.button ~= 0 then return end

    local data = e.current_data
    data.is_checked = not data.is_checked
    data.primary = data.is_checked
    data.event_is_checked_pending = true
    e.handled = true
end

---@param e UguiKeyEvent
function ugui.toggle_button_keydown(e)
    if e.keycode ~= Mupen.keycode.SDLK_SPACE or e.is_repeat then return end

    local data = e.current_data
    data.keyboard_active = true
    data.is_checked = not data.is_checked
    data.primary = data.is_checked
    data.event_is_checked_pending = true
    e.handled = true
end

function ugui.toggle_button_keyup(e)
    if e.keycode == Mupen.keycode.SDLK_SPACE then
        e.current_data.keyboard_active = false
    end
end

function ugui.toggle_button_override_visual_state(params)
    if params.data.is_checked or params.data.keyboard_active then
        params.visual_state = ugui.visual_states.active
    end
end

ugui.toggle_button_base = {
    states = ugui.button_base.states,
    logic = ugui.toggle_button_logic,
    onclick = ugui.toggle_button_click,
    onkeydown = ugui.toggle_button_keydown,
    onkeyup = ugui.toggle_button_keyup,
    override_visual_state = ugui.toggle_button_override_visual_state,
}

---Places a UguiToggleButton.
---@param control UguiToggleButton The control table.
---@param fn fun()? A callback whose placed controls become children of the toggle button.
---@return boolean, UguiMeta # The new check state.
function ugui.toggle_button(control, fn)
    ugui.internal.deep_merge_direct(ugui.toggle_button_base, control)
    ugui.internal.validate('UguiToggleButton', control)
    local result = ugui.internal.control(control, 'toggle_button', function()
        local data = ugui.internal.control_data[control._uid]
        data.toggle_button_style = control

        ugui.label({
            uid = toggle_button_uids.label,
            text = control.text,
            w = control.w,
            h = control.h,
        })
        if fn then
            fn()
        end
    end)
    return result.primary, result.meta
end
