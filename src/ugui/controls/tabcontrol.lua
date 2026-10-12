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
---@field public tabcontrol_toggle_button_mixin? table Style mixin for tab headers.
---@field public tabcontrol_listbox_mixin? table Style mixin for the content frame.
---A tab control, which allows the user to choose from a list of tabs.

ugui.tabcontrol_mixin = {
    tabcontrol_rail_size = 17,
    tabcontrol_draw_frame = true,
    tabcontrol_gap_x = 0,
    tabcontrol_gap_y = 0,
    tabcontrol_toggle_button_mixin = ugui.toggle_button_mixin,
    tabcontrol_listbox_mixin = ugui.listbox_mixin,
}

---@class TabControlResult
---@field public selected_index integer The index of the selected tab.
---@field public rectangle UguiRect The visual bounds the selected tab can place its contents in.

---Gets the number of UID slots reserved by a TabControl.
---@param item_count integer The amount of items passed in to the TabControl.
---@return integer
ugui.tabcontrol_uids = function(item_count)
    return 1 + item_count * ugui.toggle_button_uids() + ugui.panel_uids()
end

local function initialize_tabcontrol_data(control, data)
    data.scroll_x = 0
    data.scroll_y = 0
    data.selected_index = control.selected_index
end

---@param control TabControl
---@param data any
---@return ControlReturnValue
local function tabcontrol_get_return_value(control, data)
    data.selected_index = control.selected_index
    return {
        primary = data.selected_index,
        meta = {signal_change = data.signal_change},
    }
end


---Places a TabControl.
---@param control TabControl The control table.
---@param fn fun()? A callback whose placed controls become children of the selected tab's content panel.
---@return TabControlResult, Meta # The result.
ugui.tabcontrol = function(control, fn)
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    ugui.internal.assert(type(control.selected_index) == 'number', 'expected selected_index to be number')
    control = ugui.internal.deep_merge(ugui.tabcontrol_mixin, control)
    local selected_index = control.selected_index
    local content_rectangle
    local current_uid = control.uid + 1

    control.get_return_value = control.get_return_value or tabcontrol_get_return_value
    ugui.internal.control(control, 'tabcontrol', function()
        local x = 0
        local y = 0
        local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
        local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')
        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
        for i = 1, #control.items do
            local item = control.items[i]
            local width = ugui.standard_styler.compute_rich_text(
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

            local _, meta = ugui.toggle_button(ugui.internal.deep_merge(control.tabcontrol_toggle_button_mixin, {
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

        ugui.panel({
            uid = control.uid + 1 + #control.items * ugui.toggle_button_uids(),
            y = content_rectangle.y,
            w = content_rectangle.width,
            h = content_rectangle.height,
        }, fn)
    end, initialize_tabcontrol_data)
    local data = ugui.internal.control_data[control.uid]

    if control.tabcontrol_draw_frame then
        local clone = ugui.internal.deep_merge(control.tabcontrol_listbox_mixin,
            ugui.internal.deep_clone(control))
        clone.items = {}
        ugui.standard_styler.draw_list(clone, data.render_rect)
    end

    data.selected_index = selected_index
    data.signal_change = ugui.internal.process_signal_changes(
        data.signal_change,
        control.selected_index ~= selected_index
    )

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
