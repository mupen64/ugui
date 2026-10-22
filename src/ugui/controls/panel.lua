--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiPanel : UguiControl
---A non-interactive surface.

ugui.internal.register_validator('UguiPanel', function(control)
    ugui.internal.validate('UguiControl', control)
end)


---Places a UguiPanel.
---@param control UguiPanel The control table.
---@param fn fun()? A callback whose placed controls become children of the panel.
---@return nil, UguiMeta # Nothing.
function ugui.panel(control, fn)
    ugui.internal.validate('UguiPanel', control)
    local result = ugui.internal.control(control, 'panel', fn)
    return result.primary, result.meta
end
