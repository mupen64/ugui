--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Panel : UguiControl
---A non-interactive surface.

---Gets the number of UID slots reserved by a Panel.
---@return integer
ugui.panel_uids = function()
    return 1
end

---@param control Panel
---@param data any
---@return ControlReturnValue
local function panel_get_return_value(control, data)
    return {
        primary = nil,
        meta = {
            signal_change = ugui.signal_change_states.none,
        },
    }
end


---Places a Panel.
---@param control Panel The control table.
---@param fn fun()? A callback whose placed controls become children of the panel.
---@return nil, Meta # Nothing.
ugui.panel = function(control, fn)
    if control.hittestable == nil then
        control.hittestable = false
    end
    control.get_return_value = control.get_return_value or panel_get_return_value
    local result = ugui.internal.control(control, 'panel', fn)
    return result.primary, result.meta
end
