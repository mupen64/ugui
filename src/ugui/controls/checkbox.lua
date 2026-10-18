--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class CheckBox : UguiControl
---@field public checked boolean? Whether the checkbox is checked. If nil, it is unchecked.
---@field public text RichText? The accompanying text, used when no child callback is provided.
---@field public checkbox_indicator_back_color UguiColorSource? The indicator's background color.
---@field public checkbox_indicator_border_color UguiColorSource? The indicator's border color.
---@field public checkbox_text_color UguiColorSource? The accompanying text color.
---@field public checkbox_indicator_color UguiColorSource? The checkmark color.
---@field public checkbox_indicator_max_size number? The maximum width and height of the indicator.
---A checkbox which can be toggled on and off.

ugui.internal.register_validator('CheckBox', function(control)
    ugui.internal.validate_many({
        {'boolean?', control.checked},
        {'string?', control.text},
        {'UguiColorSource', control.checkbox_indicator_back_color},
        {'UguiColorSource', control.checkbox_indicator_border_color},
        {'UguiColorSource', control.checkbox_text_color},
        {'UguiColorSource', control.checkbox_indicator_color},
        {'number', control.checkbox_indicator_max_size},
    })
end)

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


---Gets the number of UID slots reserved by a CheckBox.
---@return integer
function ugui.checkbox_uids()
    return checkbox_uids.total
end

---@param control CheckBox
---@param data UguiControlData
function ugui.checkbox_logic(control, data)
    local clicked = data.event_checked_pending == true
    if clicked then
        data.event_checked_pending = nil
    else
        data.checked = control.checked or false
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, clicked)

    data.primary = data.checked
end

---@param e UguiClickEvent
local function checkbox_toggle(e)
    local data = e.current_data
    data.checked = not data.checked
    data.primary = data.checked
    data.event_checked_pending = true
    e.handled = true
end

---@param e UguiClickEvent
function ugui.checkbox_click(e)
    if e.button ~= 0 then return end
    checkbox_toggle(e)
end

---@param e UguiKeyDownEvent
function ugui.checkbox_keydown(e)
    if e.keycode ~= Mupen.keycode.SDLK_SPACE or e.is_repeat then return end
    e.current_data.ugui_secondary_visual_state = ugui.visual_states.active
    checkbox_toggle(e)
end

function ugui.checkbox_keyup(e)
    if e.keycode == Mupen.keycode.SDLK_SPACE then
        e.current_data.ugui_secondary_visual_state = nil
    end
end

---Provides custom drawing for CheckBox.
---@param control CheckBox
---@param data UguiControlData
function ugui.checkbox_draw(control, data)
    local indicator = ugui.internal.find_node(control.uid + checkbox_uids.panel_indicator)
    local checkmark = ugui.internal.find_node(control.uid + checkbox_uids.label_checkmark)
    local label = ugui.internal.find_node(control.uid + checkbox_uids.label_text)
    indicator.control.fill = control.checkbox_indicator_back_color
    indicator.control.stroke = control.checkbox_indicator_border_color
    checkmark.control.text_color = control.checkbox_indicator_color
    if label then
        label.control.text_color = control.checkbox_text_color
    end
end

ugui.checkbox_base = {
    checkbox_indicator_back_color = ugui.color_source_to_rgba8('#FFFFFF'),
    checkbox_indicator_border_color = ugui.color_source_to_rgba8('#7A7A7A'),
    checkbox_text_color = ugui.color_source_to_rgba8('#000000'),
    checkbox_indicator_color = ugui.color_source_to_rgba8('#000000'),
    layout = ugui.flex():gap(4),
    checkbox_indicator_max_size = 12,
    states = {
        [ugui.visual_states.hovered] = {
            checkbox_indicator_back_color = ugui.color_source_to_rgba8('#FFFFFF'),
            checkbox_indicator_border_color = ugui.color_source_to_rgba8('#171717'),
        },
        [ugui.visual_states.active] = {
            checkbox_indicator_back_color = ugui.color_source_to_rgba8('#FFFFFF'),
            checkbox_indicator_border_color = ugui.color_source_to_rgba8('#0078D7'),
        },
        [ugui.visual_states.disabled] = {
            checkbox_indicator_back_color = ugui.color_source_to_rgba8('#FFFFFF'),
            checkbox_indicator_border_color = ugui.color_source_to_rgba8('#CCCCCC'),
            checkbox_text_color = ugui.color_source_to_rgba8('#A0A0A0'),
            checkbox_indicator_color = ugui.color_source_to_rgba8('#A0A0A0'),
        },
    },
    draw = ugui.checkbox_draw,
    logic = ugui.checkbox_logic,
    onclick = ugui.checkbox_click,
    onkeydown = ugui.checkbox_keydown,
    onkeyup = ugui.checkbox_keyup,
}

---Places a CheckBox.
---@param control CheckBox The control table.
---@param fn fun()? A callback whose placed controls replace the accompanying text and become children of the checkbox.
---@return boolean checked, Meta meta The new checked state and metadata.
function ugui.checkbox(control, fn)
    control = ugui.internal.deep_merge(ugui.checkbox_base, control)
    ugui.internal.validate('CheckBox', control)

    local result = ugui.internal.control(control, 'checkbox', function()
        local data = ugui.internal.control_data[control.uid]
        local height = type(control.h) == 'number' and control.h
            or (data.render_rect.height > 0 and data.render_rect.height or control.checkbox_indicator_max_size)
        local indicator_size = math.min(control.checkbox_indicator_max_size, math.max(0, height))

        ugui.panel({
            uid = control.uid + checkbox_uids.panel_indicator,
            y = ugui.pct(0.5) - ugui.px(indicator_size / 2),
            w = indicator_size,
            h = indicator_size,
            layout = ugui.flex():shrink(0),
            fill = control.checkbox_indicator_back_color,
            stroke = control.checkbox_indicator_border_color,
            hittestable = false,
        }, function()
            ugui.label({
                uid = control.uid + checkbox_uids.label_checkmark,
                w = ugui.pct(1),
                h = ugui.pct(1),
                text = data.checked and '[icon:checkmark]' or '',
                text_color = control.checkbox_indicator_color,
                hittestable = false,
                fit = true,
            })
        end)
        if fn then
            fn()
        else
            ugui.label({
                uid = control.uid + checkbox_uids.label_text,
                layout = ugui.flex():grow(1),
                h = ugui.pct(1),
                text = control.text or '',
                text_color = control.checkbox_text_color,
                align_x = ugui.alignment.start,
                hittestable = false,
            })
        end
    end)

    return result.primary, result.meta
end
