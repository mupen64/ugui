--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Panel : UguiControl
---A non-interactive surface.

ugui.internal.register_validator('Panel', function(control)
    ugui.internal.validate('UguiControl', control)
end)


---Places a Panel.
---@param control Panel The control table.
---@param fn fun()? A callback whose placed controls become children of the panel.
---@return nil, Meta # Nothing.
function ugui.panel(control, fn)
    ugui.internal.validate('Panel', control)
    local result = ugui.internal.control(control, 'panel', fn)
    return result.primary, result.meta
end
