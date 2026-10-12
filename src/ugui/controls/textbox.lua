--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class TextBox : UguiControl
---@field public text string The text contained in the textbox.
---@field public text_x_align Alignment? The text's horizontal alignment. Defaults to `alignment.start`.
---@field public history_size integer? The maximum history size. Defaults to `64`.
---@field public textbox_padding? UguiVector2 The textbox padding.
---@field public textbox_back_colors? table<integer, UguiColorSource> Per-visual-state background colors.
---@field public textbox_border_colors? table<integer, UguiColorSource> Per-visual-state border colors.
---@field public textbox_text_colors? table<integer, UguiColorSource> Per-visual-state text colors.
---@field public textbox_selection_color? UguiColorSource The selection background color.
---@field public textbox_caret_color? UguiColorSource The caret color.
---A textbox which can be edited.

ugui.textbox_mixin = {
    textbox_padding = {x = 2, y = 0},
    textbox_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#FFFFFF'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#FFFFFF'),
    },
    textbox_border_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#7A7A7A'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#171717'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#0078D7'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#CCCCCC'),
    },
    textbox_text_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#000000'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#A0A0A0'),
    },
    textbox_selection_color = ugui.color_source_to_rgba8('#0078D7'),
    textbox_caret_color = '#000000',
}

---Gets the index of the surrounding words in the specified text.
---@param text string The text to search.
---@param from integer The index to start searching from.
---@return integer, integer The index of the surrounding words.
local function surrounding_word_index(text, from)
    local lo = 1
    local hi = #text + 1

    local function classify(c)
        if c:match('%s') ~= nil then
            return 'space'
        end
        if c:match('[%w_]') ~= nil then
            return 'char'
        end
        return 'punct'
    end

    local initial_class<const> = classify(text:sub(from, from))
    local initial_class_lo<const> = classify(text:sub(from - 1, from - 1))

    for i = from - 1, 1, -1 do
        local class<const> = classify(text:sub(i, i))
        if class ~= initial_class_lo then
            lo = i + 1
            break
        end
    end

    for i = from, #text, 1 do
        local class<const> = classify(text:sub(i, i))
        if class ~= initial_class then
            hi = i
            break
        end
    end

    return lo, hi
end

---Gets the number of UID slots reserved by a TextBox.
---@return integer
ugui.textbox_uids = function()
    return 1
end

local function initialize_textbox_data(control, data)
    if data.caret_index == nil then
        data.caret_index = 1
    end
    if data.selection_start == nil then
        data.selection_start = 1
    end
    if data.selection_end == nil then
        data.selection_end = 1
    end
    if data.scroll_offset == nil then
        data.scroll_offset = 1
    end
    if data.last_changed_anchor == nil then
        data.last_changed_anchor = 'caret'
    end
    if data.caret_blink_start == nil then
        data.caret_blink_start = os.clock()
    end
    if data.undo_stack == nil then
        data.undo_stack = {}
    end
    if data.redo_stack == nil then
        data.redo_stack = {}
    end
end

