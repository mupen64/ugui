--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local instance_count = 100
local panel_depth = 10
local menu_items = {
    {text = 'menu item 1'},
    {text = 'menu item 2'},
}
local tab_items = {'tab 1', 'tab 2'}
local list_items = {'item 1', 'item 2', 'item 3'}


local UID = UIDProvider.allocate_once('StressTestDemo', function(enum_next)
    return {
        NestedPanels = enum_next(ugui.panel_uids() * panel_depth),
        Buttons = enum_next(ugui.button_uids() * instance_count),
        CarrouselButtons = enum_next(ugui.carrousel_button_uids() * instance_count),
        Comboboxes = enum_next(ugui.combobox_uids() * instance_count),
        Joysticks = enum_next(ugui.joystick_uids() * instance_count),
        Labels = enum_next(ugui.label_uids() * instance_count),
        Listboxes = enum_next(ugui.listbox_uids() * instance_count),
        Menus = enum_next(256 * instance_count),
        Numberboxes = enum_next(ugui.numberbox_uids() * instance_count),
        Panels = enum_next(ugui.panel_uids() * instance_count),
        Scrollbars = enum_next(ugui.scrollbar_uids() * instance_count),
        Spinners = enum_next(ugui.spinner_uids() * instance_count),
        Tabcontrols = enum_next(ugui.tabcontrol_uids({
            uid = 0,
            rectangle = {x = 0, y = 0, width = 0, height = 0},
            items = tab_items,
            selected_index = 1,
        }) * instance_count),
        Textboxes = enum_next(ugui.textbox_uids() * instance_count),
        ToggleButtons = enum_next(ugui.toggle_button_uids() * instance_count),
        Trackbars = enum_next(ugui.trackbar_uids() * instance_count),
    }
end)

local control_builders = {
    {
        first_uid = UID.Buttons,
        uid_count = ugui.button_uids,
        place = function(uid, index, rectangle)
            ugui.button({uid = uid, rectangle = rectangle, text = string.format('B%02d', index)})
        end,
    },
    {
        first_uid = UID.CarrouselButtons,
        uid_count = ugui.carrousel_button_uids,
        place = function(uid, index, rectangle)
            ugui.carrousel_button({
                uid = uid,
                rectangle = rectangle,
                items = {'left', 'right'},
                selected_index = index % 2 + 1,
            })
        end,
    },
    {
        first_uid = UID.Comboboxes,
        uid_count = ugui.combobox_uids,
        place = function(uid, index, rectangle)
            ugui.combobox({
                uid = uid,
                rectangle = rectangle,
                items = list_items,
                selected_index = index % #list_items + 1,
            })
        end,
    },
    {
        first_uid = UID.Joysticks,
        uid_count = ugui.joystick_uids,
        place = function(uid, index, rectangle)
            ugui.joystick({
                uid = uid,
                rectangle = rectangle,
                position = {x = 0, y = 0},
                mag = 0,
            })
        end,
    },
    {
        first_uid = UID.Labels,
        uid_count = ugui.label_uids,
        place = function(uid, index, rectangle)
            ugui.label({
                uid = uid,
                rectangle = rectangle,
                text = string.format('label_%02d', index),
                color = {r = 0, g = 0, b = 0},
            })
        end,
    },
    {
        first_uid = UID.Listboxes,
        uid_count = ugui.listbox_uids,
        place = function(uid, index, rectangle)
            ugui.listbox({
                uid = uid,
                rectangle = rectangle,
                items = list_items,
                selected_index = index % #list_items + 1,
            })
        end,
    },
    {
        first_uid = UID.Menus,
        uid_count = 256,
        place = function(uid, index, rectangle)
            ugui.menu({uid = uid, rectangle = rectangle, items = menu_items})
        end,
    },
    {
        first_uid = UID.Numberboxes,
        uid_count = ugui.numberbox_uids,
        place = function(uid, index, rectangle)
            ugui.numberbox({uid = uid, rectangle = rectangle, value = index, places = 2, show_negative = true})
        end,
    },
    {
        first_uid = UID.Panels,
        uid_count = ugui.panel_uids,
        place = function(uid, index, rectangle)
            ugui.panel({uid = uid, rectangle = rectangle})
        end,
    },
    {
        first_uid = UID.Scrollbars,
        uid_count = ugui.scrollbar_uids,
        place = function(uid, index, rectangle)
            ugui.scrollbar({uid = uid, rectangle = rectangle, value = 0.5, ratio = 0.35})
        end,
    },
    {
        first_uid = UID.Spinners,
        uid_count = ugui.spinner_uids,
        place = function(uid, index, rectangle)
            ugui.spinner({
                uid = uid,
                rectangle = rectangle,
                value = index,
                increment = 1,
                minimum_value = 0,
                maximum_value = 99,
            })
        end,
    },
    {
        first_uid = UID.Tabcontrols,
        uid_count = function()
            return ugui.tabcontrol_uids({
                uid = 0,
                rectangle = {x = 0, y = 0, width = 0, height = 0},
                items = tab_items,
                selected_index = 1,
            })
        end,
        place = function(uid, index, rectangle)
            ugui.tabcontrol({uid = uid, rectangle = rectangle, items = tab_items, selected_index = 1})
        end,
    },
    {
        first_uid = UID.Textboxes,
        uid_count = ugui.textbox_uids,
        place = function(uid, index, rectangle)
            ugui.textbox({uid = uid, rectangle = rectangle, text = string.format('text_%02d', index)})
        end,
    },
    {
        first_uid = UID.ToggleButtons,
        uid_count = ugui.toggle_button_uids,
        place = function(uid, index, rectangle)
            ugui.toggle_button({
                uid = uid,
                rectangle = rectangle,
                text = string.format('T%02d', index),
                is_checked = index % 2 == 0,
            })
        end,
    },
    {
        first_uid = UID.Trackbars,
        uid_count = ugui.trackbar_uids,
        place = function(uid, index, rectangle)
            ugui.trackbar({uid = uid, rectangle = rectangle, value = 0.5})
        end,
    },
}

local function place_controls(width, height)
    local columns = 10
    local rows = math.ceil(instance_count / columns)
    local x_step = math.max(1, (width - 120 - 8) / (columns - 1))
    local y_step = math.max(1, (height - 60) / math.max(1, rows - 1))

    for builder_index = 1, #control_builders do
        local builder = control_builders[builder_index]
        local uid_count = type(builder.uid_count) == 'function' and builder.uid_count() or builder.uid_count
        for index = 1, instance_count do
            local column = (index - 1) % columns
            local row = math.floor((index - 1) / columns)
            local rectangle = {
                x = 4 + column * x_step,
                y = 4 + row * y_step,
                width = math.min(120, x_step + 24),
                height = 52,
            }
            builder.place(builder.first_uid + (index - 1) * uid_count, index, rectangle)
        end
    end
end

local function place_nested_panels(level, width, height)
    if level > panel_depth then
        place_controls(width, height)
        return
    end

    local inset = 2
    local panel_width = math.max(1, width - inset * 2)
    local panel_height = math.max(1, height - inset * 2)
    ugui.panel({
        uid = UID.NestedPanels + (level - 1) * ugui.panel_uids(),
        rectangle = {x = inset, y = inset, width = panel_width, height = panel_height},
        clip_children = true,
    }, function()
        place_nested_panels(level + 1, panel_width, panel_height)
    end)
end

emu.atpaint(function()
    begin_frame()

    local window_size = wgui.info()
    place_nested_panels(1, window_size.width, window_size.height - 23)

    end_frame()
end)
