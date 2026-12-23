--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiButton : UguiControl
---@field public text UguiRichText The text displayed on the button.
---A button which can be clicked.

---@param control UguiButton
---@param data any
---@return boolean
---@return UguiMeta
local function button_get_return_value(control, data)
    local pressed = ugui.internal.clicked_control == control._uid

    data.signal_change = ugui.internal.process_signal_changes(data.signal_change, pressed)

    return pressed, {signal_change = data.signal_change}
end


local function draw_button_content(control, visual_state)
    ugui.standard_styler.draw_raised_frame(control, visual_state)
    ugui.standard_styler.draw_rich_text({
        rectangle = control._render_rect,
        text = control.text,
        color = ugui.standard_styler.params.button.text[visual_state],
        wrap = false,
        clip = true,
    })
end

local function button_draw(control)
    draw_button_content(control, ugui.get_visual_state(control))
end

---Places a UguiButton.
---@param control UguiButton The control table.
---@param fn fun()? A callback whose placed controls become children of the button.
---@return boolean, UguiMeta # Whether the button has been pressed.
ugui.button = function(control, fn)
    ugui.internal.assert(type(control.text) == 'string', 'expected text to be string')
    control.draw = control.draw or button_draw
    control.get_return_value = control.get_return_value or button_get_return_value
    return ugui.internal.control(control, 'button', fn)
end
