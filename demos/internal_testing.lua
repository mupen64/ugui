--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('InternalTestingDemo', function(enum_next)
    return {
        TopLeftCombobox = enum_next(ugui.combobox_uids()),
        ContextMenu = enum_next(10000),
        OpenMenuButton = enum_next(ugui.button_uids()),
        SelectedItemsListbox = enum_next(ugui.listbox_uids()),
        LongItemsListbox = enum_next(ugui.listbox_uids()),
        TextInput = enum_next(ugui.textbox_uids()),
        BottomRightButton = enum_next(ugui.button_uids()),
        TopRightCombobox = enum_next(ugui.combobox_uids()),
        BottomRightCombobox = enum_next(ugui.combobox_uids()),
        TopItemsCombobox = enum_next(ugui.combobox_uids()),
        ColorPicker = enum_next(ugui.colorpicker_uids()),
        ColorPickerPreviewPanel = enum_next(ugui.panel_uids()),
        ColorPickerBackgroundButton = enum_next(ugui.button_uids()),
        CycleColorBandPositionButton = enum_next(ugui.button_uids()),
        ToggleColorPickerShapeButton = enum_next(ugui.button_uids()),
        OverlapButtonA = enum_next(ugui.button_uids()),
        OverlapButtonB = enum_next(ugui.button_uids()),
        SwapOverlapZIndexButton = enum_next(ugui.button_uids()),
    }
end)

