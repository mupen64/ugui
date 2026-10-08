--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local UID = UIDProvider.allocate_once('RichtextDemo', function(enum_next)
    return {
        BackButton = enum_next(ugui.button_uids()),
        HorizontalAlignmentCombobox = enum_next(ugui.combobox_uids()),
        VerticalAlignmentCombobox = enum_next(ugui.combobox_uids()),
        PlaintextToggleButton = enum_next(ugui.toggle_button_uids()),
        RichTextListbox = enum_next(ugui.listbox_uids()),
        AnimatedFitLabel = enum_next(ugui.label_uids()),
        AnimatedPlaintextFitLabel = enum_next(ugui.label_uids()),
        AnimatedSimpleFitLabel = enum_next(ugui.label_uids()),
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

emu.atpaint(function()
    begin_frame()
    local p = painter.current()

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

    p:begin_path()
    p:rect({x = rect.x, y = rect.y, w = rect.width, h = rect.height})
    p:stroke('#FF0000', {width = 2})
    ugui.standard_styler.draw_rich_text({
        rectangle = rect,
        align_x = align_x,
        align_y = align_y,
        text = '[icon:arrow_up:#FF00FF]party time[icon:arrow_up:textbox.selection]',
        color = {r = 0, g = 0, b = 0},
        visual_state = ugui.visual_states.normal,
        plaintext = plaintext,
        wrap = true,
    })

    local time = os.clock()
    local fit_width = 80 + 280 * (0.5 + 0.5 * math.sin(time * 1.7 + math.sin(time * 0.31)))
    local fit_height = 15 + 205 * (0.5 + 0.5 * math.sin(time * 2.3 + math.sin(time * 0.47 + 1.2)))
    local fit_rectangle = {x = 350, y = 240, width = fit_width, height = fit_height}
    p:begin_path()
    p:rect({x = fit_rectangle.x, y = fit_rectangle.y, w = fit_rectangle.width, h = fit_rectangle.height})
    p:stroke('#FF0000', {width = 1})
    ugui.label({
        uid = UID.AnimatedFitLabel,
        rectangle = fit_rectangle,
        text = '[icon:arrow_left] Fit me! [icon:arrow_right]',
        color = {r = 0, g = 0, b = 0},
        font_size = 48,
        fit = true,
    })

    local plaintext_fit_width = 80 + 280 * (0.5 + 0.5 * math.sin(time * 1.1 + math.sin(time * 0.53 + 0.8)))
    local plaintext_fit_height = 15 + 205 * (0.5 + 0.5 * math.sin(time * 2.8 + math.sin(time * 0.37)))
    local plaintext_fit_rectangle = {x = 350, y = 360, width = plaintext_fit_width, height = plaintext_fit_height}
    p:begin_path()
    p:rect({x = plaintext_fit_rectangle.x, y = plaintext_fit_rectangle.y, w = plaintext_fit_rectangle.width, h = plaintext_fit_rectangle.height})
    p:stroke('#FF0000', {width = 1})
    ugui.label({
        uid = UID.AnimatedPlaintextFitLabel,
        rectangle = plaintext_fit_rectangle,
        text = '[icon:arrow_left] Plaintext fit [icon:arrow_right]',
        color = {r = 0, g = 0, b = 0},
        font_size = 48,
        plaintext = true,
        fit = true,
    })

    local simple_fit_width = 80 + 280 * (0.5 + 0.5 * math.sin(time * 2.1 + math.sin(time * 0.29 + 1.5)))
    local simple_fit_height = 15 + 205 * (0.5 + 0.5 * math.sin(time * 1.6 + math.sin(time * 0.61 + 0.4)))
    local simple_fit_rectangle = {x = 350, y = 480, width = simple_fit_width, height = simple_fit_height}
    p:begin_path()
    p:rect({x = simple_fit_rectangle.x, y = simple_fit_rectangle.y, w = simple_fit_rectangle.width, h = simple_fit_rectangle.height})
    p:stroke('#FF0000', {width = 1})
    ugui.label({
        uid = UID.AnimatedSimpleFitLabel,
        rectangle = simple_fit_rectangle,
        text = 'Simple text fit',
        color = {r = 0, g = 0, b = 0},
        font_size = 48,
        fit = true,
    })

    end_frame()
end)
