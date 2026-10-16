--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class TextBox : UguiControl
---@field public text string The text contained in the textbox.
---@field public text_x_align Alignment? The text's horizontal alignment. Defaults to `alignment.start`.
---@field public history_size integer? The maximum history size. Defaults to `64`.
---@field public textbox_selection_color UguiColorSource? The selection background color.
---@field public textbox_caret_color UguiColorSource? The caret color.
---A textbox which can be edited.

ugui.internal.register_validator('TextBox', function(control)
    ugui.internal.validate_many({
        {'string', control.text},
        {'number?', control.text_x_align},
        {'non-negative integer?', control.history_size},
        {'UguiColorSource', control.textbox_selection_color},
        {'UguiColorSource', control.textbox_caret_color},
    })
end)

---Gets the index of the surrounding words in the specified text.
---@param text string The text to search.
---@param from integer The index to start searching from.
---@return integer, integer The index of the surrounding words.
local function textbox_surrounding_word_index(text, from)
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

local function textbox_initialize_data(control, data)
    data.text = control.text
    data.primary = control.text
    data.caret_index = 1
    data.selection_start = 1
    data.selection_end = 1
    data.scroll_offset = 1
    data.last_changed_anchor = 'caret'
    data.caret_blink_start = os.clock()
    data.undo_stack = {}
    data.redo_stack = {}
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


---Gets the number of UID slots reserved by a TextBox.
---@return integer
function ugui.textbox_uids()
    return ugui.internal.base_uids_per_control() + 1
end

local function textbox_clamp_indices(data)
    local limit = #data.text + 1
    data.caret_index = ugui.internal.clamp(data.caret_index, 1, limit)
    data.selection_start = ugui.internal.clamp(data.selection_start, 1, limit)
    data.selection_end = ugui.internal.clamp(data.selection_end, 1, limit)
    data.scroll_offset = ugui.internal.clamp(data.scroll_offset, 1, limit)
end


local function textbox_update_view(control, data, click_count, shift, pointer_changed)
    textbox_clamp_indices(data)
    local previous_caret_index = data.caret_index
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local visible_width<const> = math.max(0, data.render_rect.width)
    local scroll_width<const> = math.max(0, visible_width - 1) -- Leave room for the caret stroke.
    local clicked = click_count == 1
    local double_clicked = click_count == 2
    local triple_clicked = click_count and click_count >= 3
    local mouse_position = data.pointer_position or {x = 0, y = 0}
    local pointer_outside = mouse_position.x < data.render_rect.x or
        mouse_position.x > data.render_rect.x + visible_width
    local drag_scroll_due = pointer_outside and os.clock() >= (data.next_drag_scroll_time or 0)
    local dragging = data.dragging and data.drag_moved and data.selection_mode ~= 'all' and not click_count
        and (pointer_changed or drag_scroll_due)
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

    -- Idle frames need no text shaping, measurement, or mouse hit-testing.
    if not scroll_dirty and not clicked and not double_clicked and not triple_clicked and
        not dragging then
        return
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

    local outside_left<const> = mouse_position.x < data.render_rect.x
    local outside_right<const> = mouse_position.x > data.render_rect.x + data.render_rect.width
    if dragging and (outside_left or outside_right) then
        local now<const> = os.clock()
        if now >= (data.next_drag_scroll_time or 0) then
            local distance<const> = outside_left and (data.render_rect.x - mouse_position.x) or
                (mouse_position.x - data.render_rect.x - data.render_rect.width)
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
            mouse_x = ugui.internal.clamp(mouse_x, data.render_rect.x,
                data.render_rect.x + visible_width)
        end

        local first_visible_index = math.max(1, data.scroll_offset)
        local visible_text = data.text:sub(first_visible_index)
        local hit = painter.hittest_text_position(
            visible_text,
            (mouse_x - data.render_rect.x - text_x_align_offset),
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
        local word_start<const>, word_end<const> = textbox_surrounding_word_index(data.text, index_at_mouse)
        data.selection_mode = 'word'
        data.selection_word_start = word_start
        data.selection_word_end = word_end
        data.selection_start = word_start
        data.selection_end = word_end
        data.caret_index = word_end
        data.last_changed_anchor = 'selection_end'
    elseif clicked then
        data.selection_mode = 'character'
        if shift then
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
                local word_start<const> = textbox_surrounding_word_index(data.text, index_at_mouse + 1)
                data.selection_start = data.selection_word_end
                data.selection_end = word_start
            elseif index_at_mouse > data.selection_word_end then
                local _, word_end<const> = textbox_surrounding_word_index(data.text, index_at_mouse)
                data.selection_start = data.selection_word_start
                data.selection_end = word_end
            else
                data.selection_start = data.selection_word_start
                data.selection_end = data.selection_word_end
            end
            data.caret_index = data.selection_end
        else
            data.selection_end = index_at_mouse
            data.caret_index = index_at_mouse
        end
        data.last_changed_anchor = 'selection_end'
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
end

---@param control TextBox
---@param data UguiControlData
function ugui.textbox_logic(control, data)
    if data.event_text_pending then
        data.event_text_pending = nil
    else
        data.text = control.text
    end
    if not data.ugui_enabled then
        data.dragging = nil
        data.next_drag_scroll_time = nil
    end
    textbox_update_view(control, data)
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.text ~= data.text)
    data.primary = data.text
