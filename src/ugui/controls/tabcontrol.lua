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
---@field public tabcontrol_toggle_button_base UguiControlProps? Base properties for tab headers.
---@field public tabcontrol_content_stroke_color UguiColorSource? The content frame color.
---A tab control, which allows the user to choose from a list of tabs.

ugui.internal.register_validator('TabControl', function(o)
    ugui.internal.validate_many({
        {'table', o.items},
        {'number', o.selected_index},
        {'non-negative number', o.tabcontrol_rail_size},
        {'boolean', o.tabcontrol_draw_frame},
        {'number', o.tabcontrol_gap_x},
        {'number', o.tabcontrol_gap_y},
        {'UguiControlProps', o.tabcontrol_toggle_button_base},
        {'UguiColorSource?', o.tabcontrol_content_stroke_color},
    })
end)

local function tabcontrol_initialize_data(control, data)
    data.scroll_x = 0
    data.scroll_y = 0
    data.selected_index = control.selected_index
end


---@class TabControlResult
---@field public selected_index integer The index of the selected tab.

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

---Provides custom drawing for TabControl.
---@param control TabControl
---@param data UguiControlData
function ugui.tabcontrol_draw(control, data)
    local content_uid = control.uid + ugui.internal.base_uids_per_control() + 1
        + #control.items * ugui.toggle_button_uids()
    local content = assert(ugui.internal.find_node(content_uid))
    -- Forward resolved parent styling before the panel resolves and paints its own properties.
    content.control.stroke = control.tabcontrol_draw_frame and control.tabcontrol_content_stroke_color or nil
end

ugui.tabcontrol_base = {
    tabcontrol_rail_size = 17,
    tabcontrol_draw_frame = true,
    tabcontrol_gap_x = 0,
    tabcontrol_gap_y = 0,
    tabcontrol_toggle_button_base = ugui.toggle_button_base,
    tabcontrol_content_stroke_color = '#7A7A7A',
    draw = ugui.tabcontrol_draw,
    logic = ugui.tabcontrol_logic,
}

---Places a TabControl.
---@param control TabControl The control table.
---@param fn fun()? A callback whose placed controls become children of the selected tab's content panel.
---@return TabControlResult, Meta # The result.
function ugui.tabcontrol(control, fn)
    control = ugui.internal.deep_merge(ugui.tabcontrol_base, control)
    ugui.internal.validate('TabControl', control)
    local selected_index = control.selected_index
    local content_uid = control.uid + ugui.internal.base_uids_per_control() + 1
        + #control.items * ugui.toggle_button_uids()
    local current_uid = control.uid + ugui.internal.base_uids_per_control() + 1

    ugui.internal.control(control, 'tabcontrol', function()
        local x = 0
        local y = 0
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect
        local available_width = rectangle.width > 0 and rectangle.width or math.huge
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
            if x > 0 and x + width > available_width then
                x = 0
                y = y + control.tabcontrol_rail_size
                    + control.tabcontrol_gap_y
            end

            local _, meta = ugui.toggle_button(ugui.internal.fast_deep_merge(control.tabcontrol_toggle_button_base, {
                uid = current_uid,
                is_enabled = data.ugui_enabled,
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

        local content_y = control.tabcontrol_rail_size + y

        ugui.panel({
            uid = content_uid,
            y = content_y,
            w = ugui.pct(1),
            h = ugui.pct(1) - ugui.px(content_y),
            stroke = control.tabcontrol_draw_frame and control.tabcontrol_content_stroke_color or nil,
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
    }, {signal_change = data.signal_change}
end
