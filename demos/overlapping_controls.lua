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
        CenterAlignedTextInput = enum_next(ugui.registry.textbox.uids()),
        EndAlignedTextInput = enum_next(ugui.registry.textbox.uids()),
        LeftJoystick = enum_next(ugui.registry.joystick.uids()),
        MainListbox = enum_next(ugui.registry.listbox.uids()),
        CustomDrawButton = enum_next(ugui.registry.button.uids()),
        VerticalScrollbar = enum_next(ugui.registry.scrollbar.uids()),
        HorizontalScrollbar = enum_next(ugui.registry.scrollbar.uids()),
        MainCombobox = enum_next(ugui.registry.combobox.uids()),
        UpperJoystick = enum_next(ugui.registry.joystick.uids()),
        LowerJoystick = enum_next(ugui.registry.joystick.uids()),
        BluePanel = enum_next(ugui.registry.panel.uids()),
        DashedPanel = enum_next(ugui.registry.panel.uids()),
        ImagePanel = enum_next(ugui.registry.panel.uids()),
        CarouselButton = enum_next(ugui.registry.carrousel_button.uids()),
        PositiveNumberbox = enum_next(ugui.registry.numberbox.uids()),
        NegativeNumberbox = enum_next(ugui.registry.numberbox.uids()),
        HeaderLabel = enum_next(ugui.registry.label.uids()),
        StatusLabel = enum_next(ugui.registry.label.uids()),
        FilledLabel = enum_next(ugui.registry.label.uids()),
        DashedLabel = enum_next(ugui.registry.label.uids()),
        RepeatXLabel = enum_next(ugui.registry.label.uids()),
        RepeatYLabel = enum_next(ugui.registry.label.uids()),
        CoverLabel = enum_next(ugui.registry.label.uids()),
        ContainLabel = enum_next(ugui.registry.label.uids()),
        RepeatLabel = enum_next(ugui.registry.label.uids()),
        PainterImageLabel = enum_next(ugui.registry.label.uids()),
        NineSliceLabel = enum_next(ugui.registry.label.uids()),
        SecondaryCombobox = enum_next(ugui.registry.combobox.uids()),
        ShortListbox = enum_next(ugui.registry.listbox.uids()),
        LongListbox = enum_next(ugui.registry.listbox.uids()),
        MovingPanel = enum_next(ugui.registry.panel.uids()),
        MovingLabel = enum_next(ugui.registry.label.uids()),
        MovingButton = enum_next(ugui.registry.button.uids()),
        MovingButtonLabel = enum_next(ugui.registry.label.uids()),
        MovingInnerButton = enum_next(ugui.registry.button.uids()),
        EnableTestPanel = enum_next(ugui.registry.panel.uids()),
        EnableTestOuterButton = enum_next(ugui.registry.button.uids()),
        EnableTestInnerButton = enum_next(ugui.registry.button.uids()),
        EnableTestToggleButton = enum_next(ugui.registry.button.uids()),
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
local background_painter_image = assert(painter.load_image(path_root .. '..\\assets\\ugui.png'))
local broadband_image = assert(painter.load_image(path_root .. '..\\assets\\breitbandgraphics.png'))
local nineslice_image = assert(painter.load_image(path_root .. 'res\\ninesliced.png'))
local black = {r = 0, g = 0, b = 0}
local enable_test_outer_button = true

