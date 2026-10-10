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
---@field font_name string? The font name to use for the text. If nil, the default is assumed.
---@field font_size number? The font size to use for the text. If nil, the default is assumed.
---@field wrap boolean? Whether the text wraps at the rectangle's edges. If nil, false is assumed.
---@field fit boolean? Whether the rich text is scaled down to fit the rectangle. If nil, false is assumed.
---@field clip boolean? Whether the text is clipped to the rectangle. If nil, false is assumed.
---@field text_antialiased boolean? Whether the text is anti-aliased. If nil, true is assumed.

--- The standard style implementation, which is responsible for drawing controls.
ugui.standard_styler = {

    --- The fallback text color for controls without an inherited or explicit text color.
    text_color = '#000000',

    --- The styler parameters, which determine how controls are drawn.
    params = {

        --- The font name.
        font_name = 'MS Shell Dlg 2',

        --- The monospace variant font name.
        monospace_font_name = 'Consolas',

        --- The color filter used for rendering controls. Only applies to cached control rendering.
        color_filter = ugui.color_source_to_rgba8('#FFFFFFFF'),

        --- The font size.
        font_size = 12,

        --- The icon size.
        icon_size = 12,

        button = {
            back = {
                [1] = ugui.color_source_to_rgba8('#E1E1E1'),
                [2] = ugui.color_source_to_rgba8('#E5F1FB'),
                [3] = ugui.color_source_to_rgba8('#CCE4F7'),
                [0] = ugui.color_source_to_rgba8('#CCCCCC'),
            },
            border = {
                [1] = ugui.color_source_to_rgba8('#ADADAD'),
                [2] = ugui.color_source_to_rgba8('#0078D7'),
                [3] = ugui.color_source_to_rgba8('#005499'),
                [0] = ugui.color_source_to_rgba8('#BFBFBF'),
            },
            text = {
                [1] = ugui.color_source_to_rgba8('#000000'),
                [2] = ugui.color_source_to_rgba8('#000000'),
                [3] = ugui.color_source_to_rgba8('#000000'),
                [0] = ugui.color_source_to_rgba8('#A0A0A0'),
            },
        },
        textbox = {
            padding = {x = 2, y = 0},
            back = {
                [1] = ugui.color_source_to_rgba8('#FFFFFF'),
                [2] = ugui.color_source_to_rgba8('#FFFFFF'),
                [3] = ugui.color_source_to_rgba8('#FFFFFF'),
                [0] = ugui.color_source_to_rgba8('#FFFFFF'),
            },
            border = {
                [1] = ugui.color_source_to_rgba8('#7A7A7A'),
                [2] = ugui.color_source_to_rgba8('#171717'),
                [3] = ugui.color_source_to_rgba8('#0078D7'),
                [0] = ugui.color_source_to_rgba8('#CCCCCC'),
            },
            text = {
                [1] = ugui.color_source_to_rgba8('#000000'),
                [2] = ugui.color_source_to_rgba8('#000000'),
                [3] = ugui.color_source_to_rgba8('#000000'),
                [0] = ugui.color_source_to_rgba8('#A0A0A0'),
            },
            selection = ugui.color_source_to_rgba8('#0078D7'),
        },
        listbox = {
            back = {
                [1] = ugui.color_source_to_rgba8('#FFFFFF'),
                [2] = ugui.color_source_to_rgba8('#FFFFFF'),
                [3] = ugui.color_source_to_rgba8('#FFFFFF'),
                [0] = ugui.color_source_to_rgba8('#FFFFFF'),
            },
            border = {
                [1] = ugui.color_source_to_rgba8('#7A7A7A'),
                [2] = ugui.color_source_to_rgba8('#7A7A7A'),
                [3] = ugui.color_source_to_rgba8('#7A7A7A'),
                [0] = ugui.color_source_to_rgba8('#7A7A7A'),
            },
        },
        listbox_item = {
            height = 15,
            back = {
                [1] = ugui.color_source_to_rgba8('#FFFFFF'),
                [2] = ugui.color_source_to_rgba8('#FFFFFF'),
                [3] = ugui.color_source_to_rgba8('#0078D7'),
                [0] = ugui.color_source_to_rgba8('#FFFFFF'),
            },
            text = {
                [1] = ugui.color_source_to_rgba8('#000000'),
                [2] = ugui.color_source_to_rgba8('#000000'),
                [3] = ugui.color_source_to_rgba8('#FFFFFF'),
                [0] = ugui.color_source_to_rgba8('#A0A0A0'),
            },
        },
        menu = {
            overlap_size = 3,
            back = {
                [1] = ugui.color_source_to_rgba8('#F2F2F2'),
                [2] = ugui.color_source_to_rgba8('#F2F2F2'),
                [3] = ugui.color_source_to_rgba8('#F2F2F2'),
                [0] = ugui.color_source_to_rgba8('#F2F2F2'),
            },
            border = {
                [1] = ugui.color_source_to_rgba8('#CCCCCC'),
                [2] = ugui.color_source_to_rgba8('#CCCCCC'),
                [3] = ugui.color_source_to_rgba8('#CCCCCC'),
                [0] = ugui.color_source_to_rgba8('#CCCCCC'),
            },
        },
        menu_item = {
            height = 22,
            left_padding = 32,
            right_padding = 32,
            back = {
                [1] = ugui.color_source_to_rgba8('#00000000'),
                [2] = ugui.color_source_to_rgba8('#91C9F7'),
                [3] = ugui.color_source_to_rgba8('#91C9F7'),
                [0] = ugui.color_source_to_rgba8('#00000000'),
            },
            border = {
                [1] = ugui.color_source_to_rgba8('#CCCCCC'),
                [2] = ugui.color_source_to_rgba8('#CCCCCC'),
                [3] = ugui.color_source_to_rgba8('#CCCCCC'),
                [0] = ugui.color_source_to_rgba8('#CCCCCC'),
            },
            text = {
                [1] = ugui.color_source_to_rgba8('#000000'),
                [2] = ugui.color_source_to_rgba8('#000000'),
                [3] = ugui.color_source_to_rgba8('#000000'),
                [0] = ugui.color_source_to_rgba8('#6D6D6D'),
            },
        },
        joystick = {
            tip_size = 8,
            back = {
                [1] = ugui.color_source_to_rgba8('#FFFFFF'),
                [2] = ugui.color_source_to_rgba8('#FFFFFF'),
                [3] = ugui.color_source_to_rgba8('#FFFFFF'),
                [0] = ugui.color_source_to_rgba8('#FFFFFF'),
            },
            outline = {
                [1] = ugui.color_source_to_rgba8('#000000'),
                [2] = ugui.color_source_to_rgba8('#000000'),
                [3] = ugui.color_source_to_rgba8('#000000'),
                [0] = ugui.color_source_to_rgba8('#000000'),
            },
            tip = {
                [1] = ugui.color_source_to_rgba8('#FF0000'),
                [2] = ugui.color_source_to_rgba8('#FF0000'),
                [3] = ugui.color_source_to_rgba8('#FF0000'),
                [0] = ugui.color_source_to_rgba8('#FF8080'),
            },
            line = {
                [1] = ugui.color_source_to_rgba8('#0000FF'),
                [2] = ugui.color_source_to_rgba8('#0000FF'),
                [3] = ugui.color_source_to_rgba8('#0000FF'),
                [0] = ugui.color_source_to_rgba8('#8080FF'),
            },
            inner_mag = {
                [1] = ugui.color_source_to_rgba8('#FF000022'),
                [2] = ugui.color_source_to_rgba8('#FF000022'),
                [3] = ugui.color_source_to_rgba8('#FF000022'),
                [0] = ugui.color_source_to_rgba8('#00000000'),
            },
            outer_mag = {
                [1] = ugui.color_source_to_rgba8('#FF0000'),
                [2] = ugui.color_source_to_rgba8('#FF0000'),
                [3] = ugui.color_source_to_rgba8('#FF0000'),
                [0] = ugui.color_source_to_rgba8('#FF8080'),
            },
            mag_thicknesses = {
                [1] = 2,
                [2] = 2,
                [3] = 2,
                [0] = 2,
            },
        },
        scrollbar = {
            thickness = 17,
            back = {
                [1] = ugui.color_source_to_rgba8('#F0F0F0'),
                [2] = ugui.color_source_to_rgba8('#F0F0F0'),
                [3] = ugui.color_source_to_rgba8('#F0F0F0'),
                [0] = ugui.color_source_to_rgba8('#F0F0F0'),
            },
            thumb = {
                [1] = ugui.color_source_to_rgba8('#CDCDCD'),
                [2] = ugui.color_source_to_rgba8('#A6A6A6'),
                [3] = ugui.color_source_to_rgba8('#606060'),
                [0] = ugui.color_source_to_rgba8('#C0C0C0'),
            },
        },
        trackbar = {
            track_thickness = 2,
            bar_width = 6,
            bar_height = 16,
            back = {
                [1] = ugui.color_source_to_rgba8('#E7EAEA'),
                [2] = ugui.color_source_to_rgba8('#E7EAEA'),
                [3] = ugui.color_source_to_rgba8('#E7EAEA'),
                [0] = ugui.color_source_to_rgba8('#E7EAEA'),
            },
            border = {
                [1] = ugui.color_source_to_rgba8('#D6D6D6'),
                [2] = ugui.color_source_to_rgba8('#D6D6D6'),
                [3] = ugui.color_source_to_rgba8('#D6D6D6'),
                [0] = ugui.color_source_to_rgba8('#D6D6D6'),
            },
            thumb = {
                [1] = ugui.color_source_to_rgba8('#007AD9'),
                [2] = ugui.color_source_to_rgba8('#171717'),
                [3] = ugui.color_source_to_rgba8('#CCCCCC'),
                [0] = ugui.color_source_to_rgba8('#CCCCCC'),
            },
        },
        tooltip = {
            delay = 0.2,
            padding = 4,
        },
        spinner = {
            button_size = 15,
        },
        tabcontrol = {
            rail_size = 17,
            draw_frame = true,
            gap_x = 0,
            gap_y = 0,
        },
        numberbox = {
            font_scale = 1.5,
            selection = ugui.color_source_to_rgba8('#0078D7'),
        },
    },

    ---Draws an icon with the specified parameters.
    ---@param rectangle UguiRect The icon's bounds.
    ---@param color UguiColorSource? The icon's fill color.
    ---@param key string The icon's identifier.
    draw_icon = function(rectangle, color, key)
        if not color then
            ugui.internal.painter:begin_path()
            ugui.internal.painter:rect(ugui.internal.rect_to_painter_rect(rectangle))
            ugui.internal.painter:fill({r = 1, g = 0, b = 0, a = 1})
            return
        end

        local p = ugui.internal.painter
        local painter_color = ugui.internal.color_source_to_painter_color(color)
        local center_x = rectangle.x + rectangle.width / 2
        local center_y = rectangle.y + rectangle.height / 2
        local arrow_extent = math.min(rectangle.width, rectangle.height) * 0.27
        local half_width = arrow_extent
        local half_height = arrow_extent
        local point_extent = arrow_extent * 0.75
        local icon_extent = math.min(rectangle.width, rectangle.height)
        local icon_line_width = math.max(1, icon_extent * 0.1)

        local function stroke_lines(lines)
            p:begin_path()
            for i = 1, #lines do
                local line = lines[i]
                p:line(line[1], line[2], line[3], line[4])
            end
            p:stroke(painter_color, {width = icon_line_width})
        end

        local function draw_diagonal_arrow(direction_x, direction_y)
            local direction_length = math.sqrt(2)
            local unit_x = direction_x / direction_length
            local unit_y = direction_y / direction_length
            local tip_distance = icon_extent * 0.36
            local head_length = icon_extent * 0.28
            local head_half_width = head_length
            local tip_x = center_x + unit_x * tip_distance
            local tip_y = center_y + unit_y * tip_distance
            local base_x = tip_x - unit_x * head_length
            local base_y = tip_y - unit_y * head_length
            local perpendicular_x = -unit_y
            local perpendicular_y = unit_x

            local corner_1_x = base_x + perpendicular_x * head_half_width
            local corner_1_y = base_y + perpendicular_y * head_half_width
            local corner_2_x = base_x - perpendicular_x * head_half_width
            local corner_2_y = base_y - perpendicular_y * head_half_width
            local min_x = math.min(tip_x, corner_1_x, corner_2_x)
            local max_x = math.max(tip_x, corner_1_x, corner_2_x)
            local min_y = math.min(tip_y, corner_1_y, corner_2_y)
            local max_y = math.max(tip_y, corner_1_y, corner_2_y)
            local shift_x = center_x - (min_x + max_x) / 2
            local shift_y = center_y - (min_y + max_y) / 2

            p:begin_path()
            p:move_to(tip_x + shift_x, tip_y + shift_y)
            p:line_to(corner_1_x + shift_x, corner_1_y + shift_y)
            p:line_to(corner_2_x + shift_x, corner_2_y + shift_y)
            p:close_path()
            p:fill(painter_color)
        end

        if key == 'arrow_left' then
            p:begin_path()
            p:move_to(center_x - point_extent, center_y)
            p:line_to(center_x + point_extent, center_y - half_height)
            p:line_to(center_x + point_extent, center_y + half_height)
            p:close_path()
            p:fill(painter_color)
        elseif key == 'arrow_right' then
            p:begin_path()
            p:move_to(center_x + point_extent, center_y)
            p:line_to(center_x - point_extent, center_y - half_height)
            p:line_to(center_x - point_extent, center_y + half_height)
            p:close_path()
            p:fill(painter_color)
        elseif key == 'arrow_up' then
            p:begin_path()
            p:move_to(center_x, center_y - point_extent)
            p:line_to(center_x + half_width, center_y + point_extent)
            p:line_to(center_x - half_width, center_y + point_extent)
            p:close_path()
            p:fill(painter_color)
        elseif key == 'arrow_down' then
            p:begin_path()
            p:move_to(center_x, center_y + point_extent)
            p:line_to(center_x + half_width, center_y - point_extent)
            p:line_to(center_x - half_width, center_y - point_extent)
            p:close_path()
            p:fill(painter_color)
        elseif key == 'checkmark' then
            local check_extent = math.min(rectangle.width, rectangle.height) * 0.4
            p:begin_path()
            p:move_to(center_x - check_extent, center_y - check_extent * 0.05)
            p:line_to(center_x - check_extent * 0.25, center_y + check_extent * 0.65)
            p:line_to(center_x + check_extent, center_y - check_extent * 0.65)
            p:stroke(painter_color, {width = math.max(1, check_extent * 0.18)})
        elseif key == 'hgrip' or key == 'vgrip' then
            local grip_extent = icon_extent * 0.3
            local grip_spacing = icon_extent * 0.18
            local lines = {}
            for i = -1, 1 do
                local offset = i * grip_spacing
                if key == 'hgrip' then
                    lines[#lines + 1] = {
                        center_x + offset, center_y - grip_extent,
                        center_x + offset, center_y + grip_extent,
                    }
                else
                    lines[#lines + 1] = {
                        center_x - grip_extent, center_y + offset,
                        center_x + grip_extent, center_y + offset,
                    }
                end
            end
            stroke_lines(lines)
        elseif key == 'diagonal_grip_top_left' then
            draw_diagonal_arrow(-1, -1)
        elseif key == 'diagonal_grip_top_right' then
            draw_diagonal_arrow(1, -1)
        elseif key == 'diagonal_grip_bottom_left' then
            draw_diagonal_arrow(-1, 1)
        elseif key == 'diagonal_grip_bottom_right' then
            draw_diagonal_arrow(1, 1)
        elseif key == 'minimize' then
            local extent = icon_extent * 0.32
            stroke_lines({{center_x - extent, center_y, center_x + extent, center_y}})
        elseif key == 'maximize' then
            local size = icon_extent * 0.62
            p:begin_path()
            p:rect({x = center_x - size / 2, y = center_y - size / 2, w = size, h = size})
            p:stroke(painter_color, {width = icon_line_width})
        elseif key == 'close' then
            local extent = icon_extent * 0.3
            stroke_lines({
                {center_x - extent, center_y - extent, center_x + extent, center_y + extent},
                {center_x + extent, center_y - extent, center_x - extent, center_y + extent},
            })
        else
            -- Unknown icon, probably a good idea to nag the user
            p:begin_path()
            p:rect(ugui.internal.rect_to_painter_rect(rectangle))
            p:fill(ugui.internal.color_source_to_painter_color('#FF0000'))
        end
    end,

    ---Computes the segment data of rich text.
    ---@param text RichText The rich text.
    ---@param plaintext boolean? Whether the text is drawn without rich formatting. If nil, false is assumed.
    ---@param font_name string The font name to use for the text.
    ---@param font_size number The font size to use for the text.
    ---@return { segment_data: { segment: RichTextSegment, rectangle: UguiRect }[], size: UguiVector2  } # The computed rich text segment data.
    compute_rich_text = function(text, plaintext, font_name, font_size)
        if not text then
            return {segment_data = {}, size = {x = 0, y = 0}}
        end
        if text:find('[', 1, true) == nil then plaintext = true end

        if plaintext then
            local size = painter.measure_text(text, {family = font_name, size = font_size})
            return {
                segment_data = {
                    segment = {
                        type = 'text',
                        value = text,
                    },
                    rectangle = {
                        x = 0,
                        y = 0,
                        width = size.w,
                        height = size.h,
                    },
                },
                size = {
                    x = size.w,
                    y = size.h,
                },
            }
        end

        local segment_data = {}
        local icon_size = ugui.standard_styler.params.icon_size
        local x = 0
        local max_height = 0

        local segments = ugui.internal.parse_rich_text(text)

        -- 1. Compute untranslated (relative to {0,0}) and horizontally stacked rectangles for all segments.
        for i = 1, #segments do
            local segment = segments[i]
            local width
            local height

            if segment.type == 'icon' then
                width = icon_size
                height = icon_size
            elseif segment.type == 'text' then
                local size = painter.measure_text(segment.value, {family = font_name, size = font_size})
                width = size.w
                height = size.h
            else
                error(string.format("Unknown segment type '%s' encountered in measure_rich_text.", segment.type))
            end

            segment_data[#segment_data + 1] = {
                segment = segment,
                rectangle = {
                    x = x,
                    y = 0,
                    width = width,
                    height = height,
                },
            }
            x = x + width
            if height > max_height then
                max_height = height
            end
        end

        -- 2. Normalize all segments to the same max height.
        for i = 1, #segment_data do
            segment_data[i].rectangle.height = max_height
        end

        local total_width = x

        return {
            segment_data = segment_data,
            size = {
                x = total_width,
                y = max_height,
            },
        }
    end,

    ---Draws rich text with the specified parameters.
    ---@param params UguiDrawRichTextParams
    draw_rich_text = function(params)
        local rectangle = params.rectangle
        local align_x = params.align_x
        local align_y = params.align_y
        local text = params.text
        local color = params.color
        local plaintext = params.plaintext
        local font_name = params.font_name
        local font_size = params.font_size
        local wrap = params.wrap
        local fit = params.fit
        local clip = params.clip
        local text_antialiased = params.text_antialiased ~= false

        align_x = align_x or ugui.alignment.center
        align_y = align_y or ugui.alignment.center
        font_name = font_name or ugui.standard_styler.params.font_name
        font_size = font_size or ugui.standard_styler.params.font_size

        local clip_painter
        if clip then
            clip_painter = ugui.internal.painter
            clip_painter:save()
            clip_painter:clip(ugui.internal.rect_to_painter_rect(rectangle))
        end

        -- Plain text does not need rich-text parsing, whether forced or inferred from the content.
        if plaintext or text:find('[', 1, true) == nil then
            local p = ugui.internal.painter
            p:begin_path()
            p:text(text, ugui.internal.rect_to_painter_rect(rectangle), {
                family = font_name,
                size = font_size,
                weight = 400,
                slant = 'normal',
                fit = fit or false,
                wrap = wrap and 'word' or 'none',
                align_x = align_x == ugui.alignment.center and 'center' or
                    align_x == ugui.alignment['end'] and 'right' or
                    align_x == ugui.alignment.stretch and 'justify' or 'left',
                align_y = align_y == ugui.alignment.center and 'center' or
                    align_y == ugui.alignment['end'] and 'bottom' or 'top',
                antialiased = text_antialiased,
                overflow = 'visible',
                clip = false,
            })
            p:fill(ugui.internal.color_source_to_painter_color(color))
            if clip_painter then
                clip_painter:restore()
            end
            return
        end

        -- 1. Compute rich text segment data
        local computed = ugui.standard_styler.compute_rich_text(text, plaintext, font_name, font_size)
        local segment_data = computed.segment_data
        local total_width = computed.size.x

        if fit and total_width > 0 and computed.size.y > 0 then
            local scale = math.min(1, rectangle.width / total_width, rectangle.height / computed.size.y)
            if scale < 1 then
                font_size = font_size * scale
                total_width = total_width * scale
                for i = 1, #segment_data do
                    local data = segment_data[i]
                    data.rectangle.x = data.rectangle.x * scale
                    data.rectangle.width = data.rectangle.width * scale
                    data.rectangle.height = data.rectangle.height * scale
                end
            end
        end

        -- 2. Translate all segments to match the specified alignments
        if align_x == ugui.alignment.start then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.x = data.rectangle.x + rectangle.x
            end
        elseif align_x == ugui.alignment.center then
            local x_offset = rectangle.x + (rectangle.width - total_width) / 2
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.x = data.rectangle.x + x_offset
            end
        elseif align_x == ugui.alignment['end'] then
            local x_offset = rectangle.x + rectangle.width - total_width
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.x = data.rectangle.x + x_offset
            end
        end

        if align_y == ugui.alignment.start then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.y = data.rectangle.y + rectangle.y
            end
        elseif align_y == ugui.alignment.center then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.y = data.rectangle.y + rectangle.y + rectangle.height / 2 - data.rectangle.height / 2
            end
        elseif align_y == ugui.alignment['end'] then
            for i = 1, #segment_data do
                local data = segment_data[i]
                data.rectangle.y = data.rectangle.y + rectangle.y + rectangle.height - data.rectangle.height
            end
        end

        -- 3. Draw the segments
        for i = 1, #segment_data do
            local data = segment_data[i]
            if data.segment.type == 'icon' then
                ugui.standard_styler.draw_icon(data.rectangle, data.segment.color or color,
                    data.segment.value)
            end
            if data.segment.type == 'text' then
                local p = ugui.internal.painter
                p:begin_path()
                p:text(data.segment.value, {
                    x = data.rectangle.x,
                    y = data.rectangle.y - 1,
                    w = data.rectangle.width + 1,
                    h = data.rectangle.height + 1,
                }, {
                    family = font_name,
                    size = font_size,
                    weight = 400,
                    slant = 'normal',
                    align_x = 'left',
                    align_y = 'top',
                    antialiased = text_antialiased,
                    overflow = 'clip',
                    clip = true,
                })
                p:fill(ugui.internal.color_source_to_painter_color(color))
            end
        end
        if clip_painter then
            clip_painter:restore()
        end
    end,

    ---Draws a raised frame with the specified parameters.
    ---@param control UguiControl The control table.
    ---@param visual_state VisualState The control's visual state.
    draw_raised_frame = function(control, visual_state)
        local rectangle = control._render_rect
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.button.border[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.button.back[visual_state]))
    end,

    ---Draws an edit frame with the specified parameters.
    ---@param control UguiControl The control table.
    ---@param visual_state VisualState The control's visual state.
    draw_edit_frame = function(control, rectangle, visual_state)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.textbox.border[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.textbox.back[visual_state]))
    end,

    ---Draws a list frame with the specified parameters.
    ---@param rectangle UguiRect The control bounds.
    ---@param visual_state VisualState The control's visual state.
    draw_list_frame = function(rectangle, visual_state)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.listbox.border[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.listbox.back[visual_state]))
    end,

    ---Draws a scrollbar with the specified parameters.
    ---@param control ScrollBar
    ---@param thumb_rectangle UguiRect The scrollbar thumb's bounds.
    draw_scrollbar = function(control, thumb_rectangle)
        local visual_state = ugui.get_visual_state(control)
        local rectangle = control._render_rect
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.scrollbar.back[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(thumb_rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.scrollbar.thumb[visual_state]))
    end,

    ---Draws a list item with the specified parameters.
    ---@param control UguiControl The associated list control.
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
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.listbox_item.back[visual_state]))

        local rect = {
            x = rectangle.x + 2,
            y = rectangle.y,
            width = rectangle.width - 4,
            height = rectangle.height,
        }
        ugui.standard_styler.draw_rich_text({
            rectangle = rect,
            align_x = ugui.alignment.start,
            text = item,
            color = control.text_color or ugui.standard_styler.params.listbox_item.text[visual_state],
            plaintext = control.plaintext,
            text_antialiased = control.text_antialiased,
            wrap = false,
        })
    end,

    ---Draws a list with the specified parameters.
    ---@param control ListBox The control table.
    ---@param rectangle UguiRect The list item's bounds.
    draw_list = function(control, rectangle)
        local visual_state = ugui.get_visual_state(control)
        local data = ugui.internal.control_data[control.uid]

        ugui.standard_styler.draw_list_frame(rectangle, visual_state)

        local content_bounds = ugui.standard_styler.get_desired_listbox_content_bounds(control)
        -- item y position:
        -- y = (20 * (i - 1)) - (scroll_y * ((20 * #control.items) - rectangle.height))
        local scroll_x = data.scroll_x and data.scroll_x or 0
        local scroll_y = data.scroll_y and data.scroll_y or 0

        local index_begin = (scroll_y *
                (content_bounds.height - rectangle.height)) /
            ugui.standard_styler.params.listbox_item.height

        local index_end = (rectangle.height + (scroll_y *
                (content_bounds.height - rectangle.height))) /
            ugui.standard_styler.params.listbox_item.height

        index_begin = ugui.internal.clamp(math.floor(index_begin), 1, #control.items)
        index_end = ugui.internal.clamp(math.ceil(index_end), 1, #control.items)

        local x_offset = math.max((content_bounds.width - rectangle.width) * scroll_x, 0)

        local p = ugui.internal.painter
        p:save()
        p:clip(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))

        for i = index_begin, index_end, 1 do
            local y_offset = (ugui.standard_styler.params.listbox_item.height * (i - 1)) -
                (scroll_y * (content_bounds.height - rectangle.height))

            local item_visual_state = ugui.visual_states.normal
            if not ugui.internal.is_control_enabled(control) then
                item_visual_state = ugui.visual_states.disabled
            end

            if data.selected_index == i and ugui.internal.is_control_enabled(control) then
                item_visual_state = ugui.visual_states.active
            end

            ugui.standard_styler.draw_list_item(control, control.items[i], {
                x = rectangle.x - x_offset,
                y = rectangle.y + y_offset,
                width = math.max(content_bounds.width, rectangle.width),
                height = ugui.standard_styler.params.listbox_item.height,
            }, item_visual_state)
        end

        p:restore()
    end,

    ---Draws a menu frame with the specified parameters.
    ---@param rectangle UguiRect The control's bounds.
    ---@param visual_state VisualState The control's visual state.
    draw_menu_frame = function(rectangle, visual_state)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.menu.border[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.menu.back[visual_state]))
    end,

    ---Draws a menu item with the specified parameters.
    ---@param item MenuItem The menu item.
    ---@param rectangle UguiRect The control's bounds.
    ---@param visual_state VisualState The control's visual state.
    ---@param text_antialiased boolean? Whether the text is anti-aliased. If nil, true is assumed.
    draw_menu_item = function(item, rectangle, visual_state, text_antialiased)
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.menu_item.back[visual_state]))
        local text_color = ugui.standard_styler.params.menu_item.text[visual_state]
        p:save()
        p:clip(ugui.internal.rect_to_painter_rect(rectangle))

        if item.checked then
            local icon_rect = ugui.internal.inflate_rect({
                x = rectangle.x + (ugui.standard_styler.params.menu_item.left_padding - rectangle.height) * 0.5,
                y = rectangle.y,
                width = rectangle.height,
                height = rectangle.height,
            }, -3)
            ugui.standard_styler.draw_icon(icon_rect, text_color, 'checkmark')
        end

        if item.items then
            local icon_rect = ugui.internal.inflate_rect({
                x = rectangle.x + rectangle.width - (ugui.standard_styler.params.menu_item.right_padding),
                y = rectangle.y,
                width = ugui.standard_styler.params.menu_item.right_padding,
                height = rectangle.height,
            }, -3)
            ugui.standard_styler.draw_icon(icon_rect, text_color, 'arrow_right')
        end

        local text_rect = {
            x = rectangle.x + ugui.standard_styler.params.menu_item.left_padding,
            y = rectangle.y,
            width = 9999999,
            height = rectangle.height,
        }

        p:begin_path()
        p:text(item.text, ugui.internal.rect_to_painter_rect(text_rect), {
            family = ugui.standard_styler.params.font_name,
            size = ugui.standard_styler.params.font_size,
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
        ugui.standard_styler.draw_menu_frame(rectangle, visual_state)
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
                height = ugui.standard_styler.params.menu_item.height,
            }, -1)

            local visual_state = ugui.visual_states.normal
            if hovered_index == i then
                visual_state = ugui.visual_states.hovered
            end
            if item.enabled == false then
                visual_state = ugui.visual_states.disabled
            end
            ugui.standard_styler.draw_menu_item(item, rectangle, visual_state, control.text_antialiased)

            y = y + ugui.standard_styler.params.menu_item.height
        end
    end,

    ---Draws a tooltip with the specified parameters.
    ---@param control UguiControl The tooltip's parent control.
    ---@param position UguiVector2 The tooltip's position.
    draw_tooltip = function(control, position)
        local text = control.tooltip
        if not text then
            return
        end
        local font_name = ugui.standard_styler.params.font_name
        local font_size = ugui.standard_styler.params.font_size
        local lines = {}
        local width = 0
        local height = 0
        local icon_size = ugui.standard_styler.params.icon_size
        text = text:gsub('\r\n?', '\n')
        for line in (text .. '\n'):gmatch('(.-)\n') do
            local size = ugui.standard_styler.compute_rich_text(line, control.plaintext, font_name, font_size).size
            local line_height = math.max(icon_size, size.y)
            lines[#lines + 1] = {text = line, height = line_height}
            width = math.max(width, size.x)
            height = height + line_height
        end

        local rectangle = {
            x = position.x,
            y = position.y,
            width = width,
            height = math.max(height, ugui.standard_styler.params.menu_item.height),
        }
        local window_size = ugui.internal.environment.window_size or {x = math.maxinteger, y = math.maxinteger}
        local vertical_offset = ugui.standard_styler.params.menu_item.height
        rectangle.y = position.y + vertical_offset
        if rectangle.y + rectangle.height > window_size.y then
            rectangle.y = position.y - vertical_offset - rectangle.height
        end
        if rectangle.y + rectangle.height > window_size.y then
            rectangle.y = window_size.y - rectangle.height
        end

        if rectangle.x + rectangle.width > window_size.x then
            rectangle.x = rectangle.x - (rectangle.x + rectangle.width - window_size.x)
        end
        rectangle.x = math.max(rectangle.x, 0)
        rectangle.y = math.max(rectangle.y, 0)

        local fit = false

        if rectangle.width >= ugui.internal.environment.window_size.x then
            fit = true
            rectangle.x = 0
            rectangle.width = ugui.internal.environment.window_size.x
        end

        if rectangle.height >= ugui.internal.environment.window_size.y then
            fit = true
            rectangle.y = 0
            rectangle.height = ugui.internal.environment.window_size.y
        end

        local menu_frame_rect = fit and rectangle or {
            x = rectangle.x - ugui.standard_styler.params.tooltip.padding,
            y = rectangle.y,
            width = rectangle.width + ugui.standard_styler.params.tooltip.padding * 2,
            height = rectangle.height,
        }
        ugui.standard_styler.draw_menu_frame(menu_frame_rect, ugui.visual_states.normal)

        if not fit then
            rectangle.width = 99999
        end

        local y = rectangle.y + math.max(0, (rectangle.height - height) / 2)
        for i = 1, #lines do
            local line = lines[i]
            ugui.standard_styler.draw_rich_text({
                rectangle = {x = rectangle.x, y = y, width = rectangle.width, height = line.height},
                align_x = ugui.alignment.start,
                align_y = ugui.alignment.center,
                text = line.text,
                color = ugui.standard_styler.params.menu_item.text[ugui.visual_states.normal],
                plaintext = control.plaintext,
                text_antialiased = control.text_antialiased,
            })
            y = y + line.height
        end
    end,

    ---Draws a TextBox with the specified parameters.
    ---@param control TextBox The control table.
    ---@param visual_state VisualState The visual state.
    draw_textbox = function(control, visual_state)
        local data = ugui.internal.control_data[control.uid]
        local rectangle = control._render_rect
        local text<const> = data.text
        local scroll_offset = data.scroll_offset
        local scrolled_text<const> = scroll_offset == 1 and text or text:sub(scroll_offset)

        local keyboard_captured = ugui.internal.keyboard_captured_control == control.uid

        local p = ugui.internal.painter
        p:save()

        local should_visualize_selection =
            ugui.internal.is_control_enabled(control)
            and data.selection_start ~= data.selection_end
            and keyboard_captured

        local padding_x = ugui.standard_styler.params.textbox.padding.x
        local text_x = rectangle.x + padding_x
        local available_width = math.max(0, rectangle.width - padding_x * 2)
        p:clip(ugui.internal.rect_to_painter_rect({
            x = text_x,
            y = rectangle.y,
            width = available_width,
            height = rectangle.height,
        }))
        local text_style = {
            family = ugui.standard_styler.params.font_name,
            size = ugui.standard_styler.params.font_size,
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
            antialiased = control.text_antialiased ~= false,
            overflow = 'visible',
            clip = false,
        }
        local text_color = ugui.standard_styler.params.textbox.text[visual_state]
        local should_draw_caret = visual_state == ugui.visual_states.active and not should_visualize_selection
            and math.floor((os.clock() - (data.caret_blink_start or 0)) * 2) % 2 == 0
        local caret_x
        local selection_start_x
        local selection_width
        local caret_height<const> = ugui.standard_styler.params.font_size * 1.5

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
            p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.textbox.selection))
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
            p:stroke(ugui.internal.color_source_to_painter_color({r = 0, g = 0, b = 0}), {width = 1})
        end

        p:restore()
    end,

    ---Draws a Joystick with the specified parameters.
    ---@param control Joystick The control table.
    ---@param visual_state VisualState The visual state.
    draw_joystick = function(control, visual_state)
        local rectangle = control._render_rect
        local x = control.position and control.position.x or 0
        local y = control.position and control.position.y or 0
        local mag = control.mag or 0

        local position = {
            x = ugui.internal.remap(ugui.internal.clamp(x, -128, 128), -128, 128,
                rectangle.x, rectangle.x + rectangle.width),
            y = ugui.internal.remap(ugui.internal.clamp(y, -128, 128), -128, 128,
                rectangle.y, rectangle.y + rectangle.height),
            r = ugui.internal.remap(ugui.internal.clamp(mag, 0, 128), 0, 128, 0,
                math.min(rectangle.width, rectangle.height)),
        }

        local back_color = ugui.standard_styler.params.joystick.back[visual_state]
        local outline_color = ugui.standard_styler.params.joystick.outline[visual_state]
        local tip_color = ugui.standard_styler.params.joystick.tip[visual_state]
        local line_color = ugui.standard_styler.params.joystick.line[visual_state]
        local inner_mag_color = ugui.standard_styler.params.joystick.inner_mag[visual_state]
        local outer_mag_color = ugui.standard_styler.params.joystick.outer_mag[visual_state]
        local mag_thickness = ugui.standard_styler.params.joystick.mag_thicknesses[visual_state]
        local p = ugui.internal.painter
        local inner_rect = ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1))

        p:begin_path()
        p:circle(inner_rect)
        p:fill(ugui.internal.color_source_to_painter_color(back_color))
        p:begin_path()
        p:circle(inner_rect)
        p:stroke(ugui.internal.color_source_to_painter_color(outline_color), {width = 1})

        local center_x = rectangle.x + rectangle.width / 2
        local center_y = rectangle.y + rectangle.height / 2
        local guide_radius = math.max(0, math.min(rectangle.width, rectangle.height) / 2 - 1)
        p:begin_path()
        p:line(center_x, center_y - guide_radius, center_x, center_y + guide_radius)
        p:stroke(ugui.internal.color_source_to_painter_color(outline_color), {width = 1})
        p:begin_path()
        p:line(center_x - guide_radius, center_y, center_x + guide_radius, center_y)
        p:stroke(ugui.internal.color_source_to_painter_color(outline_color), {width = 1})

        local r = position.r - mag_thickness
        if r > 0 then
            p:begin_path()
            p:circle({
                x = center_x - r / 2,
                y = center_y - r / 2,
                w = r,
                h = r,
            })
            p:fill(ugui.internal.color_source_to_painter_color(inner_mag_color))
            r = position.r

            p:begin_path()
            p:circle({
                x = center_x - r / 2,
                y = center_y - r / 2,
                w = r,
                h = r,
            })
            p:stroke(ugui.internal.color_source_to_painter_color(outer_mag_color), {width = mag_thickness})
        end

        p:begin_path()
        p:line(center_x, center_y, position.x, position.y)
        p:stroke(ugui.internal.color_source_to_painter_color(line_color), {width = 3})

        local tip_size = ugui.standard_styler.params.joystick.tip_size
        p:begin_path()
        p:circle({
            x = position.x - tip_size / 2,
            y = position.y - tip_size / 2,
            w = tip_size,
            h = tip_size,
        })
        p:fill(ugui.internal.color_source_to_painter_color(tip_color))
    end,
    draw_track = function(control, visual_state, is_horizontal)
        local rectangle = control._render_rect
        local track_rectangle = {}
        if not is_horizontal then
            track_rectangle = {
                x = rectangle.x + rectangle.width / 2 -
                    ugui.standard_styler.params.trackbar.track_thickness / 2,
                y = rectangle.y,
                width = ugui.standard_styler.params.trackbar.track_thickness,
                height = rectangle.height,
            }
        else
            track_rectangle = {
                x = rectangle.x,
                y = rectangle.y + rectangle.height / 2 -
                    ugui.standard_styler.params.trackbar.track_thickness / 2,
                width = rectangle.width,
                height = ugui.standard_styler.params.trackbar.track_thickness,
            }
        end

        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(track_rectangle, 1)))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.trackbar.border[visual_state]))
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(track_rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.trackbar.back[visual_state]))
    end,

    ---Draws a Trackbar's thumb with the specified parameters.
    ---@param control Trackbar The control table.
    ---@param visual_state VisualState The control's visual state.
    ---@param is_horizontal boolean Whether the trackbar is horizontal.
    ---@param value number The trackbar's value.
    draw_thumb = function(control, visual_state, is_horizontal, value)
        local rectangle = control._render_rect
        local head_rectangle = {}
        local effective_bar_height = math.min(
            (is_horizontal and rectangle.height or rectangle.width) * 2,
            ugui.standard_styler.params.trackbar.bar_height)
        if not is_horizontal then
            head_rectangle = {
                x = rectangle.x + rectangle.width / 2 -
                    effective_bar_height / 2,
                y = rectangle.y + (value * rectangle.height) -
                    ugui.standard_styler.params.trackbar.bar_width / 2,
                width = effective_bar_height,
                height = ugui.standard_styler.params.trackbar.bar_width,
            }
        else
            head_rectangle = {
                x = rectangle.x + (value * rectangle.width) -
                    ugui.standard_styler.params.trackbar.bar_width / 2,
                y = rectangle.y + rectangle.height / 2 -
                    effective_bar_height / 2,
                width = ugui.standard_styler.params.trackbar.bar_width,
                height = effective_bar_height,
            }
        end
        local p = ugui.internal.painter
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(head_rectangle))
        p:fill(ugui.internal.color_source_to_painter_color(ugui.standard_styler.params.trackbar.thumb[visual_state]))
    end,

    ---Draws a Trackbar with the specified parameters.
    ---@param control Trackbar The control table.
    draw_trackbar = function(control)
        local rectangle = control._render_rect
        local visual_state = ugui.get_visual_state(control)
        local data = ugui.internal.control_data[control.uid]

        if ugui.internal.mouse_captured_control == control.uid and ugui.internal.is_control_enabled(control) then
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
                    {offset = 0, color = '#FF0000'},
                    {offset = 1 / 6, color = '#FFFF00'},
                    {offset = 2 / 6, color = '#00FF00'},
                    {offset = 3 / 6, color = '#00FFFF'},
                    {offset = 4 / 6, color = '#0000FF'},
                    {offset = 5 / 6, color = '#FF00FF'},
                    {offset = 1, color = '#FF0000'},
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
            p:stroke('#000000', {width = 3})
            p:begin_path()
            if band_is_horizontal then
                p:line(hue_marker, band.y, hue_marker, band.y + band.height)
            else
                p:line(band.x, hue_marker, band.x + band.width, hue_marker)
            end
            p:stroke('#FFFFFFFF', {width = 1})
            p:restore()

            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke('#000000', {width = 1})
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
                {offset = 0, color = {r = 1, g = 1, b = 1, a = 1}},
                {offset = 1, color = {r = 1, g = 1, b = 1, a = 0}},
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
                {offset = 0, color = {r = 0, g = 0, b = 0, a = 0}},
                {offset = 1, color = {r = 0, g = 0, b = 0, a = 1}},
            },
        })

        local marker_x = square.x + saturation * square.width
        local marker_y = square.y + (1 - value) * square.height
        p:save()
        p:clip(square_painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke('#000000', {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke('#FFFFFFFF', {width = 1})
        p:restore()

        p:begin_path()
        p:rect(square_painter_rect)
        p:stroke(control.is_enabled == false and '#808080' or '#000000', {width = 1})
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
                            {offset = 0, color = {r = 1, g = 1, b = 1, a = 1}},
                            {offset = 1, color = {r = 1, g = 1, b = 1, a = 0}},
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
            local dark_color = {r = 0, g = 0, b = 0, a = 1}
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
            p:stroke('#000000', {width = 3})
            p:stroke('#FFFFFFFF', {width = 1})
            p:restore()
            p:begin_path()
            p:rect(band_painter_rect)
            p:stroke('#000000', {width = 1})
        end

        local marker_x = center_x + math.cos(hue * 2 * math.pi) * saturation * radius
        local marker_y = center_y + math.sin(hue * 2 * math.pi) * saturation * radius
        p:save()
        p:clip(painter_rect)
        p:begin_path()
        p:circle({x = marker_x - 5, y = marker_y - 5, w = 10, h = 10})
        p:stroke('#000000', {width = 2})
        p:begin_path()
        p:circle({x = marker_x - 3, y = marker_y - 3, w = 6, h = 6})
        p:stroke('#FFFFFFFF', {width = 1})
        p:restore()

        p:begin_path()
        p:circle(painter_rect)
        p:stroke(control.is_enabled == false and '#808080' or '#000000', {width = 1})
    end,

    ---Draws a ListBox with the specified parameters.
    ---@param control ListBox The control table.
    draw_listbox = function(control)
        ugui.standard_styler.draw_list(control, control._render_rect)
    end,

    ---Gets the desired bounds of a listbox's content.
    ---@param control table A table abiding by the ugui control contract
    ---@return _ table A rectangle specifying the desired bounds of the content as `{x = 0, y = 0, width: number, height: number}`.
    get_desired_listbox_content_bounds = function(control)
        -- Since horizontal content bounds measuring is expensive, we only do this if explicitly enabled.
        local max_width = 0
        if control.horizontal_scroll == true then
            for i = 1, #control.items do
                local value = control.items[i]
                local width = painter.measure_text(value, {
                    family = ugui.standard_styler.params.font_name,
                    size = ugui.standard_styler.params.font_size,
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
            height = ugui.standard_styler.params.listbox_item.height * (control.items and #control.items or 0),
        }
    end,
}
