--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('OverlappingControlsDemo', function(enum_next)
    return {
        TopButton = enum_next(ugui.registry.button.uids()),
        MiddleButton = enum_next(ugui.registry.button.uids()),
        BottomButton = enum_next(ugui.registry.button.uids()),
        CheckedToggleButton = enum_next(ugui.registry.toggle_button.uids()),
        TextInput = enum_next(ugui.registry.textbox.uids()),
        LeftJoystick = enum_next(ugui.registry.joystick.uids()),
        MainListbox = enum_next(ugui.registry.listbox.uids()),
        VerticalScrollbar = enum_next(ugui.registry.scrollbar.uids()),
        HorizontalScrollbar = enum_next(ugui.registry.scrollbar.uids()),
        MainCombobox = enum_next(ugui.registry.combobox.uids()),
        UpperJoystick = enum_next(ugui.registry.joystick.uids()),
        LowerJoystick = enum_next(ugui.registry.joystick.uids()),
        CarouselButton = enum_next(ugui.registry.carrousel_button.uids()),
        PositiveNumberbox = enum_next(ugui.registry.numberbox.uids()),
        NegativeNumberbox = enum_next(ugui.registry.numberbox.uids()),
        HeaderLabel = enum_next(ugui.registry.label.uids()),
        StatusLabel = enum_next(ugui.registry.label.uids()),
        SecondaryCombobox = enum_next(ugui.registry.combobox.uids()),
        ShortListbox = enum_next(ugui.registry.listbox.uids()),
        LongListbox = enum_next(ugui.registry.listbox.uids()),
        EmojiButton = enum_next(ugui.registry.button.uids()),
        LargeButton = enum_next(ugui.registry.button.uids()),
        TopLeftNestedButton = enum_next(ugui.registry.button.uids()),
        TopCenterNestedButton = enum_next(ugui.registry.button.uids()),
        TopRightNestedButton = enum_next(ugui.registry.button.uids()),
        BottomLeftNestedButton = enum_next(ugui.registry.button.uids()),
        BottomCenterNestedButton = enum_next(ugui.registry.button.uids()),
        BottomRightNestedButton = enum_next(ugui.registry.button.uids()),
        LeftCenterNestedButton = enum_next(ugui.registry.button.uids()),
        RightCenterNestedButton = enum_next(ugui.registry.button.uids()),
        CenterNestedButton = enum_next(ugui.registry.button.uids()),
        SmoothNestedButton = enum_next(ugui.registry.button.uids()),
        DisabledLargeButton = enum_next(ugui.registry.button.uids()),
        HalfWidthNestedButton = enum_next(ugui.registry.button.uids()),
        HalfHeightNestedButton = enum_next(ugui.registry.button.uids()),
    }
end)

local checked = true
local text = 'Hello World!'
local position = {x = 0, y = 0}
local value = 0.5
local items = {}
local index = 1
local num = 50
local num2 = -50

