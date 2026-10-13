--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class CheckBox : UguiControl
---@field public checked boolean? Whether the checkbox is checked. If nil, it is unchecked.
---@field public text RichText? The accompanying text.
---@field public checkbox_gap? number The gap between the indicator and text.
---@field public checkbox_indicator_max_size? number The maximum width and height of the indicator.
---@field public checkbox_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public checkbox_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public checkbox_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---A checkbox which can be toggled on and off.

local function checkbox_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local panel_indicator<const> = n
    n = n + ugui.panel_uids()

    local label_checkmark<const> = n
    n = n + ugui.label_uids()

    local label_text<const> = n
    n = n + ugui.label_uids()

    return {total = n, panel_indicator = panel_indicator, label_checkmark = label_checkmark, label_text = label_text}
end
local checkbox_uids<const> = checkbox_get_uids()

ugui.checkbox_base = {
    checkbox_gap = 4,
    checkbox_indicator_max_size = 12,
    checkbox_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FFFFFF'),
    },
    checkbox_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#171717'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#0078D7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    checkbox_text_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#A0A0A0'),
    },
}

---Gets the number of UID slots reserved by a CheckBox.
---@return integer
function ugui.checkbox_uids()
    return checkbox_uids.total
end

---@param control CheckBox
---@param data UguiControlData
function ugui.checkbox_logic(control, data)
    data.checked = control.checked or false

    local clicked = ugui.internal.clicked_control == control.uid
    if clicked then
        data.checked = not data.checked
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, clicked)

    data.primary = data.checked
end

---Provides custom drawing for CheckBox.
---@param control CheckBox
---@param data UguiControlData
function ugui.checkbox_draw(control, data)
end

---Places a CheckBox.
---@param control CheckBox The control table.
---@param fn fun()? A callback whose placed controls become children of the checkbox.
---@return boolean, Meta # The new checked state.
function ugui.checkbox(control, fn)
    ugui.internal.assert(type(control.checked) == 'boolean' or control.checked == nil,
        'expected checked to be boolean or nil')
    ugui.internal.assert(type(control.text) == 'string' or control.text == nil,
        'expected text to be string or nil')

    control = ugui.internal.deep_merge(ugui.checkbox_base, control)
    control.draw = control.draw or ugui.checkbox_draw
    control.logic = control.logic or ugui.checkbox_logic

    local result = ugui.internal.control(control, 'checkbox', function()
        local data = ugui.internal.control_data[control.uid]
        local visual_state = ugui.get_visual_state(control)
        local text_color = control.checkbox_text_colors[visual_state]
        local height = type(control.h) == 'number' and control.h
            or (data.render_rect.height > 0 and data.render_rect.height or control.checkbox_indicator_max_size)
        local indicator_size = math.min(control.checkbox_indicator_max_size, math.max(0, height))
        local text_x = indicator_size + control.checkbox_gap

        ugui.panel({
            uid = control.uid + checkbox_uids.panel_indicator,
            y = ugui.pct(0.5) - ugui.px(indicator_size / 2),
            w = indicator_size,
            h = indicator_size,
            fill = control.checkbox_back_colors[visual_state],
            stroke = control.checkbox_border_colors[visual_state],
            hittestable = false,
        }, function()
            ugui.label({
                uid = control.uid + checkbox_uids.label_checkmark,
                w = ugui.pct(1),
                h = ugui.pct(1),
                text = data.checked and '[icon:checkmark]' or '',
                text_color = text_color,
                hittestable = false,
                fit = true,
            })
        end)
        ugui.label({
            uid = control.uid + checkbox_uids.label_text,
            x = text_x,
            w = ugui.pct(1) - ugui.px(text_x),
            h = ugui.pct(1),
            text = control.text or '',
            text_color = text_color,
            align_x = ugui.alignment.start,
            hittestable = false,
        })

        if fn then
            fn()
        end
    end)

    return result.primary, result.meta
end
