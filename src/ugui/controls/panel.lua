--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class Panel : Control
---A non-interactive surface.

---@type ControlRegistryEntry
ugui.registry.panel = {
    uids = function() return 1 end,
    hittestable = function() return false end,
    ---@param control Panel
    validate = function(control)
    end,
    ---@param control Panel
    ---@return ControlReturnValue
    logic = function(control, data)
        return {
            primary = nil,
            meta = {
                signal_change = ugui.signal_change_states.none,
            },
        }
    end,
    ---@param control Panel
    draw = function(control)
    end,
}

---Places a Panel.
---@param control Panel The control table.
---@return nil, Meta # Nothing.
ugui.panel = function(control)
    local result = ugui.control(control, 'panel')
    return result.primary, result.meta
end
