--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class TabControl : Control
---@field public items RichText[] The tab headers.
---@field public selected_index integer The index of the currently selected tab.
---A tab control, which allows the user to choose from a list of tabs.

---@class TabControlResult
---@field public selected_index integer The index of the selected tab.
---@field public rectangle UguiRect The visual bounds the selected tab can place its contents in.

local function tabcontrol_get_uids(control)
    ugui.internal.assert(control ~= nil, 'control is required')
    ---@cast control TabControl
    ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
    return 1 + #control.items * ugui.registry.toggle_button.uids() + ugui.registry.panel.uids()
end

---@type ControlRegistryEntry
ugui.registry.tabcontrol = {
    uids = tabcontrol_get_uids,
    hittestable = nil,
    ---@param control TabControl
    validate = function(control)
        ugui.internal.assert(type(control.items) == 'table', 'expected items to be table')
        ugui.internal.assert(type(control.selected_index) == 'number', 'expected selected_index to be number')
    end,
    ---@param control TabControl
    setup = function(control, data)
        data.scroll_x = 0
        data.scroll_y = 0
        data.selected_index = control.selected_index
    end,
    ---@param control TabControl
    ---@return ControlReturnValue
    logic = function(control, data)
        data.selected_index = control.selected_index
        return {
            primary = data.selected_index,
            meta = {signal_change = data.signal_change},
        }
    end,
}

---Places a TabControl.
---@param control TabControl The control table.
---@param fn fun()? A callback whose placed controls become children of the selected tab's content panel.
---@return TabControlResult, Meta # The result.
ugui.tabcontrol = function(control, fn)
    local selected_index = control.selected_index
    local content_rectangle
    local current_uid = control.uid + 1

    ugui.internal.control(control, 'tabcontrol', function()
        local x = 0
        local y = 0

        for i, item in ipairs(control.items) do
            local width = ugui.standard_styler.compute_rich_text(
                item,
                control.plaintext,
                ugui.standard_styler.params.font_name,
                ugui.standard_styler.params.font_size
            ).size.x + 10

            -- If it would overflow, wrap onto a new line.
            if x + width > control.rectangle.width then
                x = 0
                y = y + ugui.standard_styler.params.tabcontrol.rail_size
                    + ugui.standard_styler.params.tabcontrol.gap_y
            end

            local _, meta = ugui.toggle_button({
                uid = current_uid,
                is_enabled = ugui.internal.is_control_enabled(control),
                opacity = control.opacity,
                rectangle = {
                    x = x,
                    y = y,
                    width = width,
                    height = ugui.standard_styler.params.tabcontrol.rail_size,
                },
                text = item,
                is_checked = selected_index == i,
            })

            if meta.signal_change == ugui.signal_change_states.started then
                selected_index = i
            end

            x = x + width + ugui.standard_styler.params.tabcontrol.gap_x
            current_uid = current_uid + ugui.registry.toggle_button.uids()
        end

        local rail_size = ugui.standard_styler.params.tabcontrol.rail_size
        content_rectangle = {
            x = 0,
            y = rail_size + y,
            width = control.rectangle.width,
            height = control.rectangle.height - y - rail_size,
        }

        ugui.panel({
            uid = control.uid + 1 + #control.items * ugui.registry.toggle_button.uids(),
            rectangle = content_rectangle,
        }, fn)
    end)
    local data = ugui.internal.control_data[control.uid]

    if ugui.standard_styler.params.tabcontrol.draw_frame then
        local clone = ugui.internal.deep_clone(control)
        clone.items = {}
        clone.rectangle = data.render_rect
        ugui.standard_styler.draw_list(clone, clone.rectangle)
    end

    data.selected_index = selected_index
    data.signal_change = ugui.internal.process_signal_changes(
        data.signal_change,
        control.selected_index ~= selected_index
    )

    return {
        selected_index = selected_index,
        rectangle = {
            x = control.rectangle.x + content_rectangle.x,
            y = control.rectangle.y + content_rectangle.y,
            width = content_rectangle.width,
            height = content_rectangle.height,
        },
    }, {signal_change = data.signal_change}
end
