--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class NumberBox : UguiControl
---@field public value integer The value.
---@field public places integer The amount of digits the value is padded to.
---@field public show_negative boolean? Whether a button for viewing and toggling the value's sign is shown. If nil, false is assumed.
---@field public numberbox_font_scale number? The font size multiplier.
---@field public numberbox_selection_color UguiColorSource? The selected digit background color.
---@field public numberbox_font_name string? The font family.
---@field public numberbox_sign_button_size number? The width of the sign button.
---@field public numberbox_button_base UguiControlProps? Base properties for the sign button.
---A numberbox, which allows modifying a number by typing or by adjusting its individual digits.

ugui.internal.register_validator('NumberBox', function(control)
    ugui.internal.validate_many({
        {'number', control.value},
        {'number', control.places},
        {'boolean?', control.show_negative},
        {'number', control.numberbox_font_scale},
        {'UguiColorSource', control.numberbox_selection_color},
        {'string', control.numberbox_font_name},
        {'number', control.numberbox_sign_button_size},
        {'UguiControlProps', control.numberbox_button_base},
    })
end)

local function numberbox_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local button_1<const> = n
    n = n + ugui.button_uids()

    local numberbox<const> = n
    n = n + ugui.internal.base_uids_per_control() + 1

    return {total = n, button_1 = button_1, numberbox = numberbox}
end
local numberbox_uids<const> = numberbox_get_uids()

---@param control NumberBox
---@param data UguiControlData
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


---Gets the number of UID slots reserved by a NumberBox.
---@return integer
function ugui.numberbox_uids()
    return numberbox_uids.total
end

---@param control NumberBox
---@param data UguiControlData
function ugui.numberbox_logic(control, data)
    data.numberbox_style = control
    if data.event_value_pending then
        data.event_value_pending = nil
    else
        data.value = control.value
    end
    data.numberbox_negative = data.value < 0
    data.caret_index = ugui.internal.clamp(data.caret_index, 1, control.places)
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)
    data.primary = data.value
end

---@param data UguiControlData
---@param value integer The new magnitude.
local function numberbox_set_event_value(data, value)
    data.value = data.numberbox_negative and -math.abs(value) or value
    data.primary = data.value
    data.event_value_pending = true
end

---@param e UguiClickEvent
function ugui.numberbox_click(e)
    if e.button ~= 0 then return end

    local control = e.current
    ---@cast control NumberBox
    local data = e.current_data
    local function get_caret_index_at_relative_x(x)
        local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
        local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size') * control.numberbox_font_scale
        local text = string.format('%0' .. tostring(control.places) .. 'd', math.abs(data.value))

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

    data.caret_index = ugui.internal.clamp(get_caret_index_at_relative_x(e.position.x), 1, control.places)
    e.handled = true
end

---@param control NumberBox
---@param data UguiControlData
---@param delta integer
local function numberbox_increment_digit(control, data, delta)
    local value = math.abs(data.value)
    data.caret_index = ugui.internal.clamp(data.caret_index, 1, control.places)
    numberbox_set_event_value(data, ugui.internal.set_digit(value, control.places,
        ugui.internal.get_digit(value, control.places, data.caret_index) + delta, data.caret_index))
end

---@param e UguiKeyDownEvent
function ugui.numberbox_keydown(e)
    local control = e.current
    ---@cast control NumberBox
    local data = e.current_data
    if e.keycode == Mupen.keycode.SDLK_LEFT then
        data.caret_index = ugui.internal.clamp(data.caret_index - 1, 1, control.places)
    elseif e.keycode == Mupen.keycode.SDLK_RIGHT then
        data.caret_index = ugui.internal.clamp(data.caret_index + 1, 1, control.places)
    elseif e.keycode == Mupen.keycode.SDLK_UP then
        numberbox_increment_digit(control, data, 1)
    elseif e.keycode == Mupen.keycode.SDLK_DOWN then
        numberbox_increment_digit(control, data, -1)
    elseif e.keycode == Mupen.keycode.SDLK_C and e.ctrl then
        local digit = ugui.internal.get_digit(math.abs(data.value), control.places, data.caret_index)
        clipboard.set('text', tostring(digit))
    else
        return
    end
    e.handled = true
end

