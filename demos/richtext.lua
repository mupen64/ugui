--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('RichtextDemo', function(enum_next)
    return {
        BackButton = enum_next(ugui.registry.button.uids()),
        HorizontalAlignmentCombobox = enum_next(ugui.registry.combobox.uids()),
        VerticalAlignmentCombobox = enum_next(ugui.registry.combobox.uids()),
        PlaintextToggleButton = enum_next(ugui.registry.toggle_button.uids()),
        RichTextListbox = enum_next(ugui.registry.listbox.uids()),
    }
end)

local align_x = 2
local align_y = 2
local plaintext = false

local alignments = {
    'Start [icon:arrow_left]',
    'Center [icon:arrow_up]',
    'End [icon:arrow_right]',
}

emu.atdrawd2d(function()
    begin_frame()

    ugui.button({
        uid = UID.BackButton,
        rectangle = {x = 20, y = 20, width = 100, height = 100},
        text = '[icon:arrow_left]Go Back',
        tooltip = 'In the [icon:arrow_up] middle',
        plaintext = plaintext,
    })

    align_x = ugui.combobox({
        uid = UID.HorizontalAlignmentCombobox,
        rectangle = {x = 200, y = 20, width = 90, height = 20},
        items = alignments,
        selected_index = align_x,
        plaintext = plaintext,
    })

    align_y = ugui.combobox({
        uid = UID.VerticalAlignmentCombobox,
        rectangle = {x = 200, y = 100, width = 90, height = 20},
        items = alignments,
        selected_index = align_y,
        plaintext = plaintext,
    })

    plaintext = ugui.toggle_button({
        uid = UID.PlaintextToggleButton,
        rectangle = {x = 200, y = 130, width = 90, height = 20},
        text = 'Plaintext',
        is_checked = plaintext,
        tooltip = "Whether the control's text content is drawn as plain text without rich rendering.",
    })

    ugui.listbox({
        uid = UID.RichTextListbox,
        rectangle = {x = 200, y = 160, width = 140, height = 300},
        items = {
            '[icon:arrow_up] Hello',
            '[icon:arrow_up] Hello',
            '[icon:arrow_up] Hello',
            '[icon:arrow_up] Hello',
            '[icon:arrow_up] Hello',
            '[icon:arrow_up] Hello',
            'ok[icon:arrow_right][icon:arrow_right]',
        },
        plaintext = plaintext,
        selected_index = 1,
    })

    local rect = {
        x = 350,
        y = 20,
        width = 200,
        height = 200,
    }

    BreitbandGraphics.draw_rectangle(rect, BreitbandGraphics.colors.red, 2)
    ugui.standard_styler.draw_rich_text(rect, align_x, align_y, '[icon:arrow_up:#FF00FF]party time[icon:arrow_up:textbox.selection]', BreitbandGraphics.colors.black, ugui.visual_states.normal, plaintext)

    end_frame()
end)