for i = 1, 100, 1 do
    items[#items + 1] = 'Item ' .. i
end

ugui.DEBUG = true

emu.atdrawd2d(function()
    begin_frame()

    if ugui.button({
            uid = UID.TopButton,
            margin = '10px 10px',
            size = '600px 400px',
            text = 'Hello, world!',
        }) then
        print('1')
    end
    if ugui.button({
            uid = UID.MiddleButton,
            margin = string.format('%.0fpx %.0fpx', 80 + math.sin(os.clock() * 5) * 10, 80 + math.cos(os.clock() * 5) * 10),
            size = '100px 50px',
            text = tostring(index),
        }, function()
            ugui.button({
                uid = UID.EmojiButton,
                margin = '10px 10px',
                size = '20px 20px',
                text = '😀',
            })
        end) then
        index = index + 1
    end
    if ugui.button({
            uid = UID.BottomButton,
            margin = '80px 140px',
            size = '100px 30px',
            text = 'Hello, world!',
            is_enabled = false,
        }) then
        print('3')
    end
    checked = ugui.toggle_button({
        uid = UID.CheckedToggleButton,
        margin = '80px 200px',
        size = '200px 50px',
        text = 'Hello, world!',
        is_checked = checked,
    })
    text = ugui.textbox({
        uid = UID.TextInput,
        margin = '20px 20px',
        size = '100px 20px',
        text = text,
    })
    position = ugui.joystick({
        uid = UID.LeftJoystick,
        margin = '20px 200px',
        size = '150px 150px',
        position = position,
    })

    index = ugui.listbox({
        uid = UID.MainListbox,
        margin = '20px 300px',
        size = '120px 200px',
        items = items,
        selected_index = index,
    })
    value = ugui.scrollbar({
        uid = UID.VerticalScrollbar,
        margin = '230px 10px',
        size = '20px 300px',
        value = value,
        ratio = 0.2,
    })
    value = ugui.scrollbar({
        uid = UID.HorizontalScrollbar,
        margin = '280px 10px',
        size = '300px 20px',
        value = value,
        ratio = 0.2,
    })
    index = ugui.combobox({
        uid = UID.MainCombobox,
        margin = '200px 300px',
        size = '160px 23px',
        items = items,
        selected_index = index,
    })
    ugui.joystick({
        uid = UID.UpperJoystick,
        margin = '200px 350px',
        size = '150px 150px',
        position = {
            x = math.sin(os.clock() / 2) * 50,
            y = math.cos(os.clock() / 2) * 50,
        },
        styler_mixin = {
            joystick = {
                tip_size = 50,
            },
        },
    })
    ugui.joystick({
        uid = UID.LowerJoystick,
        margin = '355px 350px',
        size = '150px 150px',
        position = {
            x = math.sin(os.clock() / 2) * 50,
            y = math.cos(os.clock() / 2) * 50,
        },
    })
    index = ugui.carrousel_button({
        uid = UID.CarouselButton,
        margin = '380px 300px',
        size = '160px 23px',
        items = items,
        selected_index = index,
    })

    num = ugui.numberbox({
        uid = UID.PositiveNumberbox,
        margin = '350px 50px',
        size = '160px 23px',
        value = num,
        places = 4,
    })
    BreitbandGraphics.draw_text2({
        rectangle = {x = 515, y = 50, width = 999, height = 23},
        align_x = BreitbandGraphics.alignment.start,
        text = tostring(num),
        color = BreitbandGraphics.colors.black,
        font_name = ugui.standard_styler.params.font_name,
        font_size = ugui.standard_styler.params.font_size,
    })
    num2 = ugui.numberbox({
        uid = UID.NegativeNumberbox,
        margin = '350px 75px',
        size = '160px 23px',
        value = num2,
        places = 4,
        show_negative = true,
    })
    BreitbandGraphics.draw_text2({
        rectangle = {x = 515, y = 75, width = 999, height = 23},
        align_x = BreitbandGraphics.alignment.start,
        text = tostring(num2),
        color = BreitbandGraphics.colors.black,
        font_name = ugui.standard_styler.params.font_name,
        font_size = ugui.standard_styler.params.font_size,
    })
    ugui.label({
        uid = UID.HeaderLabel,
        margin = '350px 150px',
        size = '160px 23px',
        text = 'Hello World!',
        color = BreitbandGraphics.colors.black,
        font_name = 'Wingdings',
        font_size = 24,
    })
    ugui.label({
        uid = UID.StatusLabel,
        margin = '350px 180px',
        size = '160px 23px',
        text = 'Hello World!',
        color = BreitbandGraphics.colors.black,
        font_name = 'Consolas',
        font_size = 24,
        hittestable = true,
    })
    index = ugui.combobox({
        uid = UID.SecondaryCombobox,
        margin = '350px 230px',
        size = '160px 23px',
        items = items,
        selected_index = index,
        editable = true,
    })
    ugui.listbox({
        uid = UID.ShortListbox,
        margin = '560px 230px',
        size = '160px 160px',
        items = {},
        selected_index = 1,
    })
    ugui.listbox({
        uid = UID.LongListbox,
        margin = '560px 360px',
        size = '160px 160px',
        items = {'a'},
        selected_index = nil,
    })
    if ugui.button({
            uid = UID.LargeButton,
            margin = '620px 10px',
            size = '200px 200px',
            text = '',
        }, function()
            ugui.button({
                uid = UID.TopLeftNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'top left',
            })
            ugui.button({
                uid = UID.TopCenterNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'top center',
                align = '0.5 0',
            })
            ugui.button({
                uid = UID.TopRightNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'top right',
                align = '1 0',
            })
            ugui.button({
                uid = UID.BottomLeftNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'bottom left',
                align = '0 1',
            })
            ugui.button({
                uid = UID.BottomCenterNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'bottom center',
                align = '0.5 1',
            })
            ugui.button({
                uid = UID.BottomRightNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'bottom right',
                align = '1 1',
            })
            ugui.button({
                uid = UID.LeftCenterNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'left center',
                align = '0 0.5',
            })
            ugui.button({
                uid = UID.RightCenterNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'right center',
                align = '1 0.5',
            })
            ugui.button({
                uid = UID.CenterNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'center',
                align = '0.5',
            })
            ugui.button({
                uid = UID.SmoothNestedButton,
                margin = '0px 0px',
                size = '50px 23px',
                text = 'smooth',
                align = (math.sin(os.clock() * 2) + 1) / 2 .. ' ' .. (math.cos(os.clock() * 2) + 1) / 2,
            })
        end) then
        index = index + 1
    end
    if ugui.button({
            uid = UID.DisabledLargeButton,
            margin = '650px 220px',
            size = '200px',
            text = '',
            is_enabled = false,
        }, function()
            ugui.button({
                uid = UID.HalfWidthNestedButton,
                text = 'half width',
                size = '0.5 23px',
            })
            ugui.button({
                uid = UID.HalfHeightNestedButton,
                text = 'half\nheight',
                size = '23px 0.5',
                align = '0.5 1',
            })
        end) then
        index = index + 1
    end
    end_frame()
end)
