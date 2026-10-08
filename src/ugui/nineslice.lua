--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local function scale_and_center(inner, outer, max_size, adjust_even_odd)
    local inner_aspect = inner.width / inner.height
    local outer_aspect = outer.width / outer.height

    local scale

    if inner_aspect > outer_aspect then
        scale = outer.width / inner.width
    else
        scale = outer.height / inner.height
    end
    if max_size then
        scale = math.min(scale, max_size / inner.width, max_size / inner.height)
    end

    local new_width = inner.width * scale
    local new_height = inner.height * scale

    local new_x = outer.x + (outer.width - new_width) / 2
    local new_y = outer.y + (outer.height - new_height) / 2

    if adjust_even_odd then
        if (inner.width % 2 == 0 and new_width % 2 ~= 0) or (inner.width % 2 ~= 0 and new_width % 2 == 0) then
            new_width = new_width + 1
        end
        if (inner.height % 2 == 0 and new_height % 2 ~= 0) or (inner.height % 2 ~= 0 and new_height % 2 == 0) then
            new_height = new_height + 1
        end
    end

    return {
        x = math.ceil(new_x),
        y = math.ceil(new_y),
        width = math.ceil(new_width),
        height = math.ceil(new_height),
    }
end

local function _nineslice_fill_rectangle(rectangle, color)
    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(color))
end


local function _nineslice_draw_image(path, destination, source, center, sampling, color, round_rectangles)
    if round_rectangles then
        destination = {
            x = math.floor(destination.x),
            y = math.floor(destination.y),
            width = math.ceil(destination.width),
            height = math.ceil(destination.height),
        }
        source = {
            x = math.floor(source.x),
            y = math.floor(source.y),
            width = math.ceil(source.width),
            height = math.ceil(source.height),
        }
    end

    local options = {
        source = {
            x = source.x,
            y = source.y,
            w = source.width,
            h = source.height,
        },
        sampling = sampling,
    }
    if center then
        options.center = {
            x = center.x,
            y = center.y,
            w = center.width,
            h = center.height,
        }
    end
    if color then
        local painter_color = ugui.internal.color_source_to_painter_color(color)
        options.tint = {r = painter_color.r, g = painter_color.g, b = painter_color.b, a = 1}
        options.opacity = painter_color.a
    end

    ugui.internal.painter:image(
        ugui.internal.image_from_path(path),
        ugui.internal.rect_to_painter_rect(destination),
        options
    )
end

---@alias UguiNinesliceMetadataMap table<VisualState, { source: UguiRect, center: UguiRect }>

---@class UguiNinesliceMetadata
---@field states UguiNinesliceMetadataMap Per-visual state nineslice metadata.

---Styling information for nineslice graphics.
---@class UguiNinesliceStyle
---@field path string The path to the nineslice atlas.
---@field icons table<string, table<VisualState, UguiRect>> Map of icon keys to their corresponding per-visual state source rects into the atlas.
---@field button UguiNinesliceMetadata Per-visual state nineslice metadata for raised frame graphics.
---@field textbox UguiNinesliceMetadata Per-visual state nineslice metadata for edit frame graphics.
---@field listbox UguiNinesliceMetadata Per-visual state nineslice metadata for list frame graphics.
---@field listbox_item UguiNinesliceMetadata Per-visual state nineslice metadata for list item graphics.
---@field scrollbar_rail UguiRect The source rectangle for the scrollbar rail.
---@field scrollbar_thumb UguiNinesliceMetadata Per-visual state nineslice metadata for scrollbar thumb graphics.

---Overrides the default `standard_styler` draw functions with nineslice-supporting ones.
---This operation can't be undone.
---@param style UguiNinesliceStyle Styling information for nineslice graphics.
ugui.apply_nineslice = function(style)
    ugui.free()

    local function draw_icon_placeholder(rectangle)
        _nineslice_fill_rectangle(rectangle, '#FF0000')
    end

    local original_draw_icon = ugui.standard_styler.draw_icon
    ugui.standard_styler.draw_icon = function(rectangle, color, visual_state, key)
        local rectangles = style.icons[key]

        if not rectangles then
            original_draw_icon(rectangle, color, visual_state, key)
            return
        end

        local rect = rectangles[visual_state]
        if not rect then
            draw_icon_placeholder(rectangle)
            return
        end

        local adjusted_rect = scale_and_center(rect, rectangle, ugui.standard_styler.params.icon_size, true)
        local source = rectangles[visual_state]
        _nineslice_draw_image(style.path, adjusted_rect, source, nil, 'linear',
            ugui.standard_styler.params.color_filter, false)
    end

    ugui.standard_styler.draw_raised_frame = function(control, visual_state)
        _nineslice_draw_image(style.path, control.render_rect, style.button.states[visual_state].source,
            style.button.states[visual_state].center, 'nearest', ugui.standard_styler.params.color_filter, true)
    end

    ugui.standard_styler.draw_edit_frame = function(control, rectangle,
        visual_state)
        _nineslice_draw_image(style.path, rectangle, style.textbox.states[visual_state].source,
            style.textbox.states[visual_state].center, 'nearest', ugui.standard_styler.params.color_filter, true)
    end

    ugui.standard_styler.draw_list_frame = function(rectangle, visual_state)
        _nineslice_draw_image(style.path, rectangle, style.listbox.states[visual_state].source,
            style.listbox.states[visual_state].center, 'nearest', ugui.standard_styler.params.color_filter, true)
    end

    ugui.standard_styler.draw_list_item = function(control, item, rectangle, visual_state)
        if not item then
            return
        end

        local rect = ugui.internal.inflate_rect(rectangle, -1)

        _nineslice_draw_image(style.path, rect, style.listbox_item.states[visual_state].source,
            style.listbox_item.states[visual_state].center, 'nearest', ugui.standard_styler.params.color_filter, true)

        local text_rect = {
            x = rectangle.x + 2,
            y = rectangle.y,
            width = rectangle.width,
            height = rectangle.height,
        }

        ugui.standard_styler.draw_rich_text({
            rectangle = text_rect,
            align_x = ugui.alignment.start,
            text = item,
            color = ugui.standard_styler.params.listbox_item.text[visual_state],
            visual_state = visual_state,
            plaintext = control.plaintext,
            wrap = false,
        })
    end

    ugui.standard_styler.draw_scrollbar = function(control, thumb_rectangle)
        local visual_state = ugui.get_visual_state(control)

        _nineslice_draw_image(style.path, control.render_rect, style.scrollbar_rail, nil, 'nearest', nil, false)

        _nineslice_draw_image(style.path, thumb_rectangle, style.scrollbar_thumb.states[visual_state].source,
            style.scrollbar_thumb.states[visual_state].center, 'nearest', ugui.standard_styler.params.color_filter, true)
    end
end

---@deprecated
---Not required.
ugui.free = function()
    -- kept for compat
end
