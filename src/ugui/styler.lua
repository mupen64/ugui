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


















    ---Draws a ListBox with the specified parameters.
    ---@param control ListBox The control table.
    draw_listbox = function(control)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect

        local visual_state = ugui.get_visual_state(control)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.listbox_border_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(control.listbox_back_colors[visual_state]))

        local content_bounds = ugui.standard_styler.get_desired_listbox_content_bounds(control)
        local scroll_x = data.scroll_x and data.scroll_x or 0
        local scroll_y = data.scroll_y and data.scroll_y or 0

        local index_begin = (scroll_y * (content_bounds.height - rectangle.height)) / control.listbox_item_height
        local index_end = (rectangle.height + (scroll_y * (content_bounds.height - rectangle.height))) / control.listbox_item_height
        index_begin = ugui.internal.clamp(math.floor(index_begin), 1, #control.items)
        index_end = ugui.internal.clamp(math.ceil(index_end), 1, #control.items)

        local x_offset = math.max((content_bounds.width - rectangle.width) * scroll_x, 0)

        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
        local plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext')
        local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
        local icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size')

        p:save()
        p:clip(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))

        for i = index_begin, index_end, 1 do
            local y_offset = (control.listbox_item_height * (i - 1)) - (scroll_y * (content_bounds.height - rectangle.height))

            local item_visual_state = ugui.visual_states.normal
            if not control._enabled then
                item_visual_state = ugui.visual_states.disabled
            end

            if data.selected_index == i and control._enabled then
                item_visual_state = ugui.visual_states.active
            end

            if not control.items[i] then
                goto continue
            end

            p:begin_path()
            p:rect(ugui.internal.rect_to_painter_rect({
                x = rectangle.x - x_offset,
                y = rectangle.y + y_offset,
                width = math.max(content_bounds.width, rectangle.width),
                height = control.listbox_item_height,
            }))
            p:fill(ugui.internal.color_source_to_painter_color(control.listbox_item_back_colors[item_visual_state]))

            local rect = {
                x = (rectangle.x - x_offset) + 2,
                y = rectangle.y + y_offset,
                width = math.max(content_bounds.width, rectangle.width) - 4,
                height = control.listbox_item_height,
            }
            ugui.internal.draw_rich_text({
                rectangle = rect,
                align_x = ugui.alignment.start,
                text = control.items[i],
                color = control.listbox_item_text_colors[item_visual_state],
                plaintext = plaintext,
                text_antialiased = text_antialiased,
                font_name = font_name,
                font_size = font_size,
                icon_size = icon_size,
                wrap = false,
            })
            ::continue::
        end

        p:restore()
    end,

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
