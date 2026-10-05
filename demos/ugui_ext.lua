--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('UguiExtDemo', function(enum_next)
    return {
        SpinnerControl = enum_next(ugui.registry.spinner.uids()),
        TabControl = enum_next(1024),
        NumberInput = enum_next(ugui.registry.numberbox.uids()),
        Panel = enum_next(ugui.registry.panel.uids()),
    }
end)

local value = 5
local selected_index = 1

emu.atpaint(function()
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
            'DEFGHI',
        },
        selected_index = selected_index,
    }, function()
        ugui.panel({
            uid = UID.Panel,
            rectangle = {
                x = 0,
                y = 0,
                width = 100,
                height = 100,
            },
            fill = '#FF00FF55',
        })
    end)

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

    local p = painter.current()
    p:begin_path()
    p:rect({
        x = result.rectangle.x,
        y = result.rectangle.y,
        w = result.rectangle.width,
        h = result.rectangle.height,
    })
    p:fill('#FF000055')
end)
