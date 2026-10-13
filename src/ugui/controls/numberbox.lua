--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class NumberBox : UguiControl
---@field public value integer The value.
---@field public places integer The amount of digits the value is padded to.
---@field public show_negative boolean? Whether a button for viewing and toggling the value's sign is shown. If nil, false is assumed.
---@field public numberbox_font_scale? number The font size multiplier.
---@field public numberbox_selection_color? UguiColorSource The selected digit background color.
---@field public numberbox_font_name? string The font family.
---@field public numberbox_sign_button_size? number The width of the sign button.
---@field public numberbox_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public numberbox_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public numberbox_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---@field public numberbox_button_base? table Base for the sign button.
---A numberbox, which allows modifying a number by typing or by adjusting its individual digits.

local function numberbox_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local button_1<const> = n
    n = n + ugui.button_uids()

    local numberbox<const> = n
    n = n + ugui.internal.base_uids_per_control() + 1

    return {total = n, button_1 = button_1, numberbox = numberbox}
end
local numberbox_uids<const> = numberbox_get_uids()

local function numberbox_initialize_data(control, data)
    data.caret_index = 1
end

---@param control NumberBox
---@return Vector2
local function numberbox_measure(control)
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size') * control.numberbox_font_scale
    local text = string.format('%0' .. tostring(control.places) .. 'd', math.abs(control.value))

    local text_width = painter.measure_text(text, {
        family = font_name,
        size = font_size,
    }).w
    return {
        x = text_width,
        y = font_size,
    }
end

ugui.numberbox_base = {
    numberbox_font_scale = 1.5,
    numberbox_selection_color = ugui.color_source_to_rgba8('#0078D7'),
    numberbox_font_name = 'Consolas',
    numberbox_sign_button_size = 30,
    numberbox_back_colors = ugui.textbox_base.textbox_back_colors,
    numberbox_border_colors = ugui.textbox_base.textbox_border_colors,
    numberbox_text_colors = ugui.textbox_base.textbox_text_colors,
    numberbox_button_base = ugui.button_base,
}

---Gets the number of UID slots reserved by a NumberBox.
---@return integer
function ugui.numberbox_uids()
    return numberbox_uids.total
end

---@param control NumberBox
---@param data UguiControlData
function ugui.numberbox_logic(control, data)
    local prev_value_negative = control.value < 0
    data.value = math.abs(control.value)

    local function get_caret_index_at_relative_x(x)
        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size') * control.numberbox_font_scale
        local text = string.format('%0' .. tostring(control.places) .. 'd', data.value)

        -- award for most painful basic geometry
        local full_width = painter.measure_text(text, {
            family = font_name,
            size = font_size,
        }).w

        local positions = {}
        for i = 1, #text, 1 do
            local width = painter.measure_text(text:sub(1, i), {
                family = font_name,
                size = font_size,
            }).w

            local left = data.render_rect.width / 2 - full_width / 2
            positions[#positions + 1] = width + left
        end

        for i = #positions, 1, -1 do
            if x > positions[i] then
                return ugui.internal.clamp(i + 1, 1, #positions)
            end
        end
        return 1
    end

    local function increment_digit(index, value)
        data.value = ugui.internal.set_digit(data.value, control.places,
            ugui.internal.get_digit(data.value, control.places, index) + value, index)
    end

    if ugui.internal.clicked_control == control.uid then
        data.caret_index = get_caret_index_at_relative_x(ugui.internal.environment.mouse_position.x -
            data.render_rect.x)
    end

    if ugui.internal.keyboard_captured_control == control.uid then
        -- handle number key press
        for i = 1, #ugui.internal.environment.key_events do
            local e = ugui.internal.environment.key_events[i]
            if e.keycode2 and e.pressed then
                if e.keycode2 == Mupen.keycode.SDLK_LEFT then
                    data.caret_index = data.caret_index - 1
                end
                if e.keycode2 == Mupen.keycode.SDLK_RIGHT then
                    data.caret_index = data.caret_index + 1
                end
                if e.keycode2 == Mupen.keycode.SDLK_UP then
                    increment_digit(data.caret_index, 1)
                end
                if e.keycode2 == Mupen.keycode.SDLK_DOWN then
                    increment_digit(data.caret_index, -1)
                end
                if e.keycode2 == Mupen.keycode.SDLK_C and e.ctrl then
                    local digit = ugui.internal.get_digit(data.value, control.places, data.caret_index)
                    clipboard.set('text', tostring(digit))
                end
            end
            if e.text then
                -- accept only digit characters for insertion/paste
                local digits = e.text:match('^%d+$')
                if not digits then
                    goto continue
                end

                -- clamp/truncate so caret_index + #digits - 1 does not exceed control.places
                local max_digits = control.places - data.caret_index + 1
                if max_digits <= 0 then
                    goto continue
                end
                if #digits > max_digits then
                    digits = digits:sub(1, max_digits)
                end

                data.value = ugui.internal.set_digit_range(data.value, control.places, digits, data.caret_index)
                data.caret_index = data.caret_index + #digits
            end
            ::continue::
        end

        if ugui.internal.environment._scroll_delta.y ~= 0 then
            increment_digit(data.caret_index, ugui.internal.environment._scroll_delta.y)
        end
    end

    data.caret_index = ugui.internal.clamp(data.caret_index, 1, control.places)

    if prev_value_negative then
        data.value = -math.abs(data.value)
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)

    data.primary = data.value
end

---Provides custom drawing for NumberBox.
---@param control NumberBox
---@param data UguiControlData
function ugui.numberbox_draw(control, data)
    local rectangle = data.render_rect
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size') * control.numberbox_font_scale
    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local text = string.format('%0' .. tostring(control.places) .. 'd', math.abs(control.value))
    local p = ugui.internal.painter

    local visual_state = ugui.get_visual_state(control)
    if ugui.internal.keyboard_captured_control == control.uid then
        visual_state = ugui.visual_states.active
    end
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.numberbox_border_colors[visual_state]))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
    p:fill(ugui.internal.color_source_to_painter_color(control.numberbox_back_colors[visual_state]))

    local painter_rectangle = ugui.internal.rect_to_painter_rect(rectangle)
    local text_style = {
        family = font_name,
        size = font_size,
        weight = 400,
        slant = 'normal',
        align_x = 'center',
        align_y = 'center',
        antialiased = text_antialiased ~= false,
        overflow = 'visible',
        clip = false,
    }

    p:begin_path()
    p:text(text, painter_rectangle, text_style)
    local text_color = ugui.color_source_to_rgbaf(control.numberbox_text_colors[visual_state])
    p:fill(ugui.internal.rgbaf_to_painter_color(text_color))

    local text_width_up_to_caret = painter.measure_text(text:sub(1, data.caret_index - 1), {
        family = font_name,
        size = font_size,
    }).w

    local full_width = painter.measure_text(text, {
        family = font_name,
        size = font_size,
    }).w

    local char_width = painter.measure_text(text:sub(data.caret_index, data.caret_index), {
        family = font_name,
        size = font_size,
    }).w

    local left = rectangle.width / 2 - full_width / 2

    local selected_char_rect = {
        x = rectangle.x + left + text_width_up_to_caret,
        y = rectangle.y,
        width = char_width,
        height = rectangle.height,
    }

    if ugui.internal.keyboard_captured_control == control.uid then
        p:begin_path()
        p:rect(ugui.internal.rect_to_painter_rect(selected_char_rect))
        local selection_color = ugui.color_source_to_rgbaf(control.numberbox_selection_color)
        p:fill(ugui.internal.rgbaf_to_painter_color(selection_color))

        p:save()
        p:clip(ugui.internal.rect_to_painter_rect(selected_char_rect))
        p:begin_path()
        p:text(text, painter_rectangle, text_style)
        local inverted_text_color = ugui.invert_color(control.numberbox_text_colors[visual_state])
        p:fill(ugui.internal.rgbaf_to_painter_color(inverted_text_color))
        p:restore()
    end
