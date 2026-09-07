--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local group = {
    name = 'menu',
    tests = {},
}

group.tests[#group.tests + 1] = {
    name = 'mouse_up_returns_correct_index',
    func = function(ctx)

    end,
}

group.tests[#group.tests + 1] = {
    name = 'click_outside_returns_dismiss',
    func = function(ctx)

    end,
}

return group
