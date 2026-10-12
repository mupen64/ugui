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

    ---Draws a raised frame with the specified parameters.
    ---@param control Joystick The control table.
    ---@param visual_state VisualState The control's visual state.
    draw_raised_frame = function(control, visual_state)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect
        local back = control.joystick_frame_back_colors or control.joystick_back_colors
            or ugui.joystick_mixin.joystick_back_colors
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.joystick_border_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(back[visual_state]))
    end,

    ---Draws an edit frame with the specified parameters.
    ---@param rectangle UguiRect The control bounds.
    ---@param visual_state VisualState The control's visual state.
    ---@param back_colors table<integer, UguiColorSource> The background colors.
    ---@param border_colors table<integer, UguiColorSource> The border colors.
    draw_edit_frame = function(rectangle, visual_state, back_colors, border_colors)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(border_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(back_colors[visual_state]))
    end,

    ---Draws a list frame with the specified parameters.
    ---@param rectangle UguiRect The control bounds.
    ---@param visual_state VisualState The control's visual state.
    ---@param control ListBox The listbox control.
    draw_list_frame = function(rectangle, visual_state, control)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.listbox_border_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(control.listbox_back_colors[visual_state]))
    end,

    ---Draws a scrollbar with the specified parameters.
    ---@param control ScrollBar
    ---@param thumb_rectangle UguiRect The scrollbar thumb's bounds.
    draw_scrollbar = function(control, thumb_rectangle)
        local visual_state = ugui.get_visual_state(control)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_back_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(thumb_rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_thumb_colors[visual_state]))
    end,

    ---Draws a list item with the specified parameters.
    ---@param control ListBox The associated list control.
    ---@param item string The list item's text.
    ---@param rectangle UguiRect The list item's bounds.
    ---@param visual_state VisualState The control's visual state.
    draw_list_item = function(control, item, rectangle, visual_state)
        if not item then
            return
        end
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.listbox_item_back_colors[visual_state]))

        local rect = {
            x = rectangle.x + 2,
            y = rectangle.y,
            width = rectangle.width - 4,
            height = rectangle.height,
        }
        ugui.internal.draw_rich_text({
            rectangle = rect,
            align_x = ugui.alignment.start,
            text = item,
            color = control.listbox_item_text_colors[visual_state],
            plaintext = ugui.internal.get_inherited_prop_value(control, 'plaintext'),
            text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased'),
            icon_size = ugui.internal.get_inherited_prop_value(control, 'icon_size'),
            wrap = false,
        })
    end,

    ---Draws a list with the specified parameters.
    ---@param control ListBox The control table.
    ---@param rectangle UguiRect The list item's bounds.
    draw_list = function(control, rectangle)
        local visual_state = ugui.get_visual_state(control)
        local data = ugui.internal.control_data[control.uid]

        ugui.standard_styler.draw_list_frame(rectangle, visual_state, control)

        local content_bounds = ugui.standard_styler.get_desired_listbox_content_bounds(control)
        -- item y position:
        -- y = (20 * (i - 1)) - (scroll_y * ((20 * #control.items) - rectangle.height))
        local scroll_x = data.scroll_x and data.scroll_x or 0
        local scroll_y = data.scroll_y and data.scroll_y or 0

        local index_begin = (scroll_y *
                (content_bounds.height - rectangle.height)) /
            control.listbox_item_height

        local index_end = (rectangle.height + (scroll_y *
                (content_bounds.height - rectangle.height))) /
            control.listbox_item_height

        index_begin = ugui.internal.clamp(math.floor(index_begin), 1, #control.items)
        index_end = ugui.internal.clamp(math.ceil(index_end), 1, #control.items)

        local x_offset = math.max((content_bounds.width - rectangle.width) * scroll_x, 0)

        local p = ugui.internal.painter
        p:save()
        p:clip(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))

        for i = index_begin, index_end, 1 do
            local y_offset = (control.listbox_item_height * (i - 1)) -
                (scroll_y * (content_bounds.height - rectangle.height))

            local item_visual_state = ugui.visual_states.normal
            if not control._enabled then
                item_visual_state = ugui.visual_states.disabled
            end

            if data.selected_index == i and control._enabled then
                item_visual_state = ugui.visual_states.active
            end

            ugui.standard_styler.draw_list_item(control, control.items[i], {
                x = rectangle.x - x_offset,
                y = rectangle.y + y_offset,
                width = math.max(content_bounds.width, rectangle.width),
                height = control.listbox_item_height,
            }, item_visual_state)
        end

        p:restore()
    end,

    ---Draws a menu frame with the specified parameters.
    ---@param rectangle UguiRect The control's bounds.
    ---@param visual_state VisualState The control's visual state.
    ---@param control Menu The menu control.
    draw_menu_frame = function(rectangle, visual_state, control)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.menu_border_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(control.menu_back_colors[visual_state]))
    end,

    ---Draws a menu item with the specified parameters.
    ---@param item MenuItem The menu item.
    ---@param rectangle UguiRect The control's bounds.
    ---@param visual_state VisualState The control's visual state.
    ---@param text_antialiased boolean? Whether the text is anti-aliased. If nil, true is assumed.
    ---@param control Menu The menu control.
    draw_menu_item = function(item, rectangle, visual_state, text_antialiased, control)
        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')

        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.menu_item_back_colors[visual_state]))
        local text_color = control.menu_item_text_colors[visual_state]
        p:save()
        p:clip(ugui.internal.rect_to_painter_rect(rectangle))

        if item.checked then
            local icon_rect = ugui.internal.inflate_rect({
                x = rectangle.x + (control.menu_item_left_padding - rectangle.height) * 0.5,
                y = rectangle.y,
                width = rectangle.height,
                height = rectangle.height,
            }, -3)
            ugui.draw_icon(icon_rect, text_color, 'checkmark')
        end

        if item.items then
            local icon_rect = ugui.internal.inflate_rect({
                x = rectangle.x + rectangle.width - (control.menu_item_right_padding),
                y = rectangle.y,
                width = control.menu_item_right_padding,
                height = rectangle.height,
            }, -3)
            ugui.draw_icon(icon_rect, text_color, 'arrow_right')
        end

        local text_rect = {
            x = rectangle.x + control.menu_item_left_padding,
            y = rectangle.y,
            width = 9999999,
            height = rectangle.height,
        }

        p:begin_path()
        p:text(item.text, ugui.internal.rect_to_painter_rect(text_rect), {
            family = font_name,
            size = font_size,
            weight = 400,
            slant = 'normal',
            align_x = 'left',
            align_y = 'center',
            antialiased = text_antialiased ~= false,
            overflow = 'visible',
            clip = false,
        })
        p:fill(ugui.internal.color_source_to_painter_color(text_color))

        p:restore()
    end,

    ---Draws a menu with the specified parameters.
    ---@param control Menu The menu control.
    ---@param rectangle UguiRect The control's bounds.
    ---@param hovered_index integer? The item to highlight for this menu level.
    draw_menu = function(control, rectangle, hovered_index)
        local visual_state = ugui.get_visual_state(control)
        ugui.standard_styler.draw_menu_frame(rectangle, visual_state, control)
        if hovered_index == nil then
            hovered_index = ugui.internal.control_data[control.uid].hovered_index
        end

        local y = rectangle.y

        for i = 1, #control.items do
            local item = control.items[i]
            local rectangle = ugui.internal.inflate_rect({
                x = rectangle.x,
                y = y,
                width = rectangle.width,
                height = control.menu_item_height,
            }, -1)

            local visual_state = ugui.visual_states.normal
            if hovered_index == i then
                visual_state = ugui.visual_states.hovered
            end
            if item.enabled == false then
                visual_state = ugui.visual_states.disabled
            end
            ugui.standard_styler.draw_menu_item(item, rectangle, visual_state,
                ugui.internal.get_inherited_prop_value(control, 'text_antialiased'), control)

            y = y + control.menu_item_height
        end
    end,

    ---Draws a TextBox with the specified parameters.
    ---@param control TextBox The textbox control.
    ---@param visual_state VisualState The visual state.
    draw_textbox = function(control, visual_state)
        local data = ugui.internal.control_data[control.uid]
        local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
        local rectangle = data.render_rect
        local text<const> = data.text
        local scroll_offset = data.scroll_offset
        local scrolled_text<const> = scroll_offset == 1 and text or text:sub(scroll_offset)

        local keyboard_captured = ugui.internal.keyboard_captured_control == control.uid

        local p = ugui.internal.painter
        p:save()

        local should_visualize_selection =
            control._enabled
            and data.selection_start ~= data.selection_end
            and keyboard_captured

        local padding_x = control.textbox_padding.x
        local text_x = rectangle.x + padding_x
        local available_width = math.max(0, rectangle.width - padding_x * 2)
        p:clip(ugui.internal.rect_to_painter_rect({
            x = text_x,
            y = rectangle.y,
            width = available_width,
            height = rectangle.height,
        }))
        local text_style = {
            family = font_name,
            size = font_size,
        }
        local text_x_align = control.text_x_align
        if scroll_offset == 1 and
            (text_x_align == ugui.alignment.center or text_x_align == ugui.alignment['end']) then
            local text_width = painter.measure_text(scrolled_text, text_style).w
            if text_width < available_width then
                local remaining_width = available_width - text_width
                text_x = text_x + (text_x_align == ugui.alignment.center and remaining_width / 2 or remaining_width)
            end
        end
        local text_rect = ugui.internal.rect_to_painter_rect({
            x = text_x,
            y = rectangle.y,
            width = 9999,
            height = rectangle.height,
        })
        local draw_text_style = {
            family = text_style.family,
            size = text_style.size,
            weight = 400,
            slant = 'normal',
            align_x = 'left',
            align_y = 'top',
            antialiased = text_antialiased ~= false,
            overflow = 'visible',
            clip = false,
        }
        local text_color = control.textbox_text_colors[visual_state]
        local should_draw_caret = visual_state == ugui.visual_states.active and not should_visualize_selection
            and math.floor((os.clock() - (data.caret_blink_start or 0)) * 2) % 2 == 0
        local caret_x
        local selection_start_x
        local selection_width
        local caret_height<const> = font_size * 1.5

        if should_visualize_selection or should_draw_caret then
            local first_visible_index = math.max(1, scroll_offset)
            local last_local_index = #scrolled_text + 1
            local hit_test_options = {wrap = 'none', clip = false}
            local function x_at_index(index)
                local local_index = math.max(1, math.min(last_local_index, index - first_visible_index + 1))
                local position = painter.hittest_text_index(scrolled_text, local_index, text_style, hit_test_options)
                return text_x + position.x
            end

            if should_visualize_selection then
                selection_start_x = x_at_index(data.selection_start)
                selection_width = x_at_index(data.selection_end) - selection_start_x
            else
                caret_x = x_at_index(data.caret_index)
            end
        end

        if should_visualize_selection then
            p:begin_path()
            p:rect(ugui.internal.rect_to_painter_rect({
                x = selection_start_x,
                y = rectangle.y,
                width = selection_width,
                height = caret_height,
            }))
            p:fill(ugui.internal.color_source_to_painter_color(control.textbox_selection_color))
        end
        p:begin_path()
        p:text(scrolled_text, text_rect, draw_text_style)
        p:fill(ugui.internal.color_source_to_painter_color(text_color))

        if should_visualize_selection then
            p:save()
            p:clip(ugui.internal.rect_to_painter_rect({
                x = selection_start_x,
                y = rectangle.y,
                width = selection_width,
                height = rectangle.height,
            }))

            p:begin_path()
            p:text(scrolled_text, text_rect, draw_text_style)
            p:fill(ugui.internal.color_source_to_painter_color(ugui.invert_color(text_color)))

            p:restore()
        end

        if should_draw_caret then
            p:begin_path()
            p:line(caret_x, rectangle.y + 3, caret_x, rectangle.y + caret_height - 3)
            p:stroke(ugui.internal.color_source_to_painter_color(control.textbox_caret_color), {width = 1})
        end

        p:restore()
    end,

    ---@param control Trackbar The trackbar control.
    ---@param visual_state VisualState The visual state.
    ---@param is_horizontal boolean Whether the track is horizontal.
    draw_track = function(control, visual_state, is_horizontal)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect
        local track_rectangle = {}
        if not is_horizontal then
            track_rectangle = {
                x = rectangle.x + rectangle.width / 2 -
                    control.trackbar_track_thickness / 2,
                y = rectangle.y,
                width = control.trackbar_track_thickness,
                height = rectangle.height,
            }
        else
            track_rectangle = {
                x = rectangle.x,
                y = rectangle.y + rectangle.height / 2 -
                    control.trackbar_track_thickness / 2,
                width = rectangle.width,
                height = control.trackbar_track_thickness,
            }
        end

        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(track_rectangle, 1)))
        p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_border_colors[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(track_rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_back_colors[visual_state]))
    end,

    ---Draws a Trackbar's thumb with the specified parameters.
    ---@param control Trackbar The control table.
    ---@param visual_state VisualState The control's visual state.
    ---@param is_horizontal boolean Whether the trackbar is horizontal.
    ---@param value number The trackbar's value.
    draw_thumb = function(control, visual_state, is_horizontal, value)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect
        local head_rectangle = {}
        local effective_bar_height = math.min(
            (is_horizontal and rectangle.height or rectangle.width) * 2,
            control.trackbar_bar_height)
        if not is_horizontal then
            head_rectangle = {
                x = rectangle.x + rectangle.width / 2 -
                    effective_bar_height / 2,
                y = rectangle.y + (value * rectangle.height) -
                    control.trackbar_bar_width / 2,
                width = effective_bar_height,
                height = control.trackbar_bar_width,
            }
        else
            head_rectangle = {
                x = rectangle.x + (value * rectangle.width) -
                    control.trackbar_bar_width / 2,
                y = rectangle.y + rectangle.height / 2 -
                    effective_bar_height / 2,
                width = control.trackbar_bar_width,
                height = effective_bar_height,
            }
        end
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(head_rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(control.trackbar_thumb_colors[visual_state]))
    end,

    ---Draws a Trackbar with the specified parameters.
    ---@param control Trackbar The control table.
    draw_trackbar = function(control)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = data.render_rect
        local visual_state = ugui.get_visual_state(control)

        if ugui.internal.mouse_captured_control == control.uid and control._enabled then
            visual_state = ugui.visual_states.active
        end

        local is_horizontal = rectangle.width > rectangle.height

        ugui.standard_styler.draw_track(control, visual_state, is_horizontal)
        ugui.standard_styler.draw_thumb(control, visual_state, is_horizontal, data.value)
    end,

    ---Draws a square saturation/value color picker with its hue band.
    ---@param control ColorPicker The control table.
    ---@param square UguiRect The square saturation/value field.
    ---@param band UguiRect The band's bounds.
    ---@param hue number The selected hue in the range 0-1.
    ---@param hue_color UguiRGBAF The fully saturated color for the selected hue.
    ---@param saturation number The selected saturation in the range 0-1.
    ---@param value number The selected value in the range 0-1.
    ---@param band_position string The side of the square occupied by the band.
    draw_colorpicker = function(control, square, band, hue, hue_color, saturation, value, band_position)
        ---@type any
        local colorpicker_style = control
        local p = ugui.internal.painter
        local square_painter_rect = ugui.internal.rect_to_painter_rect(square)

        if band.width > 0 and band.height > 0 then
            local band_painter_rect = ugui.internal.rect_to_painter_rect(band)
            local band_is_horizontal = band_position == 'top' or band_position == 'bottom'

            p:begin_path()
            p:rect(band_painter_rect)
            p:fill({
                type = 'linear_gradient',
                x0 = band_is_horizontal and band.x or band.x + band.width / 2,
                y0 = band_is_horizontal and band.y + band.height / 2 or band.y,
                x1 = band_is_horizontal and band.x + band.width or band.x + band.width / 2,
                y1 = band_is_horizontal and band.y + band.height / 2 or band.y + band.height,
                stops = {
                    {offset = 0, color = colorpicker_style.colorpicker_hue_colors[1]},
                    {offset = 1 / 6, color = colorpicker_style.colorpicker_hue_colors[2]},
                    {offset = 2 / 6, color = colorpicker_style.colorpicker_hue_colors[3]},
                    {offset = 3 / 6, color = colorpicker_style.colorpicker_hue_colors[4]},
                    {offset = 4 / 6, color = colorpicker_style.colorpicker_hue_colors[5]},
                    {offset = 5 / 6, color = colorpicker_style.colorpicker_hue_colors[6]},
                    {offset = 1, color = colorpicker_style.colorpicker_hue_colors[7]},
                },
            })

            local hue_marker = band_is_horizontal
                and band.x + hue * band.width
                or band.y + hue * band.height
            p:save()
            p:clip(band_painter_rect)
            p:begin_path()
            if band_is_horizontal then
                p:line(hue_marker, band.y, hue_marker, band.y + band.height)
            else
                p:line(band.x, hue_marker, band.x + band.width, hue_marker)
            end
            p:stroke(colorpicker_style.colorpicker_marker_border, {width = 3})
            p:begin_path()
            if band_is_horizontal then
                p:line(hue_marker, band.y, hue_marker, band.y + band.height)
            else
                p:line(band.x, hue_marker, band.x + band.width, hue_marker)
            end
            p:stroke(colorpicker_style.colorpicker_marker_fill, {width = 1})
            p:restore()

            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke(colorpicker_style.colorpicker_outline, {width = 1})
        end

        p:begin_path()
        p:rect(square_painter_rect)
        p:fill(ugui.internal.rgbaf_to_painter_color(hue_color))

        p:begin_path()
        p:rect(square_painter_rect)
        p:fill({
            type = 'linear_gradient',
            x0 = square.x,
            y0 = square.y,
            x1 = square.x + square.width,
            y1 = square.y,
            stops = {
                {offset = 0, color = colorpicker_style.colorpicker_white},
                {offset = 1, color = colorpicker_style.colorpicker_transparent_white},
            },
        })

        p:begin_path()
        p:rect(square_painter_rect)
        p:fill({
            type = 'linear_gradient',
            x0 = square.x,
            y0 = square.y,
            x1 = square.x,
            y1 = square.y + square.height,
            stops = {
                {offset = 0, color = colorpicker_style.colorpicker_transparent_black},
                {offset = 1, color = colorpicker_style.colorpicker_black},
            },
        })

        local marker_x = square.x + saturation * square.width
        local marker_y = square.y + (1 - value) * square.height
        p:save()
        p:clip(square_painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke(colorpicker_style.colorpicker_marker_border, {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke(colorpicker_style.colorpicker_marker_fill, {width = 1})
        p:restore()

        p:begin_path()
        p:rect(square_painter_rect)
        p:stroke(control.is_enabled == false and colorpicker_style.colorpicker_disabled_outline or
            colorpicker_style.colorpicker_outline, {width = 1})
    end,

    ---Draws a hue/saturation color wheel with a value band.
    ---@param control ColorPicker The control table.
    ---@param circle UguiRect The square bounds of the color wheel.
    ---@param band UguiRect The value band's bounds.
    ---@param hue number The selected hue in the range 0-1.
    ---@param saturation number The selected saturation in the range 0-1.
    ---@param value number The selected value in the range 0-1.
    ---@param band_position string The side of the wheel occupied by the value band.
    draw_colorpicker_circle = function(control, circle, band, hue, saturation, value, band_position)
        ---@type any
        local colorpicker_style = control
        local p = ugui.internal.painter
        local painter_rect = ugui.internal.rect_to_painter_rect(circle)
        local center_x = circle.x + circle.width / 2
        local center_y = circle.y + circle.height / 2
        local radius = circle.width / 2
        if circle.width > 0 and circle.height > 0 then
            local image_width = 256
            local image_height = 256
            local image = ugui.internal.colorpicker_circle_image
            if not image then
                image = painter.new_image(image_width, image_height)
                image:paint(function(wheel_painter)
                    local wheel_center_x = image_width / 2
                    local wheel_center_y = image_height / 2
                    local wheel_radius = image_width / 2
                    local segment_count = 120
                    local angle_step = 2 * math.pi / segment_count
                    local overlap = angle_step / 2

                    for i = 0, segment_count - 1 do
                        local angle_start = i * angle_step - overlap
                        local angle_end = (i + 1) * angle_step + overlap
                        wheel_painter:begin_path()
                        wheel_painter:move_to(wheel_center_x, wheel_center_y)
                        wheel_painter:arc(wheel_center_x, wheel_center_y, wheel_radius,
                            angle_start, angle_end)
                        wheel_painter:close_path()
                        wheel_painter:fill(ugui.internal.rgbaf_to_painter_color(
                            ugui.internal.hsv_to_rgbaf((i + 0.5) / segment_count, 1, 1)))
                    end

                    wheel_painter:begin_path()
                    wheel_painter:rect({x = 0, y = 0, w = image_width, h = image_height})
                    wheel_painter:fill({
                        type = 'radial_gradient',
                        center_x = wheel_center_x,
                        center_y = wheel_center_y,
                        radius_x = wheel_radius,
                        radius_y = wheel_radius,
                        stops = {
                            {offset = 0, color = colorpicker_style.colorpicker_white},
                            {offset = 1, color = colorpicker_style.colorpicker_transparent_white},
                        },
                    })
                end)
                ugui.internal.colorpicker_circle_image = image
            end

            p:image(image, painter_rect, {
                sampling = 'linear',
                tint = {r = value, g = value, b = value, a = 1},
            })
        end

        if band.width > 0 and band.height > 0 then
            local band_is_horizontal = band_position == 'top' or band_position == 'bottom'
            local band_painter_rect = ugui.internal.rect_to_painter_rect(band)
            local value_color = ugui.internal.rgbaf_to_painter_color(ugui.internal.hsv_to_rgbaf(hue, saturation, 1))
            local dark_color = colorpicker_style.colorpicker_black
            p:begin_path()
            p:rect(band_painter_rect)
            p:fill({
                type = 'linear_gradient',
                x0 = band_is_horizontal and band.x or band.x + band.width / 2,
                y0 = band_is_horizontal and band.y + band.height / 2 or band.y,
                x1 = band_is_horizontal and band.x + band.width or band.x + band.width / 2,
                y1 = band_is_horizontal and band.y + band.height / 2 or band.y + band.height,
                stops = band_is_horizontal
                    and {{offset = 0, color = dark_color}, {offset = 1, color = value_color}}
                    or {{offset = 0, color = value_color}, {offset = 1, color = dark_color}},
            })

            local value_marker = band_is_horizontal
                and band.x + value * band.width
                or band.y + (1 - value) * band.height
            p:save()
            p:clip(band_painter_rect)
            p:begin_path()
            if band_is_horizontal then
                p:line(value_marker, band.y, value_marker, band.y + band.height)
            else
                p:line(band.x, value_marker, band.x + band.width, value_marker)
            end
            p:stroke(colorpicker_style.colorpicker_marker_border, {width = 3})
            p:stroke(colorpicker_style.colorpicker_marker_fill, {width = 1})
            p:restore()
            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke(colorpicker_style.colorpicker_outline, {width = 1})
        end

        local marker_x = center_x + math.cos(hue * 2 * math.pi) * saturation * radius
        local marker_y = center_y + math.sin(hue * 2 * math.pi) * saturation * radius
        p:save()
        p:clip(painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke(colorpicker_style.colorpicker_marker_border, {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke(colorpicker_style.colorpicker_marker_fill, {width = 1})
        p:restore()

        p:begin_path()
        p:circle(painter_rect)
        p:stroke(control.is_enabled == false and colorpicker_style.colorpicker_disabled_outline or
            colorpicker_style.colorpicker_outline, {width = 1})
    end,

    ---Draws a ListBox with the specified parameters.
    ---@param control ListBox The control table.
    draw_listbox = function(control)
        local data = ugui.internal.control_data[control.uid]
        ugui.standard_styler.draw_list(control, data.render_rect)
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