local items = {}
for i = 1, 1000, 1 do
    items[#items + 1] = 'Item ' .. i
end
local mouse_wheel = 0
local initial_size = wgui.info()
local selected_index = 1
local selected_index_2 = 1
local text = 'a'
local picked_color = {r = 0, g = 0.5, b = 1, a = 1}
local band_positions = {'right', 'bottom', 'left', 'top'}
local band_position_index = 1
local colorpicker_shape = 'square'
local menu_open = false
local overlap_buttons_swapped = false
local menu_items = {
    {
        text = 'Normal item',
    },
    {
        text = 'Disabled item',
        enabled = false,
    },
    {
        text = 'Checkable item',
        checked = true,
    },
    {
        text = 'With subitems right here ok okok',
        items = {
            {
                text = 'Subitem #1',
            },
            {
                text = 'Subitem #2',
                checked = true,
            },
            {
                text = 'Subitem #3',
                items = {
                    {
                        text = 'Subitem #4',
                    },
                    {
                        text = 'Subitem #5',
                        checked = true,
                    },
                    {
                        text = 'Subitem #6',
                        enabled = false,
                        items = {
                            {
                                text = 'Should never appear',
                            },
                        },
                    },
                    {
                        text = 'Subitem #7',
                        items = {

                            {
                                text = 'Normal item',
                            },
                            {
                                text = 'Disabled item',
                                enabled = false,
                            },
                            {
                                text = 'Checkable item',
                                checked = true,
                            },
                            {
                                text = 'With subitems right here ok okok',
                                items = {
                                    {
                                        text = 'Subitem #1',
                                    },
                                    {
                                        text = 'Subitem #2',
                                        checked = true,
                                    },
                                    {
                                        text = 'Subitem #3',
                                        items = {
                                            {
                                                text = 'Subitem #4',
                                            },
                                            {
                                                text = 'Subitem #5',
                                                checked = true,
                                            },
                                            {
                                                text = 'Subitem #6',
                                                enabled = false,
                                                items = {
                                                    {
                                                        text = 'Should never appear',
                                                    },
                                                },
                                            },
                                            {
                                                text = 'Subitem #7',
                                            },
                                        },
                                    },
                                },
                            },
                        },
                    },
                },
            },
        },
    },
}

emu.atpaint(function()
    begin_frame()

    selected_index = ugui.combobox({
        uid = UID.TopLeftCombobox,
        rectangle = {
            x = 5,
            y = 5,
            width = 90,
            height = 20,
        },
        items = items,
        selected_index = selected_index,
    })

    if menu_open then
        local result = ugui.menu({
            uid = UID.ContextMenu,
            rectangle = {
                x = 50,
                y = 76,
            },
            items = menu_items,
            z_index = 1,
        })

        if result.dismissed then
            menu_open = false
        end

        if result.item ~= nil then
            menu_open = false
            text = result.item.text
            if result.item.checked ~= nil then
                result.item.checked = not result.item.checked
            end
            print('Chose ' .. result.item.text)
        end
    end

    if ugui.button({
            uid = UID.OpenMenuButton,
            rectangle = {
                x = 5,
                y = 55,
                width = 90,
                height = 20,
            },
            text = text,
        }) then
        menu_open = true
    end

    selected_index_2 = ugui.listbox({
        uid = UID.SelectedItemsListbox,
        is_enabled = true,
        rectangle = {
            x = 5,
            y = 80,
            width = 150,
            height = 83,
        },
        items = items,
        selected_index = selected_index_2,
        horizontal_scroll = false,
    })

    ugui.listbox({
        uid = UID.LongItemsListbox,
        is_enabled = true,
        rectangle = {
            x = 300,
            y = 80,
            width = 200,
            height = 300,
        },
        items = items,
    })

    text = ugui.textbox({
        uid = UID.TextInput,
        rectangle = {
            x = 5,
            y = 30,
            width = 140,
            height = 20,
        },
        text = text,
    })

    local overlap_button_a_z_index = overlap_buttons_swapped and 1 or 0
    local overlap_button_b_z_index = overlap_buttons_swapped and 0 or 1
    if ugui.button({
            uid = UID.SwapOverlapZIndexButton,
            rectangle = {x = 160, y = 175, width = 135, height = 24},
            text = 'Swap z-index order',
        }) then
        overlap_buttons_swapped = not overlap_buttons_swapped
    end
    if ugui.button({
            uid = UID.OverlapButtonA,
            rectangle = {x = 160, y = 210, width = 110, height = 52},
            text = string.format('A: z=%d', overlap_button_a_z_index),
            z_index = overlap_button_a_z_index,
        }) then
        print('Overlap button A clicked')
    end
    if ugui.button({
            uid = UID.OverlapButtonB,
            rectangle = {x = 185, y = 230, width = 110, height = 52},
            text = string.format('B: z=%d', overlap_button_b_z_index),
            z_index = overlap_button_b_z_index,
        }) then
        print('Overlap button B clicked')
    end

    if ugui.button({
            uid = UID.BottomRightButton,
            rectangle = {
                x = initial_size.width - 90,
                y = initial_size.height - 90,
                width = 200,
                height = 200,
            },
            text = 'offscreen click',
        }) then
        print(math.random())
    end

    selected_index = ugui.combobox({
        uid = UID.TopRightCombobox,
        rectangle = {
            x = 720,
            y = 10,
            width = 140,
            height = 20,
        },
        items = items,
        selected_index = selected_index,
    })

    ugui.combobox({
        uid = UID.BottomRightCombobox,
        rectangle = {
            x = initial_size.width - 90,
            y = initial_size.height - 250,
            width = 200,
            height = 30,
        },
        items = {'A', 'B', 'C'},
        selected_index = 1,
    })

    ugui.combobox({
        uid = UID.TopItemsCombobox,
        rectangle = {
            x = 300,
            y = 10,
            width = 200,
            height = 30,
        },
        items = {'A', 'B', 'C'},
        selected_index = 1,
    })

    if ugui.button({
            uid = UID.ColorPickerBackgroundButton,
            rectangle = {x = 515, y = 75, width = 170, height = 170},
            text = '',
            z_index = -1,
        }) then
        print('Background color picker button clicked')
    end

    picked_color = ugui.colorpicker({
        uid = UID.ColorPicker,
        rectangle = {x = 520, y = 80, width = 160, height = 160},
        color = picked_color,
        band_position = band_positions[band_position_index],
        shape = colorpicker_shape,
    })

    ugui.panel({
        uid = UID.ColorPickerPreviewPanel,
        rectangle = {x = 690, y = 80, width = 80, height = 160},
        fill = picked_color,
    })

    if ugui.button({
            uid = UID.CycleColorBandPositionButton,
            rectangle = {x = 520, y = 250, width = 250, height = 20},
            text = string.format('%s band: %s', colorpicker_shape == 'circle' and 'Value' or 'Hue',
                band_positions[band_position_index]),
        }) then
        band_position_index = band_position_index % #band_positions + 1
    end

    if ugui.button({
            uid = UID.ToggleColorPickerShapeButton,
            rectangle = {x = 520, y = 275, width = 250, height = 20},
            text = string.format('Picker shape: %s', colorpicker_shape),
        }) then
        colorpicker_shape = colorpicker_shape == 'square' and 'circle' or 'square'
    end

    end_frame()
end)
