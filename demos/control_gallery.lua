--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('ControlGalleryDemo', function(enum_next)
    return {
        EnabledButton = enum_next(ugui.registry.button.uids()),
        DisabledButton = enum_next(ugui.registry.button.uids()),
        EnabledTextbox = enum_next(ugui.registry.textbox.uids()),
        DisabledTextbox = enum_next(ugui.registry.textbox.uids()),
        EnabledCombobox = enum_next(ugui.registry.combobox.uids()),
        DisabledCombobox = enum_next(ugui.registry.combobox.uids()),
        EnabledTrackbar = enum_next(ugui.registry.trackbar.uids()),
        DisabledTrackbar = enum_next(ugui.registry.trackbar.uids()),
        EnabledListbox = enum_next(ugui.registry.listbox.uids()),
        DisabledListbox = enum_next(ugui.registry.listbox.uids()),
        EnabledJoystick = enum_next(ugui.registry.joystick.uids()),
        DisabledJoystick = enum_next(ugui.registry.joystick.uids()),
    }
end)

emu.atdrawd2d(function()
    begin_frame()

    ugui.button({
        uid = UID.EnabledButton,
        rectangle = {
            x = 0,
            y = 10,
            width = 90,
            height = 30,
        },
        text = 'Test',
    })

    if (ugui.button({
            uid = UID.DisabledButton,
            is_enabled = false,
            rectangle = {
                x = 100,
                y = 10,
                width = 90,
                height = 30,
            },
            text = 'Test',
        })) then
        print('a')
    end

    ugui.textbox({
        uid = UID.EnabledTextbox,
        rectangle = {
            x = 0,
            y = 50,
            width = 90,
            height = 30,
        },
        text = 'Test',
    })

    ugui.textbox({
        uid = UID.DisabledTextbox,
        is_enabled = false,
        rectangle = {
            x = 100,
            y = 50,
            width = 90,
            height = 30,
        },
        text = 'Test',
    })

    ugui.combobox({
        uid = UID.EnabledCombobox,
        rectangle = {
            x = 0,
            y = 90,
            width = 90,
            height = 30,
        },
        items = {
            'Test',
        },
        selected_index = 1,
    })

    ugui.combobox({
        uid = UID.DisabledCombobox,
        is_enabled = false,
        rectangle = {
            x = 100,
            y = 90,
            width = 90,
            height = 30,
        },
        items = {
            'Test',
        },
        selected_index = 1,
    })

    value = ugui.trackbar({
        uid = UID.EnabledTrackbar,
        rectangle = {
            x = 0,
            y = 130,
            width = 90,
            height = 30,
        },
        value = value,
    })

    ugui.trackbar({
        uid = UID.DisabledTrackbar,
        is_enabled = false,
        rectangle = {
            x = 100,
            y = 130,
            width = 90,
            height = 30,
        },
        value = value,
    })


    ugui.listbox({
        uid = UID.EnabledListbox,
        rectangle = {
            x = 0,
            y = 170,
            width = 90,
            height = 30,
        },
        selected_index = 1,
        items = {
            'Test',
            'Item',
        },
    })

    ugui.listbox({
        uid = UID.DisabledListbox,
        is_enabled = false,
        rectangle = {
            x = 100,
            y = 170,
            width = 90,
            height = 30,
        },
        selected_index = 1,
        items = {
            'Test',
            'Item',
        },
    })

    ugui.joystick({
        uid = UID.EnabledJoystick,
        rectangle = {
            x = 0,
            y = 210,
            width = 90,
            height = 90,
        },
        position = {
            x = 0,
            y = 0.5,
        },
        mag = 0,
    })

    ugui.joystick({
        uid = UID.DisabledJoystick,
        is_enabled = false,
        rectangle = {
            x = 100,
            y = 210,
            width = 90,
            height = 90,
        },
        position = {
            x = 1,
            y = 0.5,
        },
        mag = 0,
    })

    end_frame()
end)
