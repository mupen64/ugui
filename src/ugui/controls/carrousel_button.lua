--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class CarrouselButton : UguiControl
---@field public items string[] The items contained in the carrousel button.
---@field public selected_index integer The index of the currently selected item into the items array.
---@field public carrousel_button_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public carrousel_button_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public carrousel_button_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---@field public carrousel_button_padding? UguiVector2 The horizontal padding.
---A button which can be toggled on and off.
---TODO: Make wraparound optional

local function carrousel_button_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local label_left<const> = n
    n = n + ugui.label_uids()

    local label_text<const> = n
    n = n + ugui.label_uids()

    local label_right<const> = n
    n = n + ugui.label_uids()

    return {total = n, label_left = label_left, label_text = label_text, label_right = label_right}
end
local carrousel_button_uids<const> = carrousel_button_get_uids()

ugui.carrousel_button_base = {
    carrousel_button_back_colors = ugui.button_base.button_back_colors,
    carrousel_button_border_colors = ugui.button_base.button_border_colors,
    carrousel_button_text_colors = ugui.button_base.button_text_colors,
    carrousel_button_padding = {x = 2, y = 0},
}

---Gets the number of UID slots reserved by a CarrouselButton.
---@return integer
function ugui.carrousel_button_uids()
    return carrousel_button_uids.total
end

---@param control CarrouselButton
---@param data UguiControlData
function ugui.carrousel_button_logic(control, data)
    data.selected_index = control.selected_index

    if ugui.internal.clicked_control == control.uid then
        local relative_x = ugui.internal.environment.mouse_position.x - data.render_rect.x
        if relative_x > data.render_rect.width / 2 then
            data.selected_index = data.selected_index + 1
            if data.selected_index > #control.items then
                data.selected_index = 1
            end
        else
            data.selected_index = data.selected_index - 1
            if data.selected_index < 1 then
                data.selected_index = #control.items
            end
        end
    end

    local selected_index = (control.items and ugui.internal.clamp(data.selected_index, 1, #control.items) or nil)
    data.selected_index = selected_index

    data.primary = selected_index
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        selected_index ~= control.selected_index)
end

---Provides custom drawing for CarrouselButton.
---@param control CarrouselButton
---@param data UguiControlData
function ugui.carrousel_button_draw(control, data)
end

---Places a CarrouselButton.
---@param control CarrouselButton The control table.
---@param fn fun()? A callback whose placed controls become children of the control.
---@return integer, Meta # The new selected index.
function ugui.carrousel_button(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be string[]')
    ugui.internal.assert(type(control.selected_index) == 'number', 'expected selected_index to be number')
    control = ugui.internal.deep_merge(ugui.carrousel_button_base, control)
    control.draw = control.draw or ugui.carrousel_button_draw
    control.logic = control.logic or ugui.carrousel_button_logic

    local label_left_uid<const> = control.uid + carrousel_button_uids.label_left
    local label_text_uid<const> = control.uid + carrousel_button_uids.label_text
    local label_right_uid<const> = control.uid + carrousel_button_uids.label_right

    local result = ugui.internal.control(control, 'carrousel_button', function()
        local visual_state = ugui.get_visual_state(control)

        control.fill = control.fill or control.carrousel_button_back_colors[visual_state]
        control.stroke = control.stroke or control.carrousel_button_border_colors[visual_state]
        local text_color = control.carrousel_button_text_colors[visual_state]
        local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
        local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
        local padding = control.carrousel_button_padding.x
        local data = ugui.internal.control_data[control.uid]

        ugui.label({
            uid = label_left_uid,
            x = ugui.px(padding),
            w = ugui.px(icon_size),
            h = ugui.pct(1),
            text = '[icon:arrow_left]',
            text_color = text_color,
        })

        ugui.label({
            uid = label_text_uid,
            x = ugui.px(padding + icon_size),
            w = ugui.pct(1) - ugui.px((padding + icon_size) * 2),
            h = ugui.pct(1),
            text = data.selected_index and control.items[data.selected_index] or '',
            text_color = text_color,
            plaintext = plaintext,
            wrap = false,
            clip = true,
        })

        ugui.label({
            uid = label_right_uid,
            x = ugui.pct(1) - ugui.px(icon_size - padding),
            w = ugui.px(icon_size),
            h = ugui.pct(1),
            text = '[icon:arrow_right]',
            text_color = text_color,
        })

        if fn then
            fn()
        end
    end)
    ---@cast result ControlReturnValue

    return result.primary, result.meta
end
