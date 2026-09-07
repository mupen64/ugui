--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local group = {
    name = 'tabcontrol',
    tests = {},
}

group.tests[#group.tests + 1] = {
    name = 'no_items_doesnt_crash',
    func = function(ctx)
        ugui.begin_frame({
            mouse_position = {
                x = 10,
                y = 10,
            },
            wheel = 0,
            key_events = {},
        })
        ugui.tabcontrol({
            uid = 1,
            rectangle = {
                x = 10,
                y = 10,
                width = 190,
                height = 25,
            },
        })
        ugui.end_frame()
        ctx.assert(true)
    end,
}

return group
