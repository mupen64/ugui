--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ToggleButton : Button
---@field public is_checked boolean? Whether the button is checked. If nil, the ToggleButton is considered unchecked.
---@field public toggle_button_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public toggle_button_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public toggle_button_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---A button which can be toggled on and off.

local function toggle_button_get_uids()
    local n = 1

    local label<const> = n
    n = n + ugui.label_uids()

    return {total = n, label = label}
end
local toggle_button_uids<const> = toggle_button_get_uids()

---Gets the number of UID slots reserved by a ToggleButton.
---@return integer
ugui.toggle_button_uids = function()
    return toggle_button_uids.total
end

---@param control ToggleButton
---@param data UguiControlData
---@return ControlReturnValue
local function toggle_button_get_return_value(control, data)
    data.is_checked = control.is_checked

    local pressed = ugui.internal.clicked_control == control.uid

    if pressed then
        data.is_checked = not data.is_checked
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, pressed)

    return {
        primary = data.is_checked,
        meta = {
            signal_change = data.signal_change,
        },
    }
end

---Contains additional styling format for ToggleButton in an unstructured format.
ugui.toggle_button_mixin = {
    toggle_button_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#E1E1E1'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#E5F1FB'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#CCE4F7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    toggle_button_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#ADADAD'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#0078D7'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#005499'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#BFBFBF'),
    },
    toggle_button_text_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#A0A0A0'),
    },
}

---Provides custom drawing for ToggleButton.
---@param control ToggleButton
---@param data UguiControlData
ugui.toggle_button_draw = function(control, data)
end

---Places a ToggleButton.
---@param control ToggleButton The control table.
---@param fn fun()? A callback whose placed controls become children of the toggle button.
---@return boolean, Meta # The new check state.
ugui.toggle_button = function(control, fn)
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    ugui.internal.assert(type(control.is_checked) == 'boolean', 'expected is_checked to be boolean')
    control = ugui.internal.deep_merge(ugui.toggle_button_mixin, control)
    control.get_return_value = control.get_return_value or toggle_button_get_return_value
    local result = ugui.internal.control(control, 'toggle_button', function()
        local visual_state = ugui.get_visual_state(control)
        if visual_state ~= ugui.visual_states.disabled and control.is_checked then
            visual_state = ugui.visual_states.active
        end

        control.fill = control.fill or control.toggle_button_back_colors[visual_state]
        control.stroke = control.stroke or control.toggle_button_border_colors[visual_state]
        local text_color<const> = control.toggle_button_text_colors[visual_state]

        ugui.label({
            uid = control.uid + toggle_button_uids.label,
            text = control.text,
            text_color = text_color,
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
