--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class TabControl : UguiControl
---@field public items RichText[] The tab headers.
---@field public selected_index integer The index of the currently selected tab.
---@field public tabcontrol_rail_size? number The height of each tab header.
---@field public tabcontrol_draw_frame? boolean Whether to draw the frame around the content.
---@field public tabcontrol_gap_x? number The horizontal gap between tab headers.
---@field public tabcontrol_gap_y? number The vertical gap between rows of tab headers.
---@field public tabcontrol_toggle_button_base? table Base for tab headers.
---@field public tabcontrol_content_stroke_colors? table Base for the content frame.
---A tab control, which allows the user to choose from a list of tabs.

local function tabcontrol_initialize_data(control, data)
    data.scroll_x = 0
    data.scroll_y = 0
    data.selected_index = control.selected_index
end

ugui.tabcontrol_base = {
    tabcontrol_rail_size = 17,
    tabcontrol_draw_frame = true,
    tabcontrol_gap_x = 0,
    tabcontrol_gap_y = 0,
    tabcontrol_toggle_button_base = ugui.toggle_button_base,
    tabcontrol_content_stroke_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#7A7A7A'),
    },
}

---@class TabControlResult
---@field public selected_index integer The index of the selected tab.
---@field public rectangle UguiRect The visual bounds the selected tab can place its contents in.

---Gets the number of UID slots reserved by a TabControl.
---@param item_count integer The amount of items passed in to the TabControl.
---@return integer
function ugui.tabcontrol_uids(item_count)
    return ugui.internal.base_uids_per_control() + 1 + item_count * ugui.toggle_button_uids() + ugui.panel_uids()
end

---@param control TabControl
---@param data UguiControlData
function ugui.tabcontrol_logic(control, data)
    data.selected_index = control.selected_index
    data.primary = data.selected_index
end

---Places a TabControl.
---@param control TabControl The control table.
---@param fn fun()? A callback whose placed controls become children of the selected tab's content panel.
---@return TabControlResult, Meta # The result.
function ugui.tabcontrol(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    ugui.internal.assert(type(control.selected_index) == 'number', 'expected selected_index to be number')
    control = ugui.internal.deep_merge(ugui.tabcontrol_base, control)
    local selected_index = control.selected_index
    local content_rectangle
    local current_uid = control.uid + ugui.internal.base_uids_per_control() + 1

    control.logic = control.logic or ugui.tabcontrol_logic
    ugui.internal.control(control, 'tabcontrol', function()
        local x = 0
        local y = 0
        local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
        local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
        for i = 1, #control.items do
            local item = control.items[i]
            local width = ugui.internal.compute_rich_text(
                item,
                plaintext,
                font_name,
                font_size,
                icon_size
            ).size.x + 10

            -- If it would overflow, wrap onto a new line.
            if x + width > control.w then
                x = 0
                y = y + control.tabcontrol_rail_size
                    + control.tabcontrol_gap_y
            end

            local _, meta = ugui.toggle_button(ugui.internal.deep_merge(control.tabcontrol_toggle_button_base, {
                uid = current_uid,
                is_enabled = control._enabled,
                opacity = control.opacity,
                x = x,
                y = y,
                w = width,
                h = control.tabcontrol_rail_size,
                text = item,
                is_checked = selected_index == i,
            }))

            if meta.signal_change == ugui.signal_change_states.started then
                selected_index = i
            end

            x = x + width + control.tabcontrol_gap_x
            current_uid = current_uid + ugui.toggle_button_uids()
        end

        local rail_size = control.tabcontrol_rail_size
        content_rectangle = {
            x = 0,
            y = rail_size + y,
            width = control.w,
            height = control.h - y - rail_size,
        }

        local content_panel_stroke = nil
        if control.tabcontrol_draw_frame then
            content_panel_stroke = control.tabcontrol_content_stroke_colors[ugui.visual_states.normal]
        end

        ugui.panel({
            uid = control.uid + ugui.internal.base_uids_per_control() + 1 + #control.items * ugui.toggle_button_uids(),
            y = content_rectangle.y,
            w = content_rectangle.width,
            h = content_rectangle.height,
            stroke = content_panel_stroke
        }, fn)
    end, tabcontrol_initialize_data)
    local data = ugui.internal.control_data[control.uid]

    data.selected_index = selected_index
    data.signal_change = ugui.internal.process_signal_changes(
        data.signal_change,
        control.selected_index ~= selected_index
    )
    data.primary = selected_index

    return {
        selected_index = selected_index,
        rectangle = {
            x = control.x + content_rectangle.x,
            y = control.y + content_rectangle.y,
            width = content_rectangle.width,
            height = content_rectangle.height,
        },
    }, {signal_change = data.signal_change}
end
