--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local path_root = debug.getinfo(1).source:sub(2):gsub('\\[^\\]+\\[^\\]+$', '\\') .. 'demos\\'
dofile(path_root .. 'base.lua')

local frame = 0
local rectangle = {
    x = 20,
    y = 20,
    width = 400,
    height = 30,
}

emu.atdrawd2d(function()
    begin_frame()

    frame = frame + 1
    for i = 1, 256, 1 do
        local text = string.format(
            '[icon:arrow_left]Rich text stress %d frame %d[icon:arrow_right]',
            i,
            frame
        )

        ugui.standard_styler.draw_rich_text(
            rectangle,
            BreitbandGraphics.alignment.start,
            BreitbandGraphics.alignment.start,
            text,
            BreitbandGraphics.colors.black,
            ugui.visual_states.normal
        )
    end

    end_frame()
end)
