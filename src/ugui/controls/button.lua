--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiButton : UguiControl
---@field public text UguiRichText The text displayed on the button.
---A button which can be clicked.

ugui.internal.register_validator('UguiButton', function(control)
    ugui.internal.validate('string', control.text)
end)

local button_uids<const> = {
    label = -3,
}


---@param control UguiButton
---@param data UguiControlData
function ugui.button_logic(control, data)
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, data.primary)
end

---Provides custom drawing for UguiButton.
---@param control UguiButton
---@param data UguiControlData
function ugui.button_draw(control, data)
end

local function button_activate(data)
    data.primary = true
    ugui.internal.on_next_frame(function()
        data.primary = false
    end)
end

---@param e UguiClickEvent
function ugui.button_click(e)
    button_activate(e.target_data)
    e.handled = true
end

---@param e UguiKeyDownEvent
function ugui.button_keydown(e)
    if e.keycode ~= Mupen.keycode.SDLK_SPACE or e.is_repeat then return end
    e.target_data.keyboard_active = true
    button_activate(e.target_data)
    e.handled = true
end

---@param e UguiKeyUpEvent
function ugui.button_keyup(e)
    if e.keycode ~= Mupen.keycode.SDLK_SPACE then return end
    e.target_data.keyboard_active = false
    e.handled = true
end

function ugui.button_override_visual_state(params)
    if params.data.keyboard_active then
        params.visual_state = ugui.visual_states.active
    end
end

---Provides additional styling format for UguiButton in an unstructured format.
---@type UguiControlProps
ugui.button_base = {
    states = {
        [ugui.visual_states.normal] = {
            fill = ugui.color_source_to_rgba8('#E1E1E1'),
            stroke = ugui.color_source_to_rgba8('#ADADAD'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.hovered] = {
            fill = ugui.color_source_to_rgba8('#E5F1FB'),
            stroke = ugui.color_source_to_rgba8('#0078D7'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.active] = {
            fill = ugui.color_source_to_rgba8('#CCE4F7'),
            stroke = ugui.color_source_to_rgba8('#005499'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.disabled] = {
            fill = ugui.color_source_to_rgba8('#CCCCCC'),
            stroke = ugui.color_source_to_rgba8('#BFBFBF'),
            text_color = ugui.color_source_to_rgba8('#A0A0A0'),
        },
    },
    logic = ugui.button_logic,
    onclick = ugui.button_click,
    onkeydown = ugui.button_keydown,
    onkeyup = ugui.button_keyup,
    override_visual_state = ugui.button_override_visual_state,
}

---Places a UguiButton.
---@param control UguiButton The control table.
---@param fn fun()? A callback whose placed controls become children of the button.
---@return boolean, UguiMeta # Whether the button has been pressed.
function ugui.button(control, fn)
    ugui.internal.deep_merge_direct(ugui.button_base, control)
    ugui.internal.validate('UguiButton', control)

    local result = ugui.internal.control(control, 'button', function()
        ugui.label({
            uid = button_uids.label,
            text = control.text,
            w = ugui.pct(1),
            h = ugui.pct(1),
        })
        if fn then
            fn()
        end
    end)

    return result.primary, result.meta
end