for i = 1, 100, 1 do
    items[#items + 1] = 'Item ' .. i .. ' - abcdefghijkl'
end

emu.atpaint(function()
    begin_frame()
    local p = painter.current()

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
        rectangle = {x = 20, y = 20, width = 200, height = 40},
        text = text,
        styler_mixin = {font_size = 24},
    })
    text = ugui.textbox({
        uid = UID.CenterAlignedTextInput,
        rectangle = {x = 20, y = 65, width = 200, height = 40},
        text = text,
        text_x_align = ugui.alignment.center,
        styler_mixin = {font_size = 24},
    })
    text = ugui.textbox({
        uid = UID.EndAlignedTextInput,
        rectangle = {x = 20, y = 110, width = 200, height = 40},
        text = text,
        text_x_align = ugui.alignment['end'],
        styler_mixin = {font_size = 24},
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
        opacity = math.sin(os.clock()) + 1,
    })
    if ugui.button({
            uid = UID.CustomDrawButton,
            rectangle = {x = 20, y = 515, width = 180, height = 70},
            text = 'What fun!',
            draw = function(control)
                local p = painter.current()
                local rect = control.rectangle
                local state = ugui.get_visual_state(control)
                local pressed = state == ugui.visual_states.active
                local scale = pressed and 0.96 or state == ugui.visual_states.hovered and 1.02 or 1

                p:save()
                p:translate(rect.x + rect.width / 2, rect.y + rect.height / 2)
                p:scale(scale, scale)
                p:translate(-(rect.x + rect.width / 2), -(rect.y + rect.height / 2))

                p:begin_path()
                p:round_rect({x = rect.x, y = rect.y + 5, w = rect.width, h = rect.height}, 14)
                p:fill('#29205B')

                p:begin_path()
                p:round_rect({x = rect.x, y = rect.y, w = rect.width, h = rect.height - 5}, 14)
                p:fill({
                    type = 'linear_gradient',
                    x0 = rect.x,
                    y0 = rect.y,
                    x1 = rect.x + rect.width,
                    y1 = rect.y + rect.height,
                    stops = {
                        {offset = 0, color = '#FF4FA3'},
                        {offset = 0.52, color = '#8B5CF6'},
                        {offset = 1, color = '#20D9D2'},
                    },
                })
                p:stroke(state == ugui.visual_states.hovered and '#FFFFFF' or '#FFD5F0', {width = 2})

                p:begin_path()
                p:circle({x = rect.x + 15, y = rect.y + 15, w = 9, h = 9})
                p:fill('#FFF176')
                p:begin_path()
                p:circle({x = rect.x + rect.width - 25, y = rect.y + 22, w = 13, h = 13})
                p:fill('#8BFFF4')
                p:restore()
            end,
        }) then
        print('Custom-drawn button clicked')
    end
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
    ugui.panel({
        uid = UID.BluePanel,
        rectangle = {x = 200, y = 515, width = 95, height = 68},
        fill = {r = 225, g = 239, b = 255},
        stroke = {r = 45, g = 100, b = 175},
        stroke_style = {width = 3, join = 'round'},
        border_radius = {x = 12, y = 12},
    })
    ugui.panel({
        uid = UID.DashedPanel,
        rectangle = {x = 305, y = 515, width = 95, height = 68},
        fill = {r = 245, g = 235, b = 255},
        stroke = {r = 125, g = 75, b = 170},
        stroke_style = {width = 3, cap = 'round', dashes = {6, 3}},
        border_radius = {x = 6, y = 6},
    })
    ugui.panel({
        uid = UID.ImagePanel,
        rectangle = {x = 410, y = 515, width = 95, height = 68},
        fill = {r = 230, g = 248, b = 237},
        background_image = background_painter_image,
        background_repeat = 'no-repeat',
        background_position = {x = 29, y = 16},
        background_size = {x = 36, y = 36},
        stroke = {r = 55, g = 125, b = 80},
        stroke_style = {width = 3, join = 'round'},
        border_radius = {x = 12, y = 12},
    })

    local moving_x = 20 + (math.sin(os.clock()) + 1) * 160
    local moving_y = 610
    ugui.panel({
        uid = UID.MovingPanel,
        rectangle = {x = moving_x, y = moving_y, width = 160, height = 58},
        fill = {r = 225, g = 239, b = 255},
        stroke = {r = 45, g = 100, b = 175},
        stroke_style = {width = 2},
        border_radius = {x = 8, y = 8},
    }, function()
        ugui.label({
            uid = UID.MovingLabel,
            rectangle = {x = 8, y = 16, width = 62, height = 26},
            text = string.format('x: %.0f', moving_x),
            color = black,
            hittestable = false,
        })
        if ugui.button({
                uid = UID.MovingButton,
                rectangle = {x = 78, y = 14, width = 72, height = 30},
                text = '',
                clip_children = true,
            }, function()
                ugui.label({
                    uid = UID.MovingButtonLabel,
                    rectangle = {x = 4, y = 3, width = 30, height = 24},
                    text = 'in',
                    color = black,
                    hittestable = false,
                })
                if ugui.button({
                        uid = UID.MovingInnerButton,
                        rectangle = {x = 38, y = -20, width = 30, height = 48},
                        text = '+',
                    }) then
                    print('Nested child button clicked')
                end
            end) then
            print('Nested moving button clicked')
        end
    end)
    ugui.panel({
        uid = UID.EnableTestPanel,
        rectangle = {x = 250, y = 610, width = 360, height = 76},
        fill = {r = 245, g = 245, b = 230},
        stroke = {r = 100, g = 100, b = 70},
        stroke_style = {width = 2},
        border_radius = {x = 8, y = 8},
        styler_mixin = {
            font_size = 20
        }
    }, function()
        if ugui.button({
                uid = UID.EnableTestOuterButton,
                rectangle = {x = 10, y = 13, width = 170, height = 50},
                text = 'Outer button',
                is_enabled = enable_test_outer_button,
            }, function()
                if ugui.button({
                        uid = UID.EnableTestInnerButton,
                        rectangle = {x = 12, y = 10, width = 145, height = 30},
                        text = 'Nested button',
                    }) then
                    print('Nested button clicked')
                end
            end) then
            print('Outer button clicked')
        end

        if ugui.button({
                uid = UID.EnableTestToggleButton,
                rectangle = {x = 190, y = 23, width = 155, height = 30},
                text = enable_test_outer_button and 'Disable outer' or 'Enable outer',
            }) then
            enable_test_outer_button = not enable_test_outer_button
        end
    end)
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
        styler_mixin = {
            monospace_font_name = 'Wingdings',
        },
    })
    p:begin_path()
    p:text(tostring(num), {x = 515, y = 50, w = 999, h = 23}, {
        family = ugui.standard_styler.params.font_name,
        size = ugui.standard_styler.params.font_size,
        align_x = 'left',
        align_y = 'center',
    })
    p:fill('#000000')
    num2 = ugui.numberbox({
        uid = UID.NegativeNumberbox,
        rectangle = {x = 350, y = 75, width = 160, height = 23},
        value = num2,
        places = 4,
        show_negative = true,
    })
    p:begin_path()
    p:text(tostring(num2), {x = 515, y = 75, w = 999, h = 23}, {
        family = ugui.standard_styler.params.font_name,
        size = ugui.standard_styler.params.font_size,
        align_x = 'left',
        align_y = 'center',
    })
    p:fill('#000000')
    ugui.label({
        uid = UID.HeaderLabel,
        rectangle = {x = 350, y = 150, width = 160, height = 23},
        text = 'Hello World!',
        color = black,
        font_name = 'Wingdings',
        font_size = 24,
    })
    ugui.label({
        uid = UID.StatusLabel,
        rectangle = {x = 350, y = 180, width = 160, height = 23},
        text = 'Hello World!',
        color = black,
        font_name = 'Consolas',
        font_size = 24,
        hittestable = true,
    })
    ugui.label({
        uid = UID.FilledLabel,
        rectangle = {x = 535, y = 25, width = 170, height = 48},
        text = 'Image background',
        color = black,
        font_name = 'Consolas',
        font_size = 14,
        fill = {r = 205, g = 235, b = 255},
        background_image = broadband_image,
        background_repeat = 'no-repeat',
        background_position = {x = 128, y = 5},
        background_size = {x = 30, y = 30},
        stroke = {r = 20, g = 70, b = 150},
        stroke_style = {width = 4, join = 'round'},
        border_radius = {x = 12, y = 12},
        hittestable = false,
        fit = true,
    })
    ugui.label({
        uid = UID.DashedLabel,
        rectangle = {x = 575, y = 55, width = 170, height = 48},
        text = 'Overlapping dashed stroke',
        color = black,
        font_name = 'Consolas',
        font_size = 14,
        fill = {r = 255, g = 225, b = 175},
        background_image = path_root .. '..\\assets\\ugui.png',
        background_repeat = 'repeat',
        background_size = {x = 24, y = 24},
        stroke = {r = 190, g = 45, b = 35},
        stroke_style = {width = 3, cap = 'round', dashes = {8, 4}},
        border_radius = {x = 18, y = 18},
        hittestable = false,
        fit = true,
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
    ugui.label({
        uid = UID.RepeatXLabel,
        rectangle = {x = 535, y = 380, width = 180, height = 36},
        text = 'repeat-x + positioned',
        color = black,
        font_name = 'Consolas',
        font_size = 12,
        fill = {r = 220, g = 240, b = 255},
        background_image = path_root .. '..\\assets\\ugui.png',
        background_repeat = 'repeat-x',
        background_position = {x = 8, y = 2},
        background_size = {x = 20, y = 20},
        border_radius = {x = 6, y = 6},
        hittestable = false,
        fit = true,
    })
    ugui.label({
        uid = UID.RepeatYLabel,
        rectangle = {x = 535, y = 424, width = 180, height = 36},
        text = 'repeat-y + positioned',
        color = black,
        font_name = 'Consolas',
        font_size = 12,
        fill = {r = 255, g = 238, b = 205},
        background_image = path_root .. '..\\assets\\ugui.png',
        background_repeat = 'repeat-y',
        background_position = {x = 140, y = 4},
        background_size = {x = 20, y = 20},
        border_radius = {x = 6, y = 6},
        hittestable = false,
        fit = true,
    })
    ugui.label({
        uid = UID.CoverLabel,
        rectangle = {x = 535, y = 468, width = 180, height = 36},
        text = 'background-size: cover',
        color = black,
        font_name = 'Consolas',
        font_size = 12,
        fill = {r = 235, g = 220, b = 255, a = 190},
        background_image = path_root .. '..\\assets\\ugui.png',
        background_repeat = 'no-repeat',
        background_size = 'cover',
        border_radius = {x = 6, y = 6},
        hittestable = false,
        fit = true,
    })
    ugui.label({
        uid = UID.ContainLabel,
        rectangle = {x = 535, y = 512, width = 180, height = 36},
        text = 'background-size: contain',
        color = black,
        font_name = 'Consolas',
        font_size = 12,
        fill = {r = 220, g = 255, b = 225, a = 190},
        background_image = path_root .. '..\\assets\\ugui.png',
        background_repeat = 'no-repeat',
        background_size = 'contain',
        border_radius = {x = 6, y = 6},
        hittestable = false,
        fit = true,
    })
    ugui.label({
        uid = UID.RepeatLabel,
        rectangle = {x = 535, y = 556, width = 180, height = 36},
        text = 'background-repeat: repeat',
        color = black,
        font_name = 'Consolas',
        font_size = 12,
        fill = {r = 230, g = 235, b = 255, a = 190},
        background_image = path_root .. '..\\assets\\ugui.png',
        background_repeat = 'repeat',
        background_size = {x = 24, y = 24},
        border_radius = {x = 6, y = 6},
        hittestable = false,
        fit = true,
    })
    ugui.label({
        uid = UID.PainterImageLabel,
        rectangle = {x = 535, y = 600, width = 180, height = 36},
        text = 'PainterImage object',
        color = black,
        font_name = 'Consolas',
        font_size = 12,
        fill = {r = 225, g = 245, b = 235},
        background_image = broadband_image,
        background_repeat = 'no-repeat',
        background_position = {x = 0, y = 0},
        background_size = {x = 36, y = 36},
        border_radius = {x = 6, y = 6},
        hittestable = false,
        fit = true,
    })
    ugui.label({
        uid = UID.NineSliceLabel,
        rectangle = {x = 535, y = 644, width = 180, height = 56},
        text = 'Nine-slice background',
        color = black,
        font_name = 'Consolas',
        font_size = 12,
        fill = {r = 245, g = 245, b = 245},
        background_image = nineslice_image,
        background_nineslice_source = {x = 0, y = 0, w = 32, h = 32},
        background_nineslice_center = {x = 15, y = 15, w = 2, h = 2},
        hittestable = false,
        fit = true,
    })
    end_frame()
end)
