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

---@alias UguiNinesliceMetadataMap table<VisualState, { source: Rectangle, center: Rectangle }>

---@class UguiNinesliceMetadata
---@field states UguiNinesliceMetadataMap Per-visual state nineslice metadata.

---Styling information for nineslice graphics.
---@class UguiNinesliceStyle
---@field path string The path to the nineslice atlas.
---@field icons table<string, table<VisualState, Rectangle>> Map of icon keys to their corresponding per-visual state source rects into the atlas.
---@field button UguiNinesliceMetadata Per-visual state nineslice metadata for raised frame graphics.
---@field textbox UguiNinesliceMetadata Per-visual state nineslice metadata for edit frame graphics.
---@field listbox UguiNinesliceMetadata Per-visual state nineslice metadata for list frame graphics.
---@field listbox_item UguiNinesliceMetadata Per-visual state nineslice metadata for list item graphics.
---@field scrollbar_rail Rectangle The source rectangle for the scrollbar rail.
---@field scrollbar_thumb UguiNinesliceMetadata Per-visual state nineslice metadata for scrollbar thumb graphics.

---Overrides the default `standard_styler` draw functions with nineslice-supporting ones.
---This operation can't be undone.
---@param style UguiNinesliceStyle Styling information for nineslice graphics.
ugui.apply_nineslice = function(style)
    ugui.free()

    local function draw_icon_placeholder(rectangle)
        BreitbandGraphics.fill_rectangle(rectangle, BreitbandGraphics.colors.red)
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
        BreitbandGraphics.draw_image2({
            path = style.path,
            destx1 = adjusted_rect.x,
            desty1 = adjusted_rect.y,
            destx2 = adjusted_rect.x + adjusted_rect.width,
            desty2 = adjusted_rect.y + adjusted_rect.height,
            srcx1 = source.x,
            srcy1 = source.y,
            srcx2 = source.x + source.width,
            srcy2 = source.y + source.height,
            color = ugui.standard_styler.params.color_filter,
            interpolation = 1,
        })
    end

    ugui.standard_styler.draw_raised_frame = function(control, visual_state)
        BreitbandGraphics.draw_image_nineslice(control.rectangle,
            style.button.states[visual_state].source,
            style.button.states[visual_state].center,
            style.path, ugui.standard_styler.params.color_filter, 'nearest')
    end

    ugui.standard_styler.draw_edit_frame = function(control, rectangle,
        visual_state)
        BreitbandGraphics.draw_image_nineslice(rectangle,
            style.textbox.states[visual_state].source,
            style.textbox.states[visual_state].center,
            style.path, ugui.standard_styler.params.color_filter, 'nearest')
    end

    ugui.standard_styler.draw_list_frame = function(rectangle, visual_state)
        BreitbandGraphics.draw_image_nineslice(rectangle,
            style.listbox.states[visual_state].source,
            style.listbox.states[visual_state].center,
            style.path, ugui.standard_styler.params.color_filter, 'nearest')
    end

    ugui.standard_styler.draw_list_item = function(control, item, rectangle, visual_state)
        if not item then
            return
        end

        local rect = BreitbandGraphics.inflate_rectangle(rectangle, -1)

        BreitbandGraphics.draw_image_nineslice(rect,
            style.listbox_item.states[visual_state].source,
            style.listbox_item.states[visual_state].center,
            style.path, ugui.standard_styler.params.color_filter, 'nearest')

        local text_rect = {
            x = rectangle.x + 2,
            y = rectangle.y,
            width = rectangle.width,
            height = rectangle.height,
        }

        ugui.standard_styler.draw_rich_text(text_rect, BreitbandGraphics.alignment.start, nil, item,
            ugui.standard_styler.params.listbox_item.text[visual_state], visual_state, control.plaintext)
    end

    ugui.standard_styler.draw_scrollbar = function(control, thumb_rectangle)
        local visual_state = ugui.get_visual_state(control)

        BreitbandGraphics.draw_image2({
            path = style.path,
            destx1 = control.rectangle.x,
            desty1 = control.rectangle.y,
            destx2 = control.rectangle.x + control.rectangle.width,
            desty2 = control.rectangle.y + control.rectangle.height,
            srcx1 = style.scrollbar_rail.x,
            srcy1 = style.scrollbar_rail.y,
            srcx2 = style.scrollbar_rail.x + style.scrollbar_rail.width,
            srcy2 = style.scrollbar_rail.y + style.scrollbar_rail.height,
            interpolation = 0,
        })

        BreitbandGraphics.draw_image_nineslice(thumb_rectangle,
            style.scrollbar_thumb.states[visual_state].source,
            style.scrollbar_thumb.states[visual_state].center,
            style.path, ugui.standard_styler.params.color_filter, 'nearest')
    end
end

---@deprecated
---Not required.
ugui.free = function()
    -- kept for compat
end