end

local function textbox_event_enabled(e)
    return not e.cancelled and e.current_data.ugui_enabled
end

local function textbox_set_pointer(e)
    local data = e.current_data
    data.pointer_position = {
        x = data.render_rect.x + e.position.x,
        y = data.render_rect.y + e.position.y,
    }
end

---@param e UguiMouseDownEvent
function ugui.textbox_mousedown(e)
    if e.button ~= 0 or not textbox_event_enabled(e) then return end
    local data = e.current_data
    textbox_set_pointer(e)
    data.dragging = true
    data.drag_moved = false
    data.drag_start = {x = e.position.x, y = e.position.y}
    data.next_drag_scroll_time = nil
    textbox_update_view(e.current, data, e.click_count or 1, e.shift)
    data.caret_blink_start = os.clock()
    e.handled = true
end

---@param e UguiMouseEvent
local function textbox_drag_selection(e)
    if not textbox_event_enabled(e) then return end
    local data = e.current_data
    textbox_set_pointer(e)
    if not data.dragging then return end
    data.drag_moved = data.drag_moved or e.position.x ~= data.drag_start.x or e.position.y ~= data.drag_start.y
    textbox_update_view(e.current, data, nil, nil, true)
    e.handled = true
end

---@param e UguiMouseMoveEvent
function ugui.textbox_mousemove(e)
    textbox_drag_selection(e)
end

---@param e UguiMouseUpEvent
function ugui.textbox_mouseup(e)
    if e.button ~= 0 then return end
    local data = e.current_data
    if data.dragging and textbox_event_enabled(e) then
        textbox_drag_selection(e)
        e.handled = true
    end
    data.dragging = nil
    data.drag_moved = nil
    data.next_drag_scroll_time = nil
end

---@param e UguiClickEvent
function ugui.textbox_click(e)
    if e.button == 0 and textbox_event_enabled(e) then e.handled = true end
end

---@param e UguiFocusEvent
function ugui.textbox_focus(e)
    if textbox_event_enabled(e) then e.current_data.caret_blink_start = os.clock() end
end

---@param e UguiUnfocusEvent
function ugui.textbox_focuslost(e)
    local data = e.current_data
    data.dragging = nil
    data.drag_moved = nil
    data.next_drag_scroll_time = nil
end

local function textbox_snapshot(data)
    return {
        text = data.text,
        caret_index = data.caret_index,
        selection_start = data.selection_start,
        selection_end = data.selection_end,
    }
end