---@param control TextBox
---@param data any
---@return ControlReturnValue
local function textbox_get_return_value(control, data)
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect
    data.text = control.text
    local previous_caret_index<const> = data.caret_index

    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local padding_x<const> = control.textbox_padding.x
    local visible_width<const> = math.max(0, rectangle.width - padding_x * 2)
    local scroll_width<const> = math.max(0, visible_width - 1) -- Leave room for the caret stroke.
    local clicked<const> = ugui.internal.clicked_control == control.uid
    local double_clicked<const> = ugui.internal.doubleclicked_control == control.uid
    local triple_clicked<const> = ugui.internal.tripleclicked_control == control.uid
    local mouse_position<const> = ugui.internal.environment.mouse_position
    local mouse_down_position<const> = ugui.internal.mouse_down_position
    local mouse_moved_since_press<const> = mouse_position.x ~= mouse_down_position.x or
        mouse_position.y ~= mouse_down_position.y
    local dragging<const> = ugui.internal.mouse_captured_control == control.uid and mouse_moved_since_press and
        data.selection_mode ~= 'all' and not clicked and not triple_clicked
    local scroll_target = data.caret_index
    if data.last_changed_anchor == 'selection_start' then
        scroll_target = data.selection_start
    elseif data.last_changed_anchor == 'selection_end' then
        scroll_target = data.selection_end
    end
    local scroll_state = data.scroll_state
    local scroll_dirty<const> = not scroll_state or scroll_state.text ~= data.text or
        scroll_state.width ~= scroll_width or scroll_state.font_name ~= font_name or
        scroll_state.font_size ~= font_size or scroll_state.target ~= scroll_target or
        scroll_state.offset ~= data.scroll_offset
    local keyboard_input<const> = ugui.internal.keyboard_captured_control == control.uid and
        #ugui.internal.environment.key_events > 0

    -- Idle frames need no text shaping, measurement, or mouse hit-testing.
    if not scroll_dirty and not clicked and not double_clicked and not triple_clicked and
        not dragging and not keyboard_input then
        data.next_drag_scroll_time = nil
        data.signal_change = ugui.internal.process_signal_changes(data.signal_change, false)
        return {
            primary = data.text,
            meta = {signal_change = data.signal_change},
        }
    end

    local text_style<const> = {
        family = font_name,
        size = font_size,
    }
    local function width_from_offset(offset, target_index)
        if target_index <= offset then
            return 0
        end
        local position<const> = painter.hittest_text_index(data.text:sub(offset), target_index - offset + 1,
            text_style, {wrap = 'none', clip = false})
        return position.x
    end

    data.scroll_offset = ugui.internal.clamp(data.scroll_offset, 1, #data.text + 1)

    local outside_left<const> = mouse_position.x < rectangle.x
    local outside_right<const> = mouse_position.x > rectangle.x + rectangle.width
    if dragging and (outside_left or outside_right) then
        local now<const> = os.clock()
        if now >= (data.next_drag_scroll_time or 0) then
            local distance<const> = outside_left and (rectangle.x - mouse_position.x) or
                (mouse_position.x - rectangle.x - rectangle.width)
            local step<const> = math.min(10, 1 + math.floor(distance / math.max(1, text_style.size)))
            if outside_left then
                data.scroll_offset = math.max(1, data.scroll_offset - step)
            elseif width_from_offset(data.scroll_offset, #data.text + 1) > scroll_width then
                data.scroll_offset = math.min(#data.text + 1, data.scroll_offset + step)
            end
            data.next_drag_scroll_time = now + 0.05
        end
    else
        data.next_drag_scroll_time = nil
    end

    local index_at_mouse
    if not triple_clicked and (clicked or double_clicked or dragging) then
        local text_x_align<const> = control.text_x_align or ugui.alignment.start
        local text_x_align_offset = 0
        if data.scroll_offset == 1 and text_x_align ~= ugui.alignment.start then
            local text_width<const> = painter.measure_text(data.text, text_style).w
            if text_width < visible_width then
                if text_x_align == ugui.alignment.center then
                    text_x_align_offset = (visible_width - text_width) / 2
                elseif text_x_align == ugui.alignment['end'] then
                    text_x_align_offset = visible_width - text_width
                end
            end
        end
        local mouse_x = mouse_position.x
        if dragging then
            mouse_x = ugui.internal.clamp(mouse_x, rectangle.x + padding_x,
                rectangle.x + padding_x + visible_width)
        end

        local first_visible_index = math.max(1, data.scroll_offset)
        local visible_text = data.text:sub(first_visible_index)
        local hit = painter.hittest_text_position(
            visible_text,
            (mouse_x - rectangle.x - text_x_align_offset) - (control.textbox_padding.x or ugui.textbox_mixin.textbox_padding.x),
            0,
            {
                family = font_name,
                size = font_size,
            },
            {
                wrap = 'none',
                clip = false,
            }
        )
        index_at_mouse = hit.index + first_visible_index - 1
    end

    if triple_clicked then
        data.selection_mode = 'all'
        data.selection_start = 1
        data.selection_end = #data.text + 1
        data.caret_index = data.selection_end
        data.last_changed_anchor = 'selection_end'
    elseif double_clicked then
        local word_start<const>, word_end<const> = surrounding_word_index(data.text, index_at_mouse)
        data.selection_mode = 'word'
        data.selection_word_start = word_start
        data.selection_word_end = word_end
        data.selection_start = word_start
        data.selection_end = word_end
        data.caret_index = word_end
        data.last_changed_anchor = 'selection_end'
    elseif clicked then
        data.selection_mode = 'character'
        if ugui.internal.environment.shift then
            local anchor<const> = (data.caret_index == data.selection_end) and data.selection_start or data.selection_end
            data.selection_start = anchor
            data.selection_end = index_at_mouse
            data.caret_index = index_at_mouse
            data.last_changed_anchor = 'selection_end'
        else
            data.caret_index = index_at_mouse
            data.selection_start = index_at_mouse
            data.selection_end = index_at_mouse
            data.last_changed_anchor = 'caret'
        end
    end

    -- If we're dragging the control, extend the existing selection.
    if dragging then
        if data.selection_mode == 'word' then
            if index_at_mouse < data.selection_word_start then
                local word_start<const> = surrounding_word_index(data.text, index_at_mouse + 1)
                data.selection_start = data.selection_word_end
                data.selection_end = word_start
            elseif index_at_mouse > data.selection_word_end then
                local _, word_end<const> = surrounding_word_index(data.text, index_at_mouse)
                data.selection_start = data.selection_word_start
                data.selection_end = word_end
            else
                data.selection_start = data.selection_word_start
                data.selection_end = data.selection_word_end
            end
            data.caret_index = data.selection_end
        else
            data.selection_end = index_at_mouse
        end
        data.last_changed_anchor = 'selection_end'
    end

    -- If we're capturing the keyboard, we process all the key presses.
    if ugui.internal.keyboard_captured_control == control.uid then
        for i = 1, #ugui.internal.environment.key_events do
            local e = ugui.internal.environment.key_events[i]
            local before_edit<const> = {
                text = data.text,
                caret_index = data.caret_index,
                selection_start = data.selection_start,
                selection_end = data.selection_end,
            }
            local is_undo<const> = e.keycode2 == Mupen.keycode.SDLK_Z and e.ctrl and not e.shift
            local is_redo<const> = e.keycode2 == Mupen.keycode.SDLK_Y and e.ctrl or
                e.keycode2 == Mupen.keycode.SDLK_Z and e.ctrl and e.shift

            if e.keycode2 and e.pressed and is_undo then
                if #data.undo_stack > 0 then
                    table.insert(data.redo_stack, before_edit)
                    local previous<const> = table.remove(data.undo_stack)
                    data.text = previous.text
                    data.caret_index = previous.caret_index
                    data.selection_start = previous.selection_start
                    data.selection_end = previous.selection_end
                    data.last_changed_anchor = 'caret'
                end
            elseif e.keycode2 and e.pressed and is_redo then
                if #data.redo_stack > 0 then
                    table.insert(data.undo_stack, before_edit)
                    local next_state<const> = table.remove(data.redo_stack)
                    data.text = next_state.text
                    data.caret_index = next_state.caret_index
                    data.selection_start = next_state.selection_start
                    data.selection_end = next_state.selection_end
                    data.last_changed_anchor = 'caret'
                end
            else
                local has_selection<const> = data.selection_start ~= data.selection_end
                if e.keycode2 and e.pressed then
                    local lower_selection<const> = math.min(data.selection_start, data.selection_end)
                    local higher_selection<const> = math.max(data.selection_start, data.selection_end)
                    local anchor<const> = has_selection
                        and ((data.caret_index == data.selection_end) and data.selection_start or data.selection_end)
                        or data.caret_index

                    if e.keycode2 == Mupen.keycode.SDLK_BACKSPACE then
                        if e.ctrl then
                            -- Ctrl+Backspace with a selection is REALLY weird and unintuitive, but this is what EDIT does:
                            -- 1. collapse selection to lower bound 2. delete backwards word from there (we already have that so we just fall through to it)
                            if has_selection then
                                data.caret_index = lower_selection
                                data.selection_start = lower_selection
                                data.selection_end = lower_selection
                                data.last_changed_anchor = 'caret'
                            end

                            local prev_word<const>, _ = surrounding_word_index(data.text, data.caret_index)
                            data.text = ugui.internal.remove_range(data.text, prev_word, data.caret_index)
                            data.caret_index = prev_word
                            data.selection_start = prev_word
                            data.selection_end = prev_word
                            data.last_changed_anchor = 'caret'
                        else
                            if has_selection then
                                data.text = ugui.internal.remove_range(data.text, lower_selection, higher_selection)

                                data.caret_index = lower_selection
                                data.selection_start = lower_selection
                                data.selection_end = lower_selection
                                data.last_changed_anchor = 'caret'
                            else
                                local delete_index<const> = data.caret_index - 1
                                data.text = ugui.internal.remove_at(data.text, delete_index)
                                data.caret_index = delete_index
                                data.last_changed_anchor = 'caret'
                            end
                        end
                    elseif e.keycode2 == Mupen.keycode.SDLK_DELETE then
                        if has_selection then
                            data.text = ugui.internal.remove_range(data.text, lower_selection, higher_selection)
                            data.caret_index = lower_selection
                            data.selection_start = lower_selection
                            data.selection_end = lower_selection
                        else
                            data.text = ugui.internal.remove_at(data.text, data.caret_index)
                            data.selection_start = data.caret_index
                            data.selection_end = data.caret_index
                        end
                        data.last_changed_anchor = 'caret'
                    elseif e.keycode2 == Mupen.keycode.SDLK_LEFT then
                        if e.ctrl then
                            if e.shift then
                                local prev_word<const>, _ = surrounding_word_index(data.text, data.caret_index)
                                data.caret_index = prev_word
                                data.selection_start = math.min(anchor, prev_word)
                                data.selection_end = math.max(anchor, prev_word)
                                data.last_changed_anchor = 'caret'
                            else
                                local prev_word<const>, _ = surrounding_word_index(data.text, lower_selection)
                                data.selection_start = prev_word
                                data.selection_end = prev_word
                                data.caret_index = prev_word
                                data.last_changed_anchor = 'caret'
                            end
                        else
                            if e.shift then
                                local prev_index<const> = data.caret_index - 1
                                data.caret_index = prev_index
                                data.selection_start = math.min(anchor, prev_index)
                                data.selection_end = math.max(anchor, prev_index)
                                data.last_changed_anchor = 'caret'
                            else
                                if has_selection then
                                    data.selection_start = lower_selection
                                    data.selection_end = lower_selection
                                    data.caret_index = lower_selection
                                    data.last_changed_anchor = 'caret'
                                else
                                    data.caret_index = data.caret_index - 1
                                    data.last_changed_anchor = 'caret'
                                end
                            end
                        end
                    elseif e.keycode2 == Mupen.keycode.SDLK_RIGHT then
                        if e.ctrl then
                            if e.shift then
                                local _, next_word<const> = surrounding_word_index(data.text, data.caret_index)
                                data.caret_index = next_word
                                data.selection_start = math.min(anchor, next_word)
                                data.selection_end = math.max(anchor, next_word)
                                data.last_changed_anchor = 'caret'
                            else
                                local _, next_word<const> = surrounding_word_index(data.text, higher_selection)
                                data.selection_start = next_word
                                data.selection_end = next_word
                                data.caret_index = next_word
                                data.last_changed_anchor = 'caret'
                            end
                        else
                            if e.shift then
                                local next_index<const> = data.caret_index + 1
                                data.caret_index = next_index
                                data.selection_start = math.min(anchor, next_index)
                                data.selection_end = math.max(anchor, next_index)
                                data.last_changed_anchor = 'caret'
                            else
                                if has_selection then
                                    data.selection_start = higher_selection
                                    data.selection_end = higher_selection
                                    data.caret_index = higher_selection
                                    data.last_changed_anchor = 'caret'
                                else
                                    data.caret_index = data.caret_index + 1
                                    data.last_changed_anchor = 'caret'
                                end
                            end
                        end
                    end

                    if e.keycode2 == Mupen.keycode.SDLK_C and e.ctrl and has_selection then
                        local selected_text<const> = data.text:sub(lower_selection, higher_selection - 1)
                        clipboard.set('text', selected_text)
                    elseif e.keycode2 == Mupen.keycode.SDLK_X and e.ctrl and has_selection then
                        local selected_text<const> = data.text:sub(lower_selection, higher_selection - 1)
                        clipboard.set('text', selected_text)
                        data.text = ugui.internal.remove_range(data.text, lower_selection, higher_selection)
                        data.caret_index = lower_selection
                        data.selection_start = lower_selection
                        data.selection_end = lower_selection
                        data.last_changed_anchor = 'caret'
                    end

                    if e.keycode2 == Mupen.keycode.SDLK_A and e.ctrl then
                        data.selection_start = 1
                        data.selection_end = #data.text + 1
                        data.caret_index = data.selection_end
                        data.last_changed_anchor = 'selection_end'
                    end
                end

                if e.text then
                    if has_selection then
                        local lower_selection<const> = math.min(data.selection_start, data.selection_end)
                        local higher_selection<const> = math.max(data.selection_start, data.selection_end)

                        data.text = ugui.internal.remove_range(data.text, lower_selection, higher_selection)

                        data.caret_index = lower_selection
                        data.selection_start = lower_selection
                        data.selection_end = lower_selection

                        data.last_changed_anchor = 'caret'
                    end
                    data.text = ugui.internal.insert_at(data.text, e.text, data.caret_index)
                    data.caret_index = data.caret_index + #e.text
                    data.last_changed_anchor = 'caret'
                end
            end

            if not is_undo and not is_redo and data.text ~= before_edit.text then
                table.insert(data.undo_stack, before_edit)
                local history_size<const> = control.history_size or 64
                while #data.undo_stack > history_size do
                    table.remove(data.undo_stack, 1)
                end
                data.redo_stack = {}
            end
        end
    end

    -- Clamp indices to valid ranges.
    data.caret_index = ugui.internal.clamp(data.caret_index, 1, #data.text + 1)
    data.selection_start = ugui.internal.clamp(data.selection_start, 1, #data.text + 1)
    data.selection_end = ugui.internal.clamp(data.selection_end, 1, #data.text + 1)

    if data.caret_index ~= previous_caret_index then
        data.caret_blink_start = os.clock()
    end

    scroll_target = data.caret_index
    if data.last_changed_anchor == 'selection_start' then
        scroll_target = data.selection_start
    elseif data.last_changed_anchor == 'selection_end' then
        scroll_target = data.selection_end
    end

    if scroll_dirty or scroll_state.text ~= data.text or scroll_state.target ~= scroll_target or
        scroll_state.offset ~= data.scroll_offset then
        data.scroll_offset = ugui.internal.clamp(data.scroll_offset, 1, scroll_target)
        while data.scroll_offset < scroll_target and
            width_from_offset(data.scroll_offset, scroll_target) > scroll_width do
            data.scroll_offset = data.scroll_offset + 1
        end

        while data.scroll_offset > 1 and
            width_from_offset(data.scroll_offset - 1, #data.text + 1) <= scroll_width do
            data.scroll_offset = data.scroll_offset - 1
        end

        scroll_state = scroll_state or {}
        scroll_state.text = data.text
        scroll_state.width = scroll_width
        scroll_state.font_name = font_name
        scroll_state.font_size = font_size
        scroll_state.target = scroll_target
        scroll_state.offset = data.scroll_offset
        data.scroll_state = scroll_state
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.text ~= data.text)

    return {
        primary = data.text,
        meta = {signal_change = data.signal_change},
    }
end


local textbox_measure = function(control)
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')

    local size = painter.measure_text(control.text, {
        family = font_name,
        size = font_size,
    })
    return {x = size.w, y = size.h}
end

---Provides custom drawing for TextBox.
---@param control TextBox
ugui.textbox_draw = function(control)
    local visual_state = ugui.get_visual_state(control)
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect

    -- Special case: if we're capturing the keyboard, we consider ourselves "active"
    if ugui.internal.keyboard_captured_control == control.uid then
        visual_state = ugui.visual_states.active
    end

    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.textbox_border_colors[visual_state]))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(ugui.internal.inflate_rect(rectangle, -1)))
    p:fill(ugui.internal.color_source_to_painter_color(control.textbox_back_colors[visual_state]))

    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local text<const> = data.text
    local scroll_offset = data.scroll_offset
    local scrolled_text<const> = scroll_offset == 1 and text or text:sub(scroll_offset)
    local keyboard_captured = ugui.internal.keyboard_captured_control == control.uid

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
end

---Places a TextBox.
---@param control TextBox The control table.
---@param fn fun()? A callback whose placed controls become children of the textbox.
---@return string, Meta # The new text.
ugui.textbox = function(control, fn)
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    ugui.internal.assert(type(control.text_x_align) == 'number' or control.text_x_align == nil,
        'expected text_x_align to be number or nil')
    ugui.internal.assert(control.history_size == nil or
        (type(control.history_size) == 'number' and control.history_size >= 0 and control.history_size % 1 == 0),
        'expected history_size to be a non-negative integer or nil')
    control = ugui.internal.deep_merge(ugui.textbox_mixin, control)
    control.draw = control.draw or ugui.textbox_draw
    control.measure = control.measure or textbox_measure
    control.get_return_value = control.get_return_value or textbox_get_return_value
    local result<const> = ugui.internal.control(control, 'textbox', fn, initialize_textbox_data)
    return result.primary, result.meta
end
