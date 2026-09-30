--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('LabelDemo', function(enum_next)
    return {
        Title = enum_next(ugui.registry.label.uids()),
        Subtitle = enum_next(ugui.registry.label.uids()),
        AlignmentExamples = enum_next(ugui.registry.label.uids() * 9),
        DefaultSettingsLabel = enum_next(ugui.registry.label.uids()),
        LargeRedLabel = enum_next(ugui.registry.label.uids()),
        WingdingsLabel = enum_next(ugui.registry.label.uids()),
        RichTextLabel = enum_next(ugui.registry.label.uids()),
        PlainTextLabel = enum_next(ugui.registry.label.uids()),
        ClippedLabel = enum_next(ugui.registry.label.uids()),
        WrappedLabel = enum_next(ugui.registry.label.uids()),
        UnwrappedLabel = enum_next(ugui.registry.label.uids()),
    }
end)

local alignment = {start = 'left', center = 'center', ['end'] = 'right'}
local black = {r = 0, g = 0, b = 0}
local blue = {r = 30, g = 90, b = 180}
local red = {r = 190, g = 45, b = 45}
local green = {r = 30, g = 130, b = 70}
local gray = {r = 120, g = 120, b = 120}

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

    label(UID.Title, {x = 20, y = 25, width = 580, height = 28}, 'Label control configurations', {
        color = blue,
        font_size = 22,
        align_x = alignment.start,
    })
    label(UID.Subtitle, {x = 20, y = 53, width = 580, height = 20},
        'Lorem ipsum dolor sit amet, consectetur adipiscing elit.', {
            color = gray,
            font_size = 13,
            align_x = alignment.start,
            align_y = alignment.start,
        })

    local columns = {
        {name = 'start', value = alignment.start, x = 20},
        {name = 'center', value = alignment.center, x = 210},
        {name = 'end', value = alignment['end'], x = 400},
    }
    local rows = {
        {name = 'start', value = alignment.start, y = 95},
        {name = 'center', value = alignment.center, y = 145},
        {name = 'end', value = alignment['end'], y = 195},
    }

    local uid = UID.AlignmentExamples
    for _, row in ipairs(rows) do
        for _, column in ipairs(columns) do
            label(uid, {x = column.x, y = row.y, width = 180, height = 42},
                row.name .. ', ' .. column.name, {
                    color = green,
                    font_size = 15,
                    font_name = 'Consolas',
                    align_x = column.value,
                    align_y = row.value,
                })
            uid = uid + 1
        end
    end

    label(UID.DefaultSettingsLabel, {x = 20, y = 260, width = 180, height = 35}, 'Default settings', {
        color = black,
    })
    label(UID.LargeRedLabel, {x = 210, y = 260, width = 180, height = 35}, 'Large red text', {
        color = red,
        font_size = 24,
        align_x = alignment.start,
    })
    label(UID.WingdingsLabel, {x = 400, y = 260, width = 180, height = 35}, 'Wingdings font', {
        color = blue,
        font_name = 'Wingdings',
        font_size = 20,
    })

    label(UID.RichTextLabel, {x = 20, y = 315, width = 370, height = 45},
        '[icon:arrow_right:#1E5AB4] Rich text with an icon', {
            color = black,
            font_size = 18,
            align_x = alignment.start,
            align_y = alignment.start,
        })
    label(UID.PlainTextLabel, {x = 400, y = 315, width = 180, height = 45},
        '[icon:arrow_right] Plain text', {
            color = black,
            font_size = 18,
            plaintext = true,
            align_x = alignment.start,
            align_y = alignment.start,
        })

    label(UID.ClippedLabel, {x = 20, y = 385, width = 175, height = 45},
        'clip = true: this deliberately long line is cut at the label rectangle.', {
            color = red,
            font_size = 14,
            clip = true,
            align_x = alignment.start,
            align_y = alignment.start,
        })
    label(UID.WrappedLabel, {x = 210, y = 385, width = 175, height = 45},
        'wrap = true: this deliberately long line wraps inside the rectangle.', {
            color = blue,
            font_size = 14,
            plaintext = true,
            wrap = true,
            align_x = alignment.start,
            align_y = alignment.start,
        })
    label(UID.UnwrappedLabel, {x = 400, y = 385, width = 180, height = 45},
        'wrap = false: this long line is not wrapped.', {
            color = gray,
            font_size = 14,
            wrap = false,
            align_x = alignment.start,
            align_y = alignment.start,
        })

    end_frame()
end)
