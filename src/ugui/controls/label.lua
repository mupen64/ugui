--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Label : UguiControl
---@field public text RichText The text.
---@field public wrap boolean? Whether text wraps at control bounds.
---@field public clip boolean? Whether text is clipped to control bounds.
---@field public fit boolean? Whether text is scaled to fit control bounds.
---@field public align_x UguiAlignment? Horizontal text alignment.
---@field public align_y UguiAlignment? Vertical text alignment.
---A label that contains text.

ugui.internal.register_validator('Label', function(control)
    local text_color<const> = ugui.internal.get_inherited_prop_value(control, 'text_color')
    local font_size<const> = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local font_name<const> = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local icon_size<const> = ugui.internal.get_inherited_prop_value(control, 'icon_size')
    local plaintext<const> = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    ugui.internal.validate_many({
        {'string', control.text},
        {'UguiColorSource', text_color},
        {'number?', font_size},
        {'string?', font_name},
        {'number', icon_size},
        {'number?', control.align_x},
        {'number?', control.align_y},
        {'boolean?', control.wrap},
        {'boolean?', control.clip},
        {'boolean?', control.fit},
        {'boolean', plaintext},
    })
end)

local label_measure = function(control, constraint)
    local plaintext<const> = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local font_name<const> = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size<const> = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local icon_size<const> = ugui.internal.get_inherited_prop_value(control, 'icon_size')

    return ugui.internal.compute_rich_text(
        control.text,
        plaintext,
        font_name,
        font_size,
        icon_size
    ).size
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
    local text_color<const> = ugui.internal.get_inherited_prop_value(control, 'text_color')
    local plaintext<const> = ugui.internal.get_inherited_prop_value(control, 'plaintext')
    local font_name<const> = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size<const> = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local icon_size<const> = ugui.internal.get_inherited_prop_value(control, 'icon_size')
    local text_antialiased<const> = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    ugui.internal.draw_rich_text({
        rectangle = data.render_rect,
        align_x = control.align_x,
        align_y = control.align_y,
        text = control.text,
        color = text_color,
        plaintext = plaintext,
        font_name = font_name,
        font_size = font_size,
        icon_size = icon_size,
        text_antialiased = text_antialiased,
        wrap = control.wrap,
        fit = control.fit,
        clip = control.clip,
    })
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
