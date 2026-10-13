--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ScrollBar : UguiControl
---@field public value number The scroll proportion in the range 0-1.
---@field public ratio number The overflow ratio, which is calculated by dividing the desired content dimensions by the relevant attached control's (e.g.: a listbox's) dimensions.
---@field public scrollbar_thickness? number The scrollbar thickness.
---@field public scrollbar_back_colors? table<integer, UguiColorSource> Per-visual-state track colors.
---@field public scrollbar_thumb_colors? table<integer, UguiColorSource> Per-visual-state thumb colors.
---A scrollbar which allows scrolling horizontally or vertically, depending on the control's dimensions.

ugui.scrollbar_mixin = {
    scrollbar_thickness = 17,
    scrollbar_back_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#F0F0F0'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#F0F0F0'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#F0F0F0'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#F0F0F0'),
    },
    scrollbar_thumb_colors = {
        [ugui.visual_states.normal] = ugui.color_source_to_rgba8('#CDCDCD'),
        [ugui.visual_states.hovered] = ugui.color_source_to_rgba8('#A6A6A6'),
        [ugui.visual_states.active] = ugui.color_source_to_rgba8('#606060'),
        [ugui.visual_states.disabled] = ugui.color_source_to_rgba8('#C0C0C0'),
    },
}

---Gets the number of UID slots reserved by a ScrollBar.
---@return integer
ugui.scrollbar_uids = function()
    return 1
end

---@param control ScrollBar
---@param data UguiControlData
---@return ControlReturnValue
local function scrollbar_get_return_value(control, data)
    data.value = control.value
    local is_horizontal = data.render_rect.width > data.render_rect.height

    local thumb_size = is_horizontal
        and data.render_rect.width * control.ratio
        or data.render_rect.height * control.ratio

    if ugui.internal.clicked_control == control.uid and ugui.internal.environment.shift then
        local mouse_pos = ugui.internal.environment.mouse_position
        local current_pos = is_horizontal and (mouse_pos.x - data.render_rect.x) or (mouse_pos.y - data.render_rect.y)
        local track_length = (is_horizontal and data.render_rect.width or data.render_rect.height) - thumb_size
        data.value = ugui.internal.clamp(current_pos / track_length, 0, 1)
    else
        if ugui.internal.mouse_captured_control == control.uid then
            local mouse_pos = ugui.internal.environment.mouse_position
            local mouse_down = ugui.internal.mouse_down_position

            if data.drag_offset == nil then
                if is_horizontal then
                    local thumb_start = ugui.internal.remap(data.value, 0, 1, 0, data.render_rect.width - thumb_size)
                    data.drag_offset = mouse_down.x - (data.render_rect.x + thumb_start)
                else
                    local thumb_start = ugui.internal.remap(data.value, 0, 1, 0, data.render_rect.height - thumb_size)
                    data.drag_offset = mouse_down.y - (data.render_rect.y + thumb_start)
                end
            end

            local current_pos = is_horizontal and (mouse_pos.x - data.render_rect.x - data.drag_offset)
                or (mouse_pos.y - data.render_rect.y - data.drag_offset)
            local track_length = (is_horizontal and data.render_rect.width or data.render_rect.height) - thumb_size

            data.value = ugui.internal.clamp(current_pos / track_length, 0, 1)
        else
            data.drag_offset = nil
        end
    end

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, control.value ~= data.value)

    return {
        primary = data.value,
        meta = {signal_change = data.signal_change},
    }
end


---Provides custom drawing for ScrollBar.
---@param control ScrollBar
ugui.scrollbar_draw = function(control)
    local visual_state = ugui.get_visual_state(control)
    local data = ugui.internal.control_data[control.uid]
    local rectangle = data.render_rect
    local is_horizontal = rectangle.width > rectangle.height

    ---@type UguiRect
    local thumb_rectangle

    if is_horizontal then
        local scrollbar_width = rectangle.width * control.ratio
        local scrollbar_x = ugui.internal.remap(data.value, 0, 1, 0, rectangle.width - scrollbar_width)
        thumb_rectangle = {
            x = rectangle.x + scrollbar_x,
            y = rectangle.y,
            width = scrollbar_width,
            height = rectangle.height,
        }
    else
        local scrollbar_height = rectangle.height * control.ratio
        local scrollbar_y = ugui.internal.remap(data.value, 0, 1, 0, rectangle.height - scrollbar_height)
        thumb_rectangle = {
            x = rectangle.x,
            y = rectangle.y + scrollbar_y,
            width = rectangle.width,
            height = scrollbar_height,
        }
    end

    local p = ugui.internal.painter
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_back_colors[visual_state]))
    p:begin_path()
    p:rect(ugui.internal.rect_to_painter_rect(thumb_rectangle))
    p:fill(ugui.internal.color_source_to_painter_color(control.scrollbar_thumb_colors[visual_state]))
end

---Places a ScrollBar.
---@param control ScrollBar The control table.
---@param fn fun()? A callback whose placed controls become children of the scrollbar.
---@return number, Meta # The new value.
ugui.scrollbar = function(control, fn)
    ugui.internal.assert(type(control.value) == 'number', 'expected value to be number')
    ugui.internal.assert(type(control.ratio) == 'number', 'expected ratio to be number')
    control = ugui.internal.deep_merge(ugui.scrollbar_mixin, control)
    control.draw = control.draw or ugui.scrollbar_draw
    control.get_return_value = control.get_return_value or scrollbar_get_return_value
    local result = ugui.internal.control(control, 'scrollbar', fn)
    ---@cast result ControlReturnValue
    return result.primary, result.meta
end
