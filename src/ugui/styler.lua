--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--


---The standard style implementation, which is responsible for drawing controls.
ugui.standard_styler = {

    ---Gets the desired bounds of a listbox's content.
    ---@param control table A table abiding by the ugui control contract
    ---@return _ table A rectangle specifying the desired bounds of the content as `{x = 0, y = 0, width: number, height: number}`.
    get_desired_listbox_content_bounds = function(control)
        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
        local item_height = control.listbox_item_height or ugui.listbox_mixin.listbox_item_height
        -- Since horizontal content bounds measuring is expensive, we only do this if explicitly enabled.
        local max_width = 0
        if control.horizontal_scroll == true then
            for i = 1, #control.items do
                local value = control.items[i]
                local width = painter.measure_text(value, {
                    family = font_name,
                    size = font_size,
                }).w

                if width > max_width then
                    max_width = width
                end
            end
        end

        return {
            x = 0,
            y = 0,
            width = max_width,
            height = item_height * (control.items and #control.items or 0),
        }
    end,
}
