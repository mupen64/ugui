--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Button : UguiControl
---@field public text RichText The text displayed on the button.
---A button which can be clicked.

ugui.internal.register_validator('Button', function(control)
    ugui.internal.validate('string', control.text)
end)

local function button_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local label<const> = n
    n = n + ugui.label_uids()

    return {total = n, label = label}
end
local button_uids<const> = button_get_uids()


---Gets the number of UID slots reserved by a Button.
---@return integer
function ugui.button_uids()
    return button_uids.total
end

---@param control Button
---@param data UguiControlData
function ugui.button_logic(control, data)
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, data.primary)
end

---Provides custom drawing for Button.
---@param control Button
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
    e.target_data.ugui_secondary_visual_state = ugui.visual_states.active
    button_activate(e.target_data)
    e.handled = true
end

---@param e UguiKeyUpEvent
function ugui.button_keyup(e)
    if e.keycode ~= Mupen.keycode.SDLK_SPACE then return end
    e.target_data.ugui_secondary_visual_state = nil
    e.handled = true
end

---Provides additional styling format for Button in an unstructured format.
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
}

---Places a Button.
---@param control Button The control table.
---@param fn fun()? A callback whose placed controls become children of the button.
---@return boolean, Meta # Whether the button has been pressed.
function ugui.button(control, fn)
    control = ugui.internal.deep_merge(ugui.button_base, control)
    ugui.internal.validate('Button', control)

    local result = ugui.internal.control(control, 'button', function()
        ugui.label({
            uid = control.uid + button_uids.label,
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
