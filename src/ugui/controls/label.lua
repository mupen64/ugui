--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Label : UguiControl
---@field public text string The text.
---@field public wrap boolean? Whether text wraps at control bounds.
---@field public clip boolean? Whether text is clipped to control bounds.
---@field public fit boolean? Whether text is scaled to fit control bounds.
---@field public align_x UguiAlignment? Horizontal text alignment.
---@field public align_y UguiAlignment? Vertical text alignment.
---A label that contains text.

ugui.internal.register_validator('Label', function(control)
    local text_color<const> = ugui.internal.resolve_prop(control, 'text_color')
    local font_size<const> = ugui.internal.resolve_prop(control, 'font_size')
    local font_name<const> = ugui.internal.resolve_prop(control, 'font_name')
    ugui.internal.validate_many({
        {'string', control.text},
        {'UguiColorSource', text_color},
        {'number?', font_size},
        {'string?', font_name},
        {'number?', control.align_x},
        {'number?', control.align_y},
        {'boolean?', control.wrap},
        {'boolean?', control.clip},
        {'boolean?', control.fit},
    })
end)

local label_measure = function(control, constraint)
    local font_name<const> = ugui.internal.resolve_prop(control, 'font_name')
    local font_size<const> = ugui.internal.resolve_prop(control, 'font_size')

    local size = painter.measure_text(control.text, {
        family = font_name,
        size = font_size,
    })
    return {x = size.w, y = size.h}
end

---Gets the number of UID slots reserved by a Label.
---@return integer
function ugui.label_uids()
    return ugui.internal.base_uids_per_control() + 1
end

---Provides custom drawing for Label.
---@param control Label
---@param data UguiControlData
function ugui.label_draw(control, data)
    local text_color<const> = ugui.internal.resolve_prop(control, 'text_color')
    local font_name<const> = ugui.internal.resolve_prop(control, 'font_name')
    local font_size<const> = ugui.internal.resolve_prop(control, 'font_size')

    local text_antialiased<const> = ugui.internal.resolve_prop(control, 'text_antialiased')

    local p = ugui.internal.painter
    local rectangle = ugui.internal.rect_to_painter_rect(data.render_rect)
    local align_x = control.align_x or ugui.alignment.center
    local align_y = control.align_y or ugui.alignment.center
    if control.clip then
        p:save()
        p:clip(rectangle)
    end
    p:begin_path()
    p:text(control.text, rectangle, {
        family = font_name,
        size = font_size,
        weight = 400,
        slant = 'normal',
        fit = control.fit or false,
        wrap = control.wrap and 'word' or 'none',
        align_x = align_x == ugui.alignment.center and 'center' or
            align_x == ugui.alignment['end'] and 'right' or
            align_x == ugui.alignment.stretch and 'justify' or 'left',
        align_y = align_y == ugui.alignment.center and 'center' or
            align_y == ugui.alignment['end'] and 'bottom' or 'top',
        antialiased = text_antialiased ~= false,
        overflow = 'visible',
        clip = false,
    })
    p:fill(ugui.internal.color_source_to_painter_color(text_color))
    if control.clip then
        p:restore()
    end
end

ugui.label_base = {
    hittestable = false,
    draw = ugui.label_draw,
    measure = label_measure,
}

---Places a Label.
---@param control Label The control table.
---@param fn fun()? A callback whose placed controls become children of the label.
---@return nil, Meta # Nothing.
function ugui.label(control, fn)
    control = ugui.internal.deep_merge(ugui.label_base, control)
    ugui.internal.validate('Label', control)

    local result = ugui.internal.control(control, 'label', fn)
    return result.primary, result.meta
end
