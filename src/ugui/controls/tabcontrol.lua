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
    return ugui.internal.base_uids_per_control() + 1 + item_count * ugui.toggle_button_uids()
        + ugui.panel_uids() * 4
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

    local layout_uid = content_uid + ugui.panel_uids()
    local headers_uid = layout_uid + ugui.panel_uids()
    local body_uid = headers_uid + ugui.panel_uids()

    ugui.internal.control(control, 'tabcontrol', function()
        local data = ugui.internal.control_data[control.uid]
        local plaintext = ugui.internal.resolve_prop(control, 'plaintext')
        local icon_size = ugui.internal.resolve_prop(control, 'icon_size')
        local font_name = ugui.internal.resolve_prop(control, 'font_name')
        local font_size = ugui.internal.resolve_prop(control, 'font_size')
        ugui.panel({
            uid = layout_uid,
            layout = ugui.flex():direction('column'),
            w = ugui.pct(1),
            h = ugui.pct(1),
        }, function()
            ugui.panel({
                uid = headers_uid,
                layout = ugui.flex():wrap('wrap'):gap(control.tabcontrol_gap_x, control.tabcontrol_gap_y)
                    :align_items('start'):shrink(0),
                minh = control.tabcontrol_rail_size,
            }, function()
                for i = 1, #control.items do
                    local item = control.items[i]
                    local width = ugui.internal.compute_rich_text(
                        item,
                        plaintext,
                        font_name,
                        font_size,
                        icon_size
                    ).size.x + 10
                    local _, meta = ugui.toggle_button(ugui.internal.deep_merge(control.tabcontrol_toggle_button_base, {
                        uid = current_uid,
                        is_enabled = data.ugui_enabled,
                        opacity = control.opacity,
                        layout = ugui.flex():shrink(0),
                        x = 0,
                        y = 0,
                        w = width,
                        h = control.tabcontrol_rail_size,
                        text = item,
                        is_checked = selected_index == i,
                    }))
                    if meta.signal_change == ugui.signal_change_states.started then
                        selected_index = i
                    end
                    current_uid = current_uid + ugui.toggle_button_uids()
                end
            end)
            ugui.panel({
                uid = body_uid,
                layout = ugui.flex():grow(1),
                w = ugui.pct(1),
            }, function()
                ugui.panel({
                    uid = content_uid,
                    w = ugui.pct(1),
                    h = ugui.pct(1),
                    stroke = control.tabcontrol_draw_frame and control.tabcontrol_content_stroke_color or nil,
                }, fn)
            end)
        end)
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