end

---Places a NumberBox.
---@param control NumberBox The control table.
---@param fn fun()? A callback whose placed controls become children of the numberbox.
---@return integer, Meta # The new value.
function ugui.numberbox(control, fn)
    ugui.internal.assert(type(control.value) == 'number', 'expected value to be number')
    ugui.internal.assert(type(control.places) == 'number', 'expected places to be number')
    ugui.internal.assert(type(control.show_negative) == 'boolean' or control.show_negative == nil,
        'expected show_negative to be boolean or nil')
    control = ugui.internal.deep_merge(ugui.numberbox_base, control)

    -- FIXME: we should use flex here when we have that... this is a bad hack
    local has_sign_button = control.show_negative == true
    local sign_width = has_sign_button and control.numberbox_sign_button_size or 0
    local width_is_auto = control.w == nil or (type(control.w) == 'table' and control.w.auto == true)
    local height_is_auto = control.h == nil or (type(control.h) == 'table' and control.h.auto == true)
    local numberbox_control = ugui.internal.deep_merge(control, {
        uid = control.uid + numberbox_uids.numberbox,
        x = sign_width,
        y = 0,
        w = width_is_auto and ugui.auto() or ugui.pct(1) - ugui.px(sign_width),
        h = height_is_auto and ugui.auto() or ugui.pct(1),
        measure = control.measure or numberbox_measure,
        draw = control.draw or ugui.numberbox_draw,
        logic = control.logic or ugui.numberbox_logic,
    })

    local result
    ugui.panel({
        uid = control.uid,
        x = control.x,
        y = control.y,
        w = control.w,
        h = control.h,
        is_enabled = control.is_enabled,
        opacity = control.opacity,
        hittestable = false,
    }, function()
        if has_sign_button then
            if ugui.button(ugui.internal.deep_merge(control.numberbox_button_base, {
                    uid = control.uid + numberbox_uids.button_1,
                    is_enabled = control.is_enabled,
                    opacity = control.opacity,
                    x = 0,
                    y = 0,
                    w = sign_width,
                    h = ugui.pct(1),
                    text = numberbox_control.value >= 0 and '+' or '-',
                })) then
                numberbox_control.value = -numberbox_control.value
            end
        end

        result = ugui.internal.control(numberbox_control, 'numberbox', fn, numberbox_initialize_data)
    end)

    local data = ugui.internal.control_data[numberbox_control.uid]
    data.primary = data.value
    return math.floor(data.primary), result.meta
end
