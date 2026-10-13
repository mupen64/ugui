--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Button : UguiControl
---@field public text RichText The text displayed on the button.
---@field public button_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public button_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public button_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---A button which can be clicked.

local function button_get_uids()
    local n = 1

    local label<const> = n
    n = n + ugui.label_uids()

    return {total = n, label = label}
end
local button_uids<const> = button_get_uids()

---Gets the number of UID slots reserved by a Button.
---@return integer
ugui.button_uids = function()
    return button_uids.total
end

---@param control Button
---@param data UguiControlData
---@return ControlReturnValue
local function button_get_return_value(control, data)
    local pressed = ugui.internal.clicked_control == control.uid

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, pressed)

    return {
        primary = pressed,
        meta = {
            signal_change = data.signal_change,
        },
    }
end

---Contains additional styling format for Button in an unstructured format.
ugui.button_mixin = {
    button_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#E1E1E1'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#E5F1FB'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#CCE4F7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    button_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#ADADAD'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#0078D7'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#005499'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#BFBFBF'),
    },
    button_text_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#A0A0A0'),
    },
}

---Provides custom drawing for Button.
---@param control Button
---@param data UguiControlData
ugui.button_draw = function(control, data)
end

---Places a Button.
---@param control Button The control table.
---@param fn fun()? A callback whose placed controls become children of the button.
---@return boolean, Meta # Whether the button has been pressed.
ugui.button = function(control, fn)
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    control = ugui.internal.deep_merge(ugui.button_mixin, control)
    control.get_return_value = control.get_return_value or button_get_return_value

    local result = ugui.internal.control(control, 'button', function()
        local visual_state = ugui.get_visual_state(control)

        control.fill = control.fill or control.button_back_colors[visual_state]
        control.stroke = control.stroke or control.button_border_colors[visual_state]
        local text_color<const> = control.button_text_colors[visual_state]

        ugui.label({
            uid = control.uid + button_uids.label,
            text = control.text,
            text_color = text_color,
            w = control.w,
            h = control.h,
        })
        if fn then
            fn()
        end
    end)

    return result.primary, result.meta
end
