--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class TextBox : Control
---@field public text string The text contained in the textbox.
---@field public text_x_align Alignment? The text's horizontal alignment. Defaults to `alignment.start`.
---@field public history_size integer? The maximum history size. Defaults to `64`.
---A textbox which can be edited.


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

    local initial_class = classify(text:sub(from, from))
    local initial_class_lo = classify(text:sub(from - 1, from - 1))

    for i = from - 1, 1, -1 do
        local class = classify(text:sub(i, i))
        if class ~= initial_class_lo then
            lo = i + 1
            break
        end
    end

    for i = from, #text, 1 do
        local class = classify(text:sub(i, i))
        if class ~= initial_class then
            hi = i
            break
        end
    end

    return lo, hi
end

---@type ControlRegistryEntry
ugui.registry.textbox = {
    uids = function() return 1 end,
    ---@param control TextBox
    validate = function(control)
        ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
        ugui.internal.assert(type(control.text_x_align) == 'number' or control.text_x_align == nil,
            'expected text_x_align to be number or nil')
        ugui.internal.assert(control.history_size == nil or
            (type(control.history_size) == 'number' and control.history_size >= 0 and control.history_size % 1 == 0),
            'expected history_size to be a non-negative integer or nil')
    end,
    ---@param control TextBox
    setup = function(control, data)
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
            data.scroll_offset = 0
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
    end,
    ---@param control TextBox
    ---@return ControlReturnValue
    logic = function(control, data)
        data.text = control.text
        local previous_caret_index = data.caret_index

        local padding_x = ugui.standard_styler.params.textbox.padding.x
        local visible_width = math.max(0, control.rectangle.width - padding_x * 2)
        local text_width = painter.measure_text(data.text:sub(math.max(1, data.scroll_offset)), {
            family = ugui.standard_styler.params.font_name,
            size = ugui.standard_styler.params.font_size,
        }).w
        local text_x_align = control.text_x_align or ugui.alignment.start
        local text_x_align_offset = 0
        if text_width < visible_width then
            if text_x_align == ugui.alignment.center then
                text_x_align_offset = (visible_width - text_width) / 2
            elseif text_x_align == ugui.alignment['end'] then
                text_x_align_offset = visible_width - text_width
            end
        end
        local index_at_mouse = ugui.internal.get_caret_index(data.text, data.scroll_offset,
            ugui.internal.environment.mouse_position.x - control.rectangle.x - text_x_align_offset)

        local double_clicked = ugui.internal.doubleclicked_control == control.uid
        local triple_clicked = ugui.internal.tripleclicked_control == control.uid

        if triple_clicked then
            data.selection_mode = 'all'
            data.selection_start = 1
            data.selection_end = #data.text + 1
            data.caret_index = data.selection_end
            data.last_changed_anchor = 'selection_end'
        elseif double_clicked then
            local word_start, word_end = surrounding_word_index(data.text, index_at_mouse)
            data.selection_mode = 'word'
            data.selection_word_start = word_start
            data.selection_word_end = word_end
            data.selection_start = word_start
            data.selection_end = word_end
            data.caret_index = word_end
            data.last_changed_anchor = 'selection_end'
        elseif ugui.internal.clicked_control == control.uid then
            data.selection_mode = 'character'
            if ugui.internal.environment.shift then
                local anchor = (data.caret_index == data.selection_end) and data.selection_start or data.selection_end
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
        local mouse_position = ugui.internal.environment.mouse_position
        local mouse_down_position = ugui.internal.mouse_down_position
        local mouse_moved_since_press = mouse_position.x ~= mouse_down_position.x or
            mouse_position.y ~= mouse_down_position.y
        if ugui.internal.mouse_captured_control == control.uid and mouse_moved_since_press and
            data.selection_mode ~= 'all' then
            if data.selection_mode == 'word' then
                if index_at_mouse < data.selection_word_start then
                    local word_start = surrounding_word_index(data.text, index_at_mouse + 1)
                    data.selection_start = data.selection_word_end
                    data.selection_end = word_start
                elseif index_at_mouse > data.selection_word_end then
                    local _, word_end = surrounding_word_index(data.text, index_at_mouse)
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
            for _, e in ipairs(ugui.internal.environment.key_events) do
                local before_edit = {
                    text = data.text,
                    caret_index = data.caret_index,
                    selection_start = data.selection_start,
                    selection_end = data.selection_end,
                }
                local is_undo = e.keycode2 == Mupen.keycode.SDLK_Z and e.ctrl and not e.shift
                local is_redo = e.keycode2 == Mupen.keycode.SDLK_Y and e.ctrl or
                    e.keycode2 == Mupen.keycode.SDLK_Z and e.ctrl and e.shift

                if e.keycode2 and e.pressed and is_undo then
                    if #data.undo_stack > 0 then
                        table.insert(data.redo_stack, before_edit)
                        local previous = table.remove(data.undo_stack)
                        data.text = previous.text
                        data.caret_index = previous.caret_index
                        data.selection_start = previous.selection_start
                        data.selection_end = previous.selection_end
                        data.last_changed_anchor = 'selection_end'
                    end
                elseif e.keycode2 and e.pressed and is_redo then
                    if #data.redo_stack > 0 then
                        table.insert(data.undo_stack, before_edit)
                        local next_state = table.remove(data.redo_stack)
                        data.text = next_state.text
                        data.caret_index = next_state.caret_index
                        data.selection_start = next_state.selection_start
                        data.selection_end = next_state.selection_end
                        data.last_changed_anchor = 'selection_end'
                    end
                else
                    local has_selection = data.selection_start ~= data.selection_end
                    if e.keycode2 and e.pressed then
                        local lower_selection = math.min(data.selection_start, data.selection_end)
                        local higher_selection = math.max(data.selection_start, data.selection_end)
                        local anchor = has_selection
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

                                local prev_word, _ = surrounding_word_index(data.text, data.caret_index)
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
                                    local delete_index = data.caret_index - 1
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
                                    local prev_word, _ = surrounding_word_index(data.text, data.caret_index)
                                    data.caret_index = prev_word
                                    data.selection_start = math.min(anchor, prev_word)
                                    data.selection_end = math.max(anchor, prev_word)
                                    data.last_changed_anchor = 'caret'
                                else
                                    local prev_word, _ = surrounding_word_index(data.text, lower_selection)
                                    data.selection_start = prev_word
                                    data.selection_end = prev_word
                                    data.caret_index = prev_word
                                    data.last_changed_anchor = 'caret'
                                end
                            else
                                if e.shift then
                                    local prev_index = data.caret_index - 1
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
                                    local _, next_word = surrounding_word_index(data.text, data.caret_index)
                                    data.caret_index = next_word
                                    data.selection_start = math.min(anchor, next_word)
                                    data.selection_end = math.max(anchor, next_word)
                                    data.last_changed_anchor = 'caret'
                                else
                                    local _, next_word = surrounding_word_index(data.text, higher_selection)
                                    data.selection_start = next_word
                                    data.selection_end = next_word
                                    data.caret_index = next_word
                                    data.last_changed_anchor = 'caret'
                                end
                            else
                                if e.shift then
                                    local next_index = data.caret_index + 1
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
                            local selected_text = data.text:sub(lower_selection, higher_selection - 1)
                            clipboard.set('text', selected_text)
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
                            local lower_selection = math.min(data.selection_start, data.selection_end)
                            local higher_selection = math.max(data.selection_start, data.selection_end)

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
                    local history_size = control.history_size or 64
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

        local padding_x = ugui.standard_styler.params.textbox.padding.x
        local visible_width = control.rectangle.width - padding_x

        local function width_from_offset(offset, target_index)
            if target_index <= offset then
                return 0
            end

            local font_size = ugui.standard_styler.params.font_size
            local font_name = ugui.standard_styler.params.font_name

            local text_segment = data.text:sub(offset, target_index - 1)

            local size = painter.measure_text(text_segment, { family = font_name, size = font_size })
            return size.w
        end

        local scroll_target = data.caret_index
        if data.last_changed_anchor == 'selection_start' then
            scroll_target = data.selection_start
        elseif data.last_changed_anchor == 'selection_end' then
            scroll_target = data.selection_end
        end

        -- If the chosen target is off the right edge, advance scroll_offset until it fits.
        local target_x = width_from_offset(data.scroll_offset, scroll_target)
        if target_x > visible_width then
            repeat
                data.scroll_offset = data.scroll_offset + 1
                target_x = width_from_offset(data.scroll_offset, scroll_target)
            until target_x <= visible_width or data.scroll_offset >= scroll_target
        end

        -- If the chosen target is off the left edge, snap scroll_offset to it.
        if scroll_target < data.scroll_offset then
            data.scroll_offset = scroll_target
        end

        data.scroll_offset = 1 -- This is too unstable, so it's disabled for now.

        data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.text ~= data.text)

        return {
            primary = data.text,
            meta = {signal_change = data.signal_change},
        }
    end,
    ---@param control TextBox
    draw = function(control)
        ugui.standard_styler.draw_textbox(control)
    end,
}

---Places a TextBox.
---@param control TextBox The control table.
---@return string, Meta # The new text.
ugui.textbox = function(control)
    local result = ugui.control(control, 'textbox')
    return result.primary, result.meta
end