---@param e UguiTextEvent
function ugui.numberbox_text(e)
    local digits = e.text:match('^%d+$')
    if not digits then return end

    local control = e.current
    ---@cast control NumberBox
    local data = e.current_data
    data.caret_index = ugui.internal.clamp(data.caret_index, 1, control.places)
    digits = digits:sub(1, control.places - data.caret_index + 1)
    numberbox_set_event_value(data,
        ugui.internal.set_digit_range(math.abs(data.value), control.places, digits, data.caret_index))
    data.caret_index = ugui.internal.clamp(data.caret_index + #digits, 1, control.places)
    e.handled = true
end

---@param e UguiFocusEvent
function ugui.numberbox_focus(e)
    e.current_data.numberbox_focused = true
end

---@param e UguiUnfocusEvent
function ugui.numberbox_focuslost(e)
    e.current_data.numberbox_focused = false
end

---@param e UguiWheelEvent
function ugui.numberbox_wheel(e)
    if not e.current_data.numberbox_focused or e.delta.y == 0 then return end

    local control = e.current
    ---@cast control NumberBox
    numberbox_increment_digit(control, e.current_data, e.delta.y)
    e.handled = true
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
    local text_color = ugui.internal.get_inherited_prop_value(control, 'text_color')
    ---@cast text_color UguiColorSource

    if ugui.internal.keyboard_captured_control == control.uid then
        local base = data.numberbox_style or control
        local active_props = base.states and base.states[ugui.visual_states.active]
        local active_style = active_props and ugui.internal.deep_merge(base, active_props) or base
        if active_style.fill then
            p:begin_path()
            p:rect(ugui.internal.rect_to_painter_rect(rectangle))
            p:fill(ugui.internal.color_source_to_painter_color(active_style.fill))
        end
        control.stroke = active_style.stroke
        text_color = active_style.text_color or text_color
        control.text_color = text_color
    end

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
    p:fill(ugui.internal.color_source_to_painter_color(text_color))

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
        p:fill(ugui.internal.color_source_to_painter_color(control.numberbox_selection_color))

        p:save()
        p:clip(ugui.internal.rect_to_painter_rect(selected_char_rect))
        p:begin_path()
        p:text(text, painter_rectangle, text_style)
        local inverted_text_color = ugui.invert_color(text_color)
        p:fill(ugui.internal.rgbaf_to_painter_color(inverted_text_color))
        p:restore()
    end
end

ugui.numberbox_base = {
    numberbox_font_scale = 1.5,
    numberbox_selection_color = ugui.color_source_to_rgba8('#0078D7'),
    numberbox_font_name = 'Consolas',
    numberbox_sign_button_size = 30,
    states = ugui.textbox_base.states,
    stroke_style = {width = 1},
    numberbox_button_base = ugui.button_base,
    measure = numberbox_measure,
    draw = ugui.numberbox_draw,
    logic = ugui.numberbox_logic,
    onclick = ugui.numberbox_click,
    onkeydown = ugui.numberbox_keydown,
    ontext = ugui.numberbox_text,
    onfocus = ugui.numberbox_focus,
    onfocuslost = ugui.numberbox_focuslost,
    onwheel = ugui.numberbox_wheel,
}

---Places a NumberBox.
---@param control NumberBox The control table.
---@param fn fun()? A callback whose placed controls become children of the numberbox.
---@return integer, Meta # The new value.
function ugui.numberbox(control, fn)
    control = ugui.internal.deep_merge(ugui.numberbox_base, control)
    ugui.internal.validate('NumberBox', control)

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
            ugui.button(ugui.internal.fast_deep_merge(control.numberbox_button_base, {
                uid = control.uid + numberbox_uids.button_1,
                is_enabled = control.is_enabled,
                opacity = control.opacity,
                x = 0,
                y = 0,
                w = sign_width,
                h = ugui.pct(1),
                text = numberbox_control.value >= 0 and '+' or '-',
                onclick = function(e)
                    if e.button ~= 0 then return end

                    local data = ugui.internal.control_data[numberbox_control.uid]
                    data.value = -data.value
                    data.numberbox_negative = data.value < 0
                    data.primary = data.value
                    data.event_value_pending = true
                    e.handled = true
                end,
            }))
        end

        result = ugui.internal.control(numberbox_control, 'numberbox', fn, numberbox_initialize_data)
    end)

    local data = ugui.internal.control_data[numberbox_control.uid]
    data.primary = data.value
    return math.floor(data.primary), result.meta
end
