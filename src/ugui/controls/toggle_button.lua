--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ToggleButton : Button
---@field public is_checked boolean? Whether the button is checked. If nil, the ToggleButton is considered unchecked.

---A button which can be toggled on and off.

ugui.internal.register_validator('ToggleButton', function(control)
    ugui.internal.validate_many({
        {'string', control.text},
        {'boolean', control.is_checked},
    })
end)

local function toggle_button_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local label<const> = n
    n = n + ugui.label_uids()

    return {total = n, label = label}
end
local toggle_button_uids<const> = toggle_button_get_uids()


---Gets the number of UID slots reserved by a ToggleButton.
---@return integer
function ugui.toggle_button_uids()
    return toggle_button_uids.total
end

---@param control ToggleButton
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
    data.ugui_secondary_visual_state = ugui.visual_states.active
    data.is_checked = not data.is_checked
    data.primary = data.is_checked
    data.event_is_checked_pending = true
    e.handled = true
end

---Provides custom drawing for ToggleButton.
---@param control ToggleButton
---@param data UguiControlData
function ugui.toggle_button_draw(control, data)
    if control.is_checked and ugui.get_visual_state(control) ~= ugui.visual_states.disabled then
        -- Checked buttons use the active style, regardless of their hover state.
        local base = data.toggle_button_style
        local active_style = ugui.internal.deep_merge(
            base, base.states and base.states[ugui.visual_states.active] or {})
        local p = ugui.internal.painter
        local rectangle = ugui.internal.rect_to_painter_rect(data.render_rect)

        if active_style.fill then
            p:begin_path()
            if active_style.border_radius then
                p:round_rect(rectangle, math.min(active_style.border_radius.x, active_style.border_radius.y))
            else
                p:rect(rectangle)
            end
            p:fill(ugui.internal.color_source_to_painter_color(active_style.fill))
        end

        control.stroke = active_style.stroke
        control.text_color = active_style.text_color
    end
end

function ugui.toggle_button_keyup(e)
    if e.keycode == Mupen.keycode.SDLK_SPACE then
        e.current_data.ugui_secondary_visual_state = nil
    end
end

ugui.toggle_button_base = {
    states = ugui.button_base.states,
    draw = ugui.toggle_button_draw,
    logic = ugui.toggle_button_logic,
    onclick = ugui.toggle_button_click,
    onkeydown = ugui.toggle_button_keydown,
    onkeyup = ugui.toggle_button_keyup,
}

---Places a ToggleButton.
---@param control ToggleButton The control table.
---@param fn fun()? A callback whose placed controls become children of the toggle button.
---@return boolean, Meta # The new check state.
function ugui.toggle_button(control, fn)
    control = ugui.internal.deep_merge(ugui.toggle_button_base, control)
    ugui.internal.validate('ToggleButton', control)
    local result = ugui.internal.control(control, 'toggle_button', function()
        local data = ugui.internal.control_data[control.uid]
        data.toggle_button_style = control

        ugui.label({
            uid = control.uid + toggle_button_uids.label,
            text = control.text,
            w = control.w,
            h = control.h,
        })
        if fn then
            fn()
        end
    end)
    ---@cast result ControlReturnValue

    return result.primary, result.meta
end
