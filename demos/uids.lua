--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('UidsDemo', function(enum_next)
    return {
        DescriptionLabel = enum_next(ugui.registry.label.uids() * 28),
    }
end)

local alignment = {start = 'left', center = 'center', ['end'] = 'right'}
local black = {r = 0, g = 0, b = 0}
local blue = {r = 30, g = 90, b = 180}
local gray = {r = 120, g = 120, b = 120}
local light_blue = {r = 190, g = 215, b = 240}
local light_green = {r = 195, g = 230, b = 205}

local menu_sample_items = {
    {text = 'Item'},
    {text = 'Submenu', items = {{text = 'Nested'}}},
}

local function build_rows()
    local rows = {}

    for _, type in ipairs({
        'label', 'button', 'toggle_button', 'carrousel_button', 'textbox', 'joystick',
        'trackbar', 'scrollbar', 'numberbox', 'listbox', 'combobox', 'menu',
    }) do
        local entry = ugui.registry[type]
        local control = type == 'menu' and {items = menu_sample_items} or nil

        rows[#rows + 1] = {
            type = type,
            uids = entry.uids(control),
        }
    end

    return rows
end

local function label(uid, rectangle, text, options)
    options = options or {}
    options.uid = uid
    options.rectangle = rectangle
    options.text = text
    options.color = options.color or black
    ugui.label(options)
end

emu.atpaint(function()
    begin_frame()
    local p = painter.current()

    local header_y = 10
    label(UID.DescriptionLabel, {x = 10, y = header_y, width = 160, height = 22}, 'Type', {
        color = gray,
        font_size = 14,
        font_name = 'Consolas',
        align_x = alignment.start,
        align_y = alignment.center,
    })
    label(UID.DescriptionLabel + 1, {x = 180, y = header_y, width = 60, height = 22}, 'UIDs', {
        color = gray,
        font_size = 14,
        font_name = 'Consolas',
        align_x = alignment.start,
        align_y = alignment.center,
    })
    label(UID.DescriptionLabel + 2, {x = 250, y = header_y, width = 320, height = 22}, 'Reserved slots', {
        color = gray,
        font_size = 14,
        font_name = 'Consolas',
        align_x = alignment.start,
        align_y = alignment.center,
    })

    local rows = build_rows()
    local row_height = 26
    local slot_size = 18
    local slot_gap = 4

    local uid = UID.DescriptionLabel + 3
    for i, row in ipairs(rows) do
        local y = header_y + 30 + (i - 1) * row_height

        label(uid, {x = 10, y = y, width = 160, height = slot_size}, row.type, {
            color = black,
            font_size = 14,
            font_name = 'Consolas',
            align_x = alignment.start,
            align_y = alignment.center,
        })
        label(uid + row.uids, {x = 180, y = y, width = 60, height = slot_size}, tostring(row.uids), {
            color = blue,
            font_size = 14,
            font_name = 'Consolas',
            align_x = alignment.start,
            align_y = alignment.center,
        })

        for slot = 1, row.uids, 1 do
            local is_self = slot == 1
            p:begin_path()
            p:rect({
                x = 250 + (slot - 1) * (slot_size + slot_gap),
                y = y,
                w = slot_size,
                h = slot_size,
            })
            p:fill(is_self and light_green or light_blue)
        end

        uid = uid + row.uids + ugui.registry.label.uids()
    end

    local legend_y = header_y + 30 + #rows * row_height + 10

    p:begin_path()
    p:rect({x = 250, y = legend_y + 3, w = 12, h = 12})
    p:fill(light_green)
    p:begin_path()
    p:rect({x = 270, y = legend_y + 3, w = 12, h = 12})
    p:fill(light_blue)
    label(uid, {x = 288, y = legend_y, width = 300, height = 20},
        'the control itself, owned child controls', {
            color = gray,
            font_size = 13,
            align_x = alignment.start,
            align_y = alignment.start,
        })

    end_frame()
end)
