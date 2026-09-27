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
        FilledLabel = enum_next(ugui.registry.label.uids()),
        DashedLabel = enum_next(ugui.registry.label.uids()),
        SecondaryCombobox = enum_next(ugui.registry.combobox.uids()),
        ShortListbox = enum_next(ugui.registry.listbox.uids()),
        LongListbox = enum_next(ugui.registry.listbox.uids()),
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

emu.atpaint(function()
    begin_frame()

    if ugui.button({
            uid = UID.TopButton,
            rectangle = {x = 10, y = 10, width = 600, height = 400},
            text = 'Hello, world!',
        }) then
        print('1')
    end
    if ugui.button({
            uid = UID.MiddleButton,
            rectangle = {x = 80, y = 80, width = 100, height = 50},
            text = tostring(index),
        }) then
        index = index + 1
    end
    if ugui.button({
            uid = UID.BottomButton,
            rectangle = {x = 80, y = 140, width = 100, height = 30},
            text = 'Hello, world!',
            is_enabled = false,
        }) then
        print('3')
    end
    checked = ugui.toggle_button({
        uid = UID.CheckedToggleButton,
        rectangle = {x = 80, y = 200, width = 200, height = 50},
        text = 'Hello, world!',
        is_checked = checked,
    })
    text = ugui.textbox({
        uid = UID.TextInput,
        rectangle = {x = 20, y = 20, width = 100, height = 20},
        text = text,
    })
    position = ugui.joystick({
        uid = UID.LeftJoystick,
        rectangle = {x = 20, y = 200, width = 150, height = 150},
        position = position,
    })

    index = ugui.listbox({
        uid = UID.MainListbox,
        rectangle = {x = 20, y = 300, width = 120, height = 200},
        items = items,
        selected_index = index,
    })
    value = ugui.scrollbar({
        uid = UID.VerticalScrollbar,
        rectangle = {x = 230, y = 10, width = 20, height = 300},
        value = value,
        ratio = 0.2,
    })
    value = ugui.scrollbar({
        uid = UID.HorizontalScrollbar,
        rectangle = {x = 280, y = 10, width = 300, height = 20},
        value = value,
        ratio = 0.2,
    })
    index = ugui.combobox({
        uid = UID.MainCombobox,
        rectangle = {x = 200, y = 300, width = 160, height = 23},
        items = items,
        selected_index = index,
    })
    ugui.joystick({
        uid = UID.UpperJoystick,
        rectangle = {x = 200, y = 350, width = 150, height = 150},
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
        rectangle = {x = 355, y = 350, width = 150, height = 150},
        position = {
            x = math.sin(os.clock() / 2) * 50,
            y = math.cos(os.clock() / 2) * 50,
        },
    })
    index = ugui.carrousel_button({
        uid = UID.CarouselButton,
        rectangle = {x = 380, y = 300, width = 160, height = 23},
        items = items,
        selected_index = index,
    })

    num = ugui.numberbox({
        uid = UID.PositiveNumberbox,
        rectangle = {x = 350, y = 50, width = 160, height = 23},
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
        rectangle = {x = 350, y = 75, width = 160, height = 23},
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
        rectangle = {x = 350, y = 150, width = 160, height = 23},
        text = 'Hello World!',
        color = BreitbandGraphics.colors.black,
        font_name = 'Wingdings',
        font_size = 24,
    })
    ugui.label({
        uid = UID.StatusLabel,
        rectangle = {x = 350, y = 180, width = 160, height = 23},
        text = 'Hello World!',
        color = BreitbandGraphics.colors.black,
        font_name = 'Consolas',
        font_size = 24,
        hittestable = true,
    })
    ugui.label({
        uid = UID.FilledLabel,
        rectangle = {x = 535, y = 75, width = 170, height = 48},
        text = 'Filled + solid stroke',
        color = BreitbandGraphics.colors.black,
        font_name = 'Consolas',
        font_size = 14,
        fill = {r = 120, g = 200, b = 255, a = 220},
        stroke = {r = 20, g = 70, b = 150},
        stroke_style = {width = 4, join = 'round'},
        border_radius = {x = 12, y = 12},
        hittestable = false,
        fit = true
    })
    ugui.label({
        uid = UID.DashedLabel,
        rectangle = {x = 575, y = 105, width = 170, height = 48},
        text = 'Overlapping dashed stroke',
        color = BreitbandGraphics.colors.black,
        font_name = 'Consolas',
        font_size = 14,
        fill = {r = 255, g = 205, b = 110, a = 230},
        stroke = {r = 190, g = 45, b = 35},
        stroke_style = {width = 3, cap = 'round', dashes = {8, 4}},
        border_radius = {x = 18, y = 18},
        hittestable = false,
        fit = true
    })
    index = ugui.combobox({
        uid = UID.SecondaryCombobox,
        rectangle = {x = 350, y = 230, width = 160, height = 23},
        items = items,
        selected_index = index,
        editable = true,
    })
    ugui.listbox({
        uid = UID.ShortListbox,
        rectangle = {x = 560, y = 230, width = 160, height = 160},
        items = {},
        selected_index = 1,
    })
    ugui.listbox({
        uid = UID.LongListbox,
        rectangle = {x = 560, y = 360, width = 160, height = 160},
        items = {'a'},
        selected_index = nil,
    })
    end_frame()
end)
