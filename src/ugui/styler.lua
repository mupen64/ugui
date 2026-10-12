--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiDrawRichTextParams
---@field rectangle UguiRect The rich text's bounds.
---@field align_x UguiAlignment? The rich text's horizontal alignment inside the rectangle. If nil, the default is assumed.
---@field align_y UguiAlignment? The rich text's vertical alignment inside the rectangle. If nil, the default is assumed.
---@field text RichText The rich text.
---@field color UguiColorSource The rich text's color. If a rich text segment contains a color, it is used instead.
---@field plaintext boolean? Whether the text is drawn without rich formatting. If nil, false is assumed.
---@field font_name string The font name to use for the text. If nil, the default is assumed.
---@field font_size number The font size to use for the text. If nil, the default is assumed.
---@field icon_size number The rich-text icon size. If nil, the standard styler default is used.
---@field wrap boolean? Whether the text wraps at the rectangle's edges. If nil, false is assumed.
---@field fit boolean? Whether the rich text is scaled down to fit the rectangle. If nil, false is assumed.
---@field clip boolean? Whether the text is clipped to the rectangle. If nil, false is assumed.
---@field text_antialiased boolean? Whether the text is anti-aliased. If nil, true is assumed.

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
