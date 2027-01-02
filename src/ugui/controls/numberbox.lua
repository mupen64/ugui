--
-- Copyright (c) 2027, Mupen64 Organization (https://mupen64.com)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiNumberBox : UguiControl
---@field public value integer The value.
---@field public places integer The amount of digits the value is padded to.
---@field public show_negative boolean? Whether a button for viewing and toggling the value's sign is shown. If nil, false is assumed.
---A numberbox, which allows modifying a number by typing or by adjusting its individual digits.

local numberbox_button_1_uid<const> = -3

local function initialize_numberbox_data(control, data)
    data.caret_index = 1
end

---@param control UguiNumberBox
---@param data any
---@return number
---@return UguiMeta
local function numberbox_get_return_value(control, data)
    local rectangle = control._render_rect
    local prev_value_negative = control.value < 0
    data.value = math.abs(control.value)

    local function get_caret_index_at_relative_x(x)
        local font_size = ugui.standard_styler.params.font_size * ugui.standard_styler.params.numberbox.font_scale
        local font_name = ugui.standard_styler.params.monospace_font_name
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

            local left = rectangle.width / 2 - full_width / 2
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

    if ugui.internal.clicked_control == control._uid then
        local mouse_position = ugui.internal.untransform_point(control, ugui.internal.environment.mouse_position)
            or ugui.internal.environment.mouse_position
        data.caret_index = get_caret_index_at_relative_x(mouse_position.x - rectangle.x)
    end

    if ugui.internal.keyboard_captured_control == control._uid then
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

    return data.value, {signal_change = data.signal_change}
end


-- Handed to `painter:text`, reused across calls. The painter is done with them once the path is filled.
local numberbox_text_rect = {x = 0, y = 0, w = 0, h = 0}
local numberbox_text_style = {weight = 400, slant = 'normal', align_x = 'center', align_y = 'center', overflow = 'visible', clip = false}

local numberbox_draw = function(control)
    local data = ugui.internal.control_data[control._uid]
    local rectangle = control._render_rect
    local font_size = ugui.standard_styler.params.font_size * ugui.standard_styler.params.numberbox.font_scale
    local font_name = ugui.standard_styler.params.monospace_font_name
    local text = string.format('%0' .. tostring(control.places) .. 'd', math.abs(control.value))
    local p = ugui.internal.painter

    local visual_state = ugui.get_visual_state(control)
    if ugui.internal.keyboard_captured_control == control._uid then
        visual_state = ugui.visual_states.active
    end
    ugui.standard_styler.draw_edit_frame(control, rectangle, visual_state)

    -- Drawn twice with another rectangle in between, so it can't be the shared one.
    local painter_rectangle = numberbox_text_rect
    painter_rectangle.x, painter_rectangle.y = rectangle.x, rectangle.y
    painter_rectangle.w, painter_rectangle.h = rectangle.width, rectangle.height
    local text_style = numberbox_text_style
    text_style.family, text_style.size = font_name, font_size
    text_style.antialiased = ugui.standard_styler.params.cleartype

    p:begin_path()
    p:text(text, painter_rectangle, text_style)
    p:fill(ugui.internal.scratch_painter_color(ugui.standard_styler.params.textbox.text[visual_state]))

    local measure_style = ugui.internal.scratch_font_style(font_name, font_size)
    local text_width_up_to_caret = painter.measure_text(text:sub(1, data.caret_index - 1), measure_style).w
    local full_width = painter.measure_text(text, measure_style).w
    local char_width = painter.measure_text(text:sub(data.caret_index, data.caret_index), measure_style).w

    local left = rectangle.width / 2 - full_width / 2

    local selected_x = rectangle.x + left + text_width_up_to_caret

    if ugui.internal.keyboard_captured_control == control._uid then
        p:begin_path()
        p:rect(ugui.internal.scratch_painter_xywh(selected_x, rectangle.y, char_width, rectangle.height))
        p:fill(ugui.internal.scratch_painter_color(ugui.standard_styler.params.numberbox.selection))

        p:save()
        p:clip(ugui.internal.scratch_painter_xywh(selected_x, rectangle.y, char_width, rectangle.height))
        p:begin_path()
        p:text(text, painter_rectangle, text_style)
        local inverted_text_color = ugui.invert_color(ugui.standard_styler.params.textbox.text[visual_state])
        p:fill(ugui.internal.rgbaf_to_painter_color(inverted_text_color))
        p:restore()
    end
end

---Places a UguiNumberBox.
---@param control UguiNumberBox The control table.
---@param fn fun()? A callback whose placed controls become children of the numberbox.
---@return integer, UguiMeta # The new value.
ugui.numberbox = function(control, fn)
    ugui.internal.assert(type(control.value) == 'number', 'expected value to be number')
    ugui.internal.assert(type(control.places) == 'number', 'expected places to be number')
    ugui.internal.assert(type(control.show_negative) == 'boolean' or type(control.show_negative) == 'nil',
        'expected show_negative to be boolean or nil')
    control.draw = control.draw or numberbox_draw
    control.get_return_value = control.get_return_value or numberbox_get_return_value
    local _, meta = ugui.internal.control(control, 'numberbox', fn, initialize_numberbox_data)
    local data = ugui.internal.control_data[control._uid]

    if control.show_negative then
        local negative_button_size = control.rectangle.width / 8

        control.rectangle = {
            x = control.rectangle.x + negative_button_size,
            y = control.rectangle.y,
            width = control.rectangle.width - negative_button_size,
            height = control.rectangle.height,
        }

        if ugui.button({
                uid = ugui.internal.child_uid(control, numberbox_button_1_uid),
                is_enabled = ugui.internal.is_control_enabled(control),
                opacity = control.opacity,
                in_transition = control.in_transition,
                out_transition = control.out_transition,
                transition = control.transition,
                tx = control.tx,
                ty = control.ty,
                rectangle = {
                    x = control.rectangle.x - negative_button_size,
                    y = control.rectangle.y,
                    width = negative_button_size,
                    height = control.rectangle.height,
                },
                text = data.value >= 0 and '+' or '-',
            }) then
            data.value = -data.value
        end
        ugui.internal.update_render_rect(control)
    end

    return math.floor(data.value), meta
end
