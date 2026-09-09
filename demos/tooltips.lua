--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('TooltipsDemo', function(enum_next)
    return {
        TooltipCombobox = enum_next(ugui.registry.combobox.uids()),
        TopButton = enum_next(ugui.registry.button.uids()),
        MiddleButton = enum_next(ugui.registry.button.uids()),
        LowerButton = enum_next(ugui.registry.button.uids()),
        BottomButton = enum_next(ugui.registry.button.uids()),
        FarButton = enum_next(ugui.registry.button.uids()),
    }
end)

emu.atdrawd2d(function()
    begin_frame()

    ugui.combobox({
        uid = UID.TooltipCombobox,
        rectangle = {x = 10, y = 10, width = 90, height = 20},
        items = {
            'Hello',
            'Hello',
            'Hello',
            'Hello',
            'Hello',
        },
        selected_index = 1,
        tooltip = 'i have a tooltip too wow',
    })

    ugui.button({
        uid = UID.TopButton,
        rectangle = {x = 0, y = 35, width = 800, height = 20},
        text = 'Hover Here',
        tooltip = 'Hello World!',
    })

    ugui.button({
        uid = UID.MiddleButton,
        rectangle = {x = 10, y = 60, width = 90, height = 20},
        text = 'Hover Here',
        tooltip = 'Voluptas culpa officia consequatur eveniet. Sint fugiat culpa rerum debitis. Et ea cupiditate nulla eius saepe minima. Aspernatur omnis ut amet incidunt sequi doloremque corrupti. Corrupti vero quae rerum est recusandae perferendis.',
    })

    ugui.button({
        uid = UID.LowerButton,
        rectangle = {x = 10, y = 90, width = 90, height = 20},
        text = 'Im boring',
    })

    ugui.button({
        uid = UID.BottomButton,
        rectangle = {x = 10, y = 120, width = 90, height = 20},
        is_enabled = false,
        text = 'nope',
        tooltip = '!!!',
    })

    ugui.button({
        uid = UID.FarButton,
        rectangle = {x = 700, y = 540, width = 90, height = 50},
        text = 'Hover Here',
        tooltip = 'Wow.',
    })

    end_frame()
end)
