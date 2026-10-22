--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class UguiPanel : UguiControl
---A non-interactive surface.

---Places a UguiPanel.
---@param control UguiPanel The control table.
---@param fn fun()? A callback whose placed controls become children of the panel.
---@return nil, UguiMeta # Nothing.
ugui.panel = function(control, fn)
    if control.hittestable == nil then
        control.hittestable = false
    end

    local result = ugui.internal.control(control, 'panel', fn)
    return result.primary, result.meta
end
