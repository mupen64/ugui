--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Label : Control
---@field public text RichText The text.
---@field public color UguiRGBA8 The color of the text.
---@field public font_size number? The font size of the text. If `nil`, the default font size is used.
---@field public font_name string? The font family of the text. If `nil`, the default font family is used.
---@field public align_x UguiAlignment? The text's horizontal alignment inside the control rectangle. If `nil`, `alignment.center` is assumed.
---@field public align_y UguiAlignment? The text's vertical alignment inside the control rectangle. If `nil`, `alignment.center` is assumed.
---@field public wrap boolean? Whether the text wraps at the control rectangle's edges. If `nil`, false is assumed.
---@field public clip boolean? Whether the text is clipped to the control rectangle. If `nil`, false is assumed.
---@field public fit boolean? Whether the text is scaled to fit the control rectangle. If `nil`, false is assumed.
---A label that contains text.

---Gets the number of UID slots reserved by a Label.
---@return integer
ugui.label_uids = function()
    return 1
end

---@param control Label
---@param data any
---@return ControlReturnValue
local function label_get_return_value(control, data)
    return {
        primary = nil,
        meta = {
            signal_change = ugui.signal_change_states.none,
        },
    }
end


local label_draw = function(control)
    local visual_state = ugui.get_visual_state(control)
    ugui.standard_styler.draw_rich_text({
        rectangle = assert(control.render_rect),
        align_x = control.align_x,
        align_y = control.align_y,
        text = control.text,
        color = control.color,
        visual_state = visual_state,
        plaintext = control.plaintext,
        font_name = control.font_name,
        font_size = control.font_size,
        wrap = control.wrap,
        fit = control.fit,
        clip = control.clip,
    })
end

---Places a Label.
---@param control Label The control table.
---@param fn fun()? A callback whose placed controls become children of the label.
---@return nil, Meta # Nothing.
ugui.label = function(control, fn)
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    ugui.internal.assert(type(control.color) == 'table', 'expected color to be table')
    ugui.internal.assert(type(control.font_size) == 'number' or control.font_size == nil, 'expected font_size to be number or nil')
    ugui.internal.assert(type(control.font_name) == 'string' or control.font_name == nil, 'expected font_name to be string or nil')
    ugui.internal.assert(type(control.align_x) == 'number' or control.align_x == nil, 'expected align_x to be number or nil')
    ugui.internal.assert(type(control.align_y) == 'number' or control.align_y == nil, 'expected align_y to be number or nil')
    ugui.internal.assert(type(control.wrap) == 'boolean' or control.wrap == nil, 'expected wrap to be boolean or nil')
    ugui.internal.assert(type(control.clip) == 'boolean' or control.clip == nil, 'expected clip to be boolean or nil')
    ugui.internal.assert(type(control.fit) == 'boolean' or control.fit == nil, 'expected fit to be boolean or nil')
    if control.hittestable == nil then
        control.hittestable = false
    end
    control.draw = control.draw or label_draw
    control.get_return_value = control.get_return_value or label_get_return_value
    local result = ugui.internal.control(control, 'label', fn)
    return result.primary, result.meta
end
