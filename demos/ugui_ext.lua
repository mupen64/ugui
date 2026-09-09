--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('UguiExtDemo', function(enum_next)
    return {
        SpinnerControl = enum_next(ugui.registry.textbox.uids() + ugui.registry.button.uids() * 3),
        TabControl = enum_next(ugui.registry.toggle_button.uids() * 4),
        NumberInput = enum_next(ugui.registry.numberbox.uids()),
    }
end)

local value = 5
local selected_index = 1

emu.atdrawd2d(function()
    begin_frame()

    value = ugui.spinner({
        uid = UID.SpinnerControl,
        rectangle = {
            x = 5,
            y = 10,
            width = 190,
            height = 25,
        },
        value = value,
    })

    local result = ugui.tabcontrol({
        uid = UID.TabControl,
        rectangle = {
            x = 5,
            y = 40,
            width = 190,
            height = 200,
        },
        items = {
            'ABC',
            'DEFGHI',
            'JKL',
        },
        selected_index = selected_index,
    })

    value = ugui.numberbox({
        uid = UID.NumberInput,
        rectangle = {
            x = 5,
            y = 250,
            width = 190,
            height = 25,
        },
        value = value,
        places = 10,
    })

    selected_index = result.selected_index

    end_frame()
end)