local function textbox_finish_edit(e, before, history)
    local data = e.current_data
    textbox_clamp_indices(data)
    if data.text ~= before.text then
        if history then
            table.insert(data.undo_stack, before)
            while #data.undo_stack > (e.current.history_size or 64) do
                table.remove(data.undo_stack, 1)
            end
            data.redo_stack = {}
        end
        data.event_text_pending = true
        data.primary = data.text
    end
    data.caret_blink_start = os.clock()
    textbox_update_view(e.current, data)
    e.handled = true
end

local function textbox_collapse(data, index)
    data.caret_index = index
    data.selection_start = index
    data.selection_end = index
    data.last_changed_anchor = 'caret'
end

---@param e UguiKeyDownEvent
function ugui.textbox_keydown(e)
    if not textbox_event_enabled(e) then return end
    local control, data = e.current, e.current_data
    ---@cast control TextBox
    local key = e.keycode
    local keys = Mupen.keycode
    if key == nil then return end
    textbox_clamp_indices(data)
    local before = textbox_snapshot(data)
    local lo = math.min(data.selection_start, data.selection_end)
    local hi = math.max(data.selection_start, data.selection_end)
    local selected = lo ~= hi
    local anchor = selected and (data.caret_index == data.selection_end and data.selection_start or data.selection_end)
        or data.caret_index
    local undo = key == keys.SDLK_Z and e.ctrl and not e.shift
    local redo = e.ctrl and (key == keys.SDLK_Y or key == keys.SDLK_Z and e.shift)
    if undo or redo then
        local source = undo and data.undo_stack or data.redo_stack
        local destination = undo and data.redo_stack or data.undo_stack
        if #source > 0 then
            table.insert(destination, before)
            local state = table.remove(source)
            data.text = state.text
            data.caret_index = state.caret_index
            data.selection_start = state.selection_start
            data.selection_end = state.selection_end
            data.last_changed_anchor = 'caret'
            while #data.undo_stack > (control.history_size or 64) do table.remove(data.undo_stack, 1) end
        end
    elseif key == keys.SDLK_BACKSPACE then
        if e.ctrl then
            -- EDIT collapses a selection to its lower bound before deleting a word.
            local index = selected and lo or data.caret_index
            local previous = textbox_surrounding_word_index(data.text, index)
            data.text = ugui.internal.remove_range(data.text, previous, index)
            textbox_collapse(data, previous)
        elseif selected then
            data.text = ugui.internal.remove_range(data.text, lo, hi)
            textbox_collapse(data, lo)
        elseif data.caret_index > 1 then
            data.text = ugui.internal.remove_at(data.text, data.caret_index - 1)
            textbox_collapse(data, data.caret_index - 1)
        end
    elseif key == keys.SDLK_DELETE then
        if selected then
            data.text = ugui.internal.remove_range(data.text, lo, hi)
            textbox_collapse(data, lo)
        else
            data.text = ugui.internal.remove_at(data.text, data.caret_index)
            textbox_collapse(data, data.caret_index)
        end
    elseif key == keys.SDLK_LEFT or key == keys.SDLK_RIGHT then
        local left = key == keys.SDLK_LEFT
        local index
        if e.ctrl then
            local from = e.shift and data.caret_index or (left and lo or hi)
            local word_start, word_end = textbox_surrounding_word_index(data.text, from)
            index = left and word_start or word_end
        elseif selected and not e.shift then
            index = left and lo or hi
        else
            index = data.caret_index + (left and -1 or 1)
        end
        index = ugui.internal.clamp(index, 1, #data.text + 1)
        if e.shift then
            data.caret_index = index
            data.selection_start = math.min(anchor, index)
            data.selection_end = math.max(anchor, index)
            data.last_changed_anchor = 'caret'
        else
            textbox_collapse(data, index)
        end
    elseif e.ctrl and (key == keys.SDLK_C or key == keys.SDLK_X) then
        if selected then
            clipboard.set('text', data.text:sub(lo, hi - 1))
            if key == keys.SDLK_X then
                data.text = ugui.internal.remove_range(data.text, lo, hi)
                textbox_collapse(data, lo)
            end
        end
    elseif e.ctrl and key == keys.SDLK_A then
        data.selection_start = 1
        data.selection_end = #data.text + 1
        data.caret_index = data.selection_end
        data.last_changed_anchor = 'selection_end'
    else
        return
    end

    textbox_finish_edit(e, before, not undo and not redo)
end

---@param e UguiTextEvent
function ugui.textbox_text(e)
    if not textbox_event_enabled(e) or not e.text or e.text == '' then return end
    local data = e.current_data
    textbox_clamp_indices(data)
    local before = textbox_snapshot(data)
    local lo = math.min(data.selection_start, data.selection_end)
    local hi = math.max(data.selection_start, data.selection_end)
    data.text = ugui.internal.remove_range(data.text, lo, hi)
    data.text = ugui.internal.insert_at(data.text, e.text, lo)
    textbox_collapse(data, lo + #e.text)
    textbox_finish_edit(e, before, true)
end

---Provides custom drawing for TextBox.
---@param control TextBox
function ugui.textbox_draw(control, data)
    local rectangle = data.render_rect


    local p = ugui.internal.painter

    local text_antialiased = ugui.internal.get_inherited_prop_value(control, 'text_antialiased')
    local font_name = ugui.internal.get_inherited_prop_value(control, 'font_name')
    local font_size = ugui.internal.get_inherited_prop_value(control, 'font_size')
    local text_color = ugui.internal.get_inherited_prop_value(control, 'text_color')
    local text<const> = data.text
    local scroll_offset = data.scroll_offset
    local scrolled_text<const> = scroll_offset == 1 and text or text:sub(scroll_offset)
    local keyboard_captured = ugui.internal.keyboard_captured_control == control.uid

    p:save()

    local should_visualize_selection =
        data.ugui_enabled
        and data.selection_start ~= data.selection_end
        and keyboard_captured

    local text_x = rectangle.x
    local available_width = math.max(0, rectangle.width)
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
    local should_draw_caret = data.ugui_enabled and keyboard_captured and not should_visualize_selection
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
            selection_start_x = x_at_index(math.min(data.selection_start, data.selection_end))
            selection_width = x_at_index(math.max(data.selection_start, data.selection_end)) - selection_start_x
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

ugui.textbox_base = {
    states = {
        [ugui.visual_states.normal] = {
            fill = ugui.color_source_to_rgba8('#FFFFFF'),
            stroke = ugui.color_source_to_rgba8('#7A7A7A'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.hovered] = {
            fill = ugui.color_source_to_rgba8('#FFFFFF'),
            stroke = ugui.color_source_to_rgba8('#171717'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.active] = {
            fill = ugui.color_source_to_rgba8('#FFFFFF'),
            stroke = ugui.color_source_to_rgba8('#0078D7'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.disabled] = {
            fill = ugui.color_source_to_rgba8('#FFFFFF'),
            stroke = ugui.color_source_to_rgba8('#CCCCCC'),
            text_color = ugui.color_source_to_rgba8('#A0A0A0'),
        },
    },
    textbox_selection_color = ugui.color_source_to_rgba8('#0078D7'),
    textbox_caret_color = '#000000',
    px = 4,
    py = 2,
    draw = ugui.textbox_draw,
    measure = textbox_measure,
    logic = ugui.textbox_logic,
    onmousedown = ugui.textbox_mousedown,
    onmousemove = ugui.textbox_mousemove,
    onmouseup = ugui.textbox_mouseup,
    onclick = ugui.textbox_click,
    onkeydown = ugui.textbox_keydown,
    ontext = ugui.textbox_text,
    onfocus = ugui.textbox_focus,
    onfocuslost = ugui.textbox_focuslost,
}

---Places a TextBox.
---@param control TextBox The control table.
---@param fn fun()? A callback whose placed controls become children of the textbox.
---@return string, Meta # The new text.
function ugui.textbox(control, fn)
    control = ugui.internal.deep_merge(ugui.textbox_base, control)
    ugui.internal.validate('TextBox', control)
    local result<const> = ugui.internal.control(control, 'textbox', fn, textbox_initialize_data)
    return result.primary, result.meta
end
