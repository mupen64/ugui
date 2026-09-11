--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-2.0-or-later
--

-- Lifted API from https://github.com/mupen64/mupen64-rr-lua with unused parts trimmed.
-- If you wish to run ugui without Mupen64, you must implement this API yourself.

---@meta

wgui = {}
d2d = {}
clipboard = {}
emu = {}
input = {}

Mupen = {
    _VERSION = '1.5.0-2',
    _URL = 'https://github.com/mupen64/mupen64-rr-lua',
    _DESCRIPTION = 'Mupen64 Lua Scripting API',
    _LICENSE = 'GPL-2',

    ---@alias VKeycode integer
    ---A virtual keycode.

    ---@enum VKeycodes
    -- A complete enum of Windows Virtual-Key codes.
    VKeycodes = {
        -- Mouse Buttons
        VK_LBUTTON = 0x01,  -- Left mouse button
        VK_RBUTTON = 0x02,  -- Right mouse button
        VK_CANCEL = 0x03,   -- Control-break processing
        VK_MBUTTON = 0x04,  -- Middle mouse button
        VK_XBUTTON1 = 0x05, -- X1 mouse button
        VK_XBUTTON2 = 0x06, -- X2 mouse button
        -- 0x07 Reserved

        -- Editing/Navigation
        VK_BACK = 0x08,   -- Backspace key
        VK_TAB = 0x09,    -- Tab key
        -- 0x0A–0x0B Reserved
        VK_CLEAR = 0x0C,  -- Clear key
        VK_RETURN = 0x0D, -- Enter key
        -- 0x0E–0x0F Unassigned

        -- Modifier and Lock Keys
        VK_SHIFT = 0x10,   -- Shift key
        VK_CONTROL = 0x11, -- Ctrl key
        VK_MENU = 0x12,    -- Alt (Menu) key
        VK_PAUSE = 0x13,   -- Pause key
        VK_CAPITAL = 0x14, -- Caps Lock key

        -- IME and Language
        VK_KANA = 0x15,    -- IME Kana mode
        VK_HANGUL = 0x15,  -- IME Hangul mode (same value)
        VK_IME_ON = 0x16,  -- IME On
        VK_JUNJA = 0x17,   -- IME Junja mode
        VK_FINAL = 0x18,   -- IME final mode
        VK_HANJA = 0x19,   -- IME Hanja mode
        VK_KANJI = 0x19,   -- IME Kanji mode (same value)
        VK_IME_OFF = 0x1A, -- IME Off

        -- Navigation/System
        VK_ESCAPE = 0x1B,     -- Esc key
        VK_CONVERT = 0x1C,    -- IME Convert
        VK_NONCONVERT = 0x1D, -- IME Non-convert
        VK_ACCEPT = 0x1E,     -- IME Accept
        VK_MODECHANGE = 0x1F, -- IME Mode change request
        VK_SPACE = 0x20,      -- Spacebar
        VK_PRIOR = 0x21,      -- Page Up
        VK_NEXT = 0x22,       -- Page Down
        VK_END = 0x23,        -- End
        VK_HOME = 0x24,       -- Home
        VK_LEFT = 0x25,       -- Left arrow
        VK_UP = 0x26,         -- Up arrow
        VK_RIGHT = 0x27,      -- Right arrow
        VK_DOWN = 0x28,       -- Down arrow
        VK_SELECT = 0x29,     -- Select key
        VK_PRINT = 0x2A,      -- Print key
        VK_EXECUTE = 0x2B,    -- Execute key
        VK_SNAPSHOT = 0x2C,   -- Print Screen key
        VK_INSERT = 0x2D,     -- Insert key
        VK_DELETE = 0x2E,     -- Delete key
        VK_HELP = 0x2F,       -- Help key

        -- Number Keys (0–9)
        VK_0 = 0x30, -- '0' key
        VK_1 = 0x31, -- '1' key
        VK_2 = 0x32, -- '2' key
        VK_3 = 0x33, -- '3' key
        VK_4 = 0x34, -- '4' key
        VK_5 = 0x35, -- '5' key
        VK_6 = 0x36, -- '6' key
        VK_7 = 0x37, -- '7' key
        VK_8 = 0x38, -- '8' key
        VK_9 = 0x39, -- '9' key
        -- 0x3A–0x40 Undefined

        -- Letter Keys (A–Z)
        VK_A = 0x41, -- A key
        VK_B = 0x42, -- B key
        VK_C = 0x43, -- C key
        VK_D = 0x44, -- D key
        VK_E = 0x45, -- E key
        VK_F = 0x46, -- F key
        VK_G = 0x47, -- G key
        VK_H = 0x48, -- H key
        VK_I = 0x49, -- I key
        VK_J = 0x4A, -- J key
        VK_K = 0x4B, -- K key
        VK_L = 0x4C, -- L key
        VK_M = 0x4D, -- M key
        VK_N = 0x4E, -- N key
        VK_O = 0x4F, -- O key
        VK_P = 0x50, -- P key
        VK_Q = 0x51, -- Q key
        VK_R = 0x52, -- R key
        VK_S = 0x53, -- S key
        VK_T = 0x54, -- T key
        VK_U = 0x55, -- U key
        VK_V = 0x56, -- V key
        VK_W = 0x57, -- W key
        VK_X = 0x58, -- X key
        VK_Y = 0x59, -- Y key
        VK_Z = 0x5A, -- Z key

        -- Windows/Apps Keys
        VK_LWIN = 0x5B,  -- Left Windows key
        VK_RWIN = 0x5C,  -- Right Windows key
        VK_APPS = 0x5D,  -- Applications key
        -- 0x5E Reserved
        VK_SLEEP = 0x5F, -- Computer Sleep key

        -- Numeric Keypad
        VK_NUMPAD0 = 0x60,   -- Numpad 0
        VK_NUMPAD1 = 0x61,   -- Numpad 1
        VK_NUMPAD2 = 0x62,   -- Numpad 2
        VK_NUMPAD3 = 0x63,   -- Numpad 3
        VK_NUMPAD4 = 0x64,   -- Numpad 4
        VK_NUMPAD5 = 0x65,   -- Numpad 5
        VK_NUMPAD6 = 0x66,   -- Numpad 6
        VK_NUMPAD7 = 0x67,   -- Numpad 7
        VK_NUMPAD8 = 0x68,   -- Numpad 8
        VK_NUMPAD9 = 0x69,   -- Numpad 9
        VK_MULTIPLY = 0x6A,  -- Numpad *
        VK_ADD = 0x6B,       -- Numpad +
        VK_SEPARATOR = 0x6C, -- Separator key
        VK_SUBTRACT = 0x6D,  -- Numpad –
        VK_DECIMAL = 0x6E,   -- Numpad .
        VK_DIVIDE = 0x6F,    -- Numpad /

        -- Function Keys
        VK_F1 = 0x70,
        VK_F2 = 0x71,
        VK_F3 = 0x72,
        VK_F4 = 0x73,
        VK_F5 = 0x74,
        VK_F6 = 0x75,
        VK_F7 = 0x76,
        VK_F8 = 0x77,
        VK_F9 = 0x78,
        VK_F10 = 0x79,
        VK_F11 = 0x7A,
        VK_F12 = 0x7B,
        VK_F13 = 0x7C,
        VK_F14 = 0x7D,
        VK_F15 = 0x7E,
        VK_F16 = 0x7F,
        VK_F17 = 0x80,
        VK_F18 = 0x81,
        VK_F19 = 0x82,
        VK_F20 = 0x83,
        VK_F21 = 0x84,
        VK_F22 = 0x85,
        VK_F23 = 0x86,
        VK_F24 = 0x87,
        -- 0x88–0x8F Reserved

        -- Lock Keys & OEM
        VK_NUMLOCK = 0x90, -- Num Lock
        VK_SCROLL = 0x91,  -- Scroll Lock
        -- 0x92–0x96 OEM specific
        -- 0x97–0x9F Unassigned

        -- Extended Modifiers
        VK_LSHIFT = 0xA0,   -- Left Shift
        VK_RSHIFT = 0xA1,   -- Right Shift
        VK_LCONTROL = 0xA2, -- Left Ctrl
        VK_RCONTROL = 0xA3, -- Right Ctrl
        VK_LMENU = 0xA4,    -- Left Alt
        VK_RMENU = 0xA5,    -- Right Alt

        -- Multimedia & Browser Keys (extended range)
        VK_BROWSER_BACK = 0xA6,        -- Browser Back
        VK_BROWSER_FORWARD = 0xA7,     -- Browser Forward
        VK_BROWSER_REFRESH = 0xA8,     -- Browser Refresh
        VK_BROWSER_STOP = 0xA9,        -- Browser Stop
        VK_BROWSER_SEARCH = 0xAA,      -- Browser Search
        VK_BROWSER_FAVORITES = 0xAB,   -- Browser Favorites
        VK_BROWSER_HOME = 0xAC,        -- Browser Home
        VK_VOLUME_MUTE = 0xAD,         -- Volume Mute
        VK_VOLUME_DOWN = 0xAE,         -- Volume Down
        VK_VOLUME_UP = 0xAF,           -- Volume Up
        VK_MEDIA_NEXT_TRACK = 0xB0,    -- Media Next Track
        VK_MEDIA_PREV_TRACK = 0xB1,    -- Media Previous Track
        VK_MEDIA_STOP = 0xB2,          -- Media Stop
        VK_MEDIA_PLAY_PAUSE = 0xB3,    -- Media Play/Pause
        VK_LAUNCH_MAIL = 0xB4,         -- Launch Mail
        VK_LAUNCH_MEDIA_SELECT = 0xB5, -- Media Select
        VK_LAUNCH_APP1 = 0xB6,         -- Launch App1
        VK_LAUNCH_APP2 = 0xB7,         -- Launch App2
        -- 0xB8–0xB9 Reserved

        -- OEM Specific and Other
        VK_OEM_1 = 0xBA,      -- ';:' key
        VK_OEM_PLUS = 0xBB,   -- '+' key
        VK_OEM_COMMA = 0xBC,  -- ',' key
        VK_OEM_MINUS = 0xBD,  -- '-' key
        VK_OEM_PERIOD = 0xBE, -- '.' key
        VK_OEM_2 = 0xBF,      -- '/?' key
        VK_OEM_3 = 0xC0,      -- '`~' key
        -- 0xC1–0xD7 Reserved
        -- 0xD8–0xDA Unassigned
        VK_OEM_4 = 0xDB, -- '[{' key
        VK_OEM_5 = 0xDC, -- '\|' key
        VK_OEM_6 = 0xDD, -- ']}' key
        VK_OEM_7 = 0xDE, -- '\''/'"' key
        VK_OEM_8 = 0xDF, -- Miscellaneous
        -- 0xE0 Reserved
        -- 0xE1 OEM specific
        VK_OEM_102 = 0xE2,    -- Angle bracket or backslash (RT 102-key)
        VK_PROCESSKEY = 0xE5, -- IME Process key
        -- 0xE6 OEM specific
        VK_PACKET = 0xE7,     -- Unicode packet key
        -- 0xE8 Unassigned
        -- 0xE9–0xF5 OEM specific
        VK_ATTN = 0xF6,      -- Attn key
        VK_CRSEL = 0xF7,     -- CRSEL key
        VK_EXSEL = 0xF8,     -- EXSEL key
        VK_EREOF = 0xF9,     -- Erase EOF key
        VK_PLAY = 0xFA,      -- Play key
        VK_ZOOM = 0xFB,      -- Zoom key
        VK_NONAME = 0xFC,    -- Reserved
        VK_PA1 = 0xFD,       -- PA1 key
        VK_OEM_CLEAR = 0xFE, -- Clear key
    },
}

---@class KeyEventArgs
---@field keycode VKeycode? The virtual keycode, if the event is a key event.
---@field ctrl boolean Whether the Ctrl key is held down.
---@field alt boolean Whether the Alt key is held down.
---@field shift boolean Whether the Shift key is held down.
---@field meta boolean Whether the Meta key is held down.
---@field pressed boolean? Whether the key was pressed or released, if the event is a key event.
---@field text string? The typed character, if the event is a char event and the key corresponds to a character.
---@field repeat boolean Whether the event is a repeat event (i.e. the key is being held down and this event is firing multiple times).

-- Global Functions
--#region

---Prints a value to the lua console.
---
---The data is formatted using the [inspect.lua library](https://github.com/kikito/inspect.lua).
---@param data any The data to print to the console.
---@return nil
function print(data) end

--#endregion

-- emu functions
--#region

---Similar to `emu.atvi`, but for d2d and wgui drawing commands.
---Drawing functions from both the d2d and wgui namespaces will work here, but it's recommended to put wgui drawcalls into the `emu.atupdatescreen` callback for efficiency and compatibility reasons.
---If `unregister` is set to true, the function `f` will no longer be called when this event occurs, but it will error if you never registered the function.
---@param f fun(): nil The function to be called after every VI frame.
---@param unregister boolean? If true, then unregister the function `f`.
---@return nil
function emu.atdrawd2d(f, unregister) end

---Calls the function `f` when the script is stopped.
---If `unregister` is set to true, the function `f` will no longer be called when this event occurs, but it will error if you never registered the function.
---@param f fun(): nil The function to be called when the script is stopped.
---@param unregister boolean? If true, then unregister the function `f`.
---@return nil
function emu.atstop(f, unregister) end

---Defines a handler function that is called when a window receives a message.
---The only message that can be received is WM_MOUSEWHEEL for compatibility.
---All other functionality as been deprecated.
---The message data is given to the function in 4 parameters.
---If `unregister` is set to true, the function `f` will no longer be called when this event occurs, but it will error if you never registered the function.
---@param f fun(a: integer, b: integer, c: integer, d: integer): nil The function to be called when a window message is received. a: wnd, b: msg, c: wParam, d: lParam.
---@param unregister boolean? If true, then unregister the function `f`.
---@return nil
function emu.atwindowmessage(f, unregister) end

---Calls the function `f` when a keyboard event happens.
---Keyboard presses that trigger hotkeys take priority over this event.
---If `unregister` is set to true, the function `f` will no longer be called when this event occurs, but it will error if you never registered the function.
---@param f fun(args: KeyEventArgs): nil The function to be called when a keyboard event happens.
---@param unregister boolean? If true, then unregister the function `f`.
---@return nil
function emu.atkey(f, unregister) end

--#endregion

-- wgui functions
--#region

---Returns the current width and height of the mupen window in a table.
---@return {width: integer, height: integer}
function wgui.info() end

--#endregion

-- d2d functions
--#region

---An opaque handle to a Direct2D solid color brush, as returned by [d2d.create_brush](lua://d2d.create_brush).
---@alias brush integer

---@class D2DColor
---@field r number The red component of the color in the range [0, 1].
---@field g number The green component of the color in the range [0, 1].
---@field b number The blue component of the color in the range [0, 1].
---@field a number The alpha component of the color in the range [0, 1].

---@class D2DDrawImageParams
---@field identifier integer The identifier of the image to draw, as returned by [d2d.load_image](lua://d2d.load_image).
---@field destx1 integer The x-coordinate of the top-left corner of the destination rectangle.
---@field desty1 integer The y-coordinate of the top-left corner of the destination rectangle.
---@field destx2 integer? The x-coordinate of the bottom-right corner of the destination rectangle. If `nil`, `destx1` plus the natural width of the image is assumed.
---@field desty2 integer? The y-coordinate of the bottom-right corner of the destination rectangle. If `nil`, `desty1` plus the natural height of the image is assumed.
---@field srcx1 integer? The x-coordinate of the top-left corner of the source rectangle. If `nil`, `0` is assumed.
---@field srcy1 integer? The y-coordinate of the top-left corner of the source rectangle. If `nil`, `0` is assumed.
---@field srcx2 integer? The x-coordinate of the bottom-right corner of the source rectangle. If `nil`, `srcx1` plus the natural width of the image is assumed.
---@field srcy2 integer? The y-coordinate of the bottom-right corner of the source rectangle. If `nil`, `srcy1` plus the natural height of the image is assumed.
---@field color D2DColor? The color to tint the image with. The RGB components are treated as multipliers, and the alpha component is treated as the opacity. If `nil`, the image is drawn without tinting.
---@field interpolation integer? The interpolation mode to use. 0: nearest neighbor, 1|nil: bilinear.

---Creates a solid color brush and returns its handle.
---The handle must be freed with [d2d.free_brush](lua://d2d.free_brush) once it is no longer needed,
---otherwise the brush is leaked. Brushes can be reused across frames.
---@param r number The red component of the color in the range [0, 1].
---@param g number The green component of the color in the range [0, 1].
---@param b number The blue component of the color in the range [0, 1].
---@param a number The alpha component of the color in the range [0, 1], where 0 is fully transparent and 1 is fully opaque.
---@return brush # The handle of the created brush.
---@nodiscard
function d2d.create_brush(r, g, b, a) end

---Frees a brush created with [d2d.create_brush](lua://d2d.create_brush).
---The brush handle is invalid after this function is called.
---@param brush brush The handle of the brush to free.
function d2d.free_brush(brush) end

---Draws a filled-in rectangle.
---@param x1 integer The x-coordinate of the top-left corner.
---@param y1 integer The y-coordinate of the top-left corner.
---@param x2 integer The x-coordinate of the bottom-right corner.
---@param y2 integer The y-coordinate of the bottom-right corner.
---@param brush brush The brush to fill the rectangle with.
function d2d.fill_rectangle(x1, y1, x2, y2, brush) end

---Draws the border of a rectangle.
---@param x1 integer The x-coordinate of the top-left corner.
---@param y1 integer The y-coordinate of the top-left corner.
---@param x2 integer The x-coordinate of the bottom-right corner.
---@param y2 integer The y-coordinate of the bottom-right corner.
---@param thickness number The thickness of the border in pixels.
---@param brush brush The brush to draw the border with.
function d2d.draw_rectangle(x1, y1, x2, y2, thickness, brush) end

---Draws a filled-in ellipse.
---@param x integer The x-coordinate of the center of the ellipse.
---@param y integer The y-coordinate of the center of the ellipse.
---@param radiusX integer The radius of the ellipse on the x-axis in pixels.
---@param radiusY integer The radius of the ellipse on the y-axis in pixels.
---@param brush brush The brush to fill the ellipse with.
function d2d.fill_ellipse(x, y, radiusX, radiusY, brush) end

---Draws the border of an ellipse.
---@param x integer The x-coordinate of the center of the ellipse.
---@param y integer The y-coordinate of the center of the ellipse.
---@param radiusX integer The radius of the ellipse on the x-axis in pixels.
---@param radiusY integer The radius of the ellipse on the y-axis in pixels.
---@param thickness number The thickness of the border in pixels.
---@param brush brush The brush to draw the border with.
function d2d.draw_ellipse(x, y, radiusX, radiusY, thickness, brush) end

---Draws a line from `(x1, y1)` to `(x2, y2)`.
---@param x1 integer The x-coordinate of the start point.
---@param y1 integer The y-coordinate of the start point.
---@param x2 integer The x-coordinate of the end point.
---@param y2 integer The y-coordinate of the end point.
---@param thickness number The thickness of the line in pixels.
---@param brush brush The brush to draw the line with.
function d2d.draw_line(x1, y1, x2, y2, thickness, brush) end

---Draws text inside the specified layout rectangle.
---@param x1 integer The x-coordinate of the top-left corner of the layout rectangle.
---@param y1 integer The y-coordinate of the top-left corner of the layout rectangle.
---@param x2 integer The x-coordinate of the bottom-right corner of the layout rectangle.
---@param y2 integer The y-coordinate of the bottom-right corner of the layout rectangle.
---@param text string The text to draw.
---@param fontname string The name of the font to use (e.g. `"Arial"`).
---@param fontsize number The font size in DIPs.
---@param fontweight number The font weight, following the DirectWrite weights: 100 (thin), 200, 300, 400 (normal), 500, 600, 700 (bold), 800, 900 (black).
---@param fontstyle 0|1|2 The font style. 0: normal, 1: oblique, 2: italic.
---@param horizalign integer The horizontal alignment within the layout rectangle. 0: left, 1: right, 2: center, 3: justified.
---@param vertalign integer The vertical alignment within the layout rectangle. 0: top, 1: bottom, 2: center.
---@param options integer Bitmask of Direct2D draw text options. 0: none, 0x1: no pixel snapping, 0x2: clip to the layout rectangle, 0x4: enable color fonts. See [D2D1_DRAW_TEXT_OPTIONS](https://learn.microsoft.com/en-us/windows/win32/api/d2d1/ne-d2d1-d2d1_draw_text_options).
---@param brush brush The brush to paint the text with. Pass 0 to use the default fill brush.
function d2d.draw_text(x1, y1, x2, y2, text, fontname, fontsize, fontweight,
                       fontstyle, horizalign, vertalign, options, brush)
end

---Returns the width and height the specified text would occupy when drawn.
---The text is laid out within `max_width` and `max_height`, wrapping as
---needed. Note that measurement always uses a normal (non-bold, non-italic)
---font style, so the result may differ slightly from bold or italic text.
---@param text string The text to measure.
---@param fontname string The name of the font to measure with.
---@param fontsize number The font size in DIPs (roughly pixels).
---@param max_width number The maximum layout width in pixels. Text wraps beyond this width.
---@param max_height number The maximum layout height in pixels.
---@return {width: integer, height: integer} # The measured width (including trailing whitespace) and height in pixels.
---@nodiscard
function d2d.get_text_size(text, fontname, fontsize, max_width, max_height) end

---Specifies an axis-aligned rectangle to which all subsequent drawing
---operations are clipped.
---The clip is pushed onto a stack and can be popped off the stack with
---[d2d.pop_clip](lua://d2d.pop_clip). Clips do not persist between frames.
---@param x1 integer The x-coordinate of the top-left corner of the clip rectangle.
---@param y1 integer The y-coordinate of the top-left corner of the clip rectangle.
---@param x2 integer The x-coordinate of the bottom-right corner of the clip rectangle.
---@param y2 integer The y-coordinate of the bottom-right corner of the clip rectangle.
function d2d.push_clip(x1, y1, x2, y2) end

---Pops the most recent clip off the clip stack.
---Must be called once for every [d2d.push_clip](lua://d2d.push_clip).
function d2d.pop_clip() end

---Draws a filled-in rounded rectangle.
---@param x1 integer The x-coordinate of the top-left corner.
---@param y1 integer The y-coordinate of the top-left corner.
---@param x2 integer The x-coordinate of the bottom-right corner.
---@param y2 integer The y-coordinate of the bottom-right corner.
---@param radiusX number The x-radius of the corner ellipses in pixels.
---@param radiusY number The y-radius of the corner ellipses in pixels.
---@param brush brush The brush to fill the rectangle with.
function d2d.fill_rounded_rectangle(x1, y1, x2, y2, radiusX, radiusY, brush) end

---Draws the border of a rounded rectangle.
---@param x1 integer The x-coordinate of the top-left corner.
---@param y1 integer The y-coordinate of the top-left corner.
---@param x2 integer The x-coordinate of the bottom-right corner.
---@param y2 integer The y-coordinate of the bottom-right corner.
---@param radiusX number The x-radius of the corner ellipses in pixels.
---@param radiusY number The y-radius of the corner ellipses in pixels.
---@param thickness number The thickness of the border in pixels.
---@param brush brush The brush to draw the border with.
function d2d.draw_rounded_rectangle(x1, y1, x2, y2, radiusX, radiusY, thickness,
                                    brush)
end

---Loads an image file from `path` and returns its identifier.
---Supported formats are those supported by WIC (BMP, GIF, ICO, JPEG, PNG,
---TIFF, among others). The identifier must be freed with
---[d2d.free_image](lua://d2d.free_image) once it is no longer needed, otherwise the image is
---leaked. Returns nil if the file could not be loaded.
---@param path string The path of the image file to load.
---@return integer? # The identifier of the loaded image, or nil on failure.
---@nodiscard
function d2d.load_image(path) end

---Frees the image with the specified identifier.
---Using an identifier after freeing it is undefined behavior and may crash.
---@param identifier integer The identifier of the image to free, as returned by [d2d.load_image](lua://d2d.load_image) or [d2d.draw_to_image](lua://d2d.draw_to_image).
function d2d.free_image(identifier) end

---Draws an image with the specified parameters.
---@param params D2DDrawImageParams The draw parameters.
function d2d.draw_image2(params) end

---Returns the width and height of the image with the specified identifier, in pixels.
---@nodiscard
---@param identifier integer The identifier of the image, as returned by [d2d.load_image](lua://d2d.load_image) or [d2d.draw_to_image](lua://d2d.draw_to_image).
---@return {width: integer, height: integer} # The width and height of the image in pixels.
function d2d.get_image_info(identifier) end

---Sets the text antialiasing mode.
---0: per-primitive (default), 1: grayscale, 2: ClearType, 3: natural.
---@param mode 0|1|2|3 The antialiasing mode to use.
function d2d.set_text_antialias_mode(mode) end

---Renders an offscreen image by drawing into it inside `callback` and returns
---its identifier.
---The callback is invoked immediately after calling the function.
---While it runs, all `d2d` calls target the image instead of the screen.
---The image starts out fully transparent black.
---The returned identifier must be freed with [d2d.free_image](lua://d2d.free_image) once it is no longer needed.
---The image can be drawn to the screen with [d2d.draw_image2](lua://d2d.draw_image2).
---@param width integer The width of the image in pixels. Values below 1 are clamped to 1.
---@param height integer The height of the image in pixels. Values below 1 are clamped to 1.
---@param callback fun() The function to invoke with the image as the active render target.
---@return integer # The identifier of the rendered image.
---@nodiscard
function d2d.draw_to_image(width, height, callback) end

--#endregion

-- input functions
--#region

---@alias Keys {
---leftclick: boolean?,
---rightclick: boolean?,
---middleclick: boolean?,
---backspace: boolean?,
---tab: boolean?,
---enter: boolean?,
---shift: boolean?,
---control: boolean?,
---alt: boolean?,
---pause: boolean?,
---capslock: boolean?,
---escape: boolean?,
---space: boolean?,
---pageup: boolean?,
---pagedown: boolean?,
---end: boolean?,
---home: boolean?,
---left: boolean?,
---up: boolean?,
---right: boolean?,
---down: boolean?,
---insert: boolean?,
---delete: boolean?,
---["0"]: boolean?,
---["1"]: boolean?,
---["2"]: boolean?,
---["3"]: boolean?,
---["4"]: boolean?,
---["5"]: boolean?,
---["6"]: boolean?,
---["7"]: boolean?,
---["8"]: boolean?,
---["9"]: boolean?,
---A: boolean?,
---B: boolean?,
---C: boolean?,
---D: boolean?,
---E: boolean?,
---F: boolean?,
---G: boolean?,
---H: boolean?,
---I: boolean?,
---J: boolean?,
---K: boolean?,
---L: boolean?,
---M: boolean?,
---N: boolean?,
---O: boolean?,
---P: boolean?,
---Q: boolean?,
---R: boolean?,
---S: boolean?,
---T: boolean?,
---U: boolean?,
---V: boolean?,
---W: boolean?,
---X: boolean?,
---Y: boolean?,
---Z: boolean?,
---numpad0: boolean?,
---numpad1: boolean?,
---numpad2: boolean?,
---numpad3: boolean?,
---numpad4: boolean?,
---numpad5: boolean?,
---numpad6: boolean?,
---numpad7: boolean?,
---numpad8: boolean?,
---numpad9: boolean?,
---numpad*: boolean?,
---["numpad+"]: boolean?,
---numpad-: boolean?,
---numpad.: boolean?,
---["numpad/"]: boolean?,
---F1: boolean?,
---F2: boolean?,
---F3: boolean?,
---F4: boolean?,
---F5: boolean?,
---F6: boolean?,
---F7: boolean?,
---F8: boolean?,
---F9: boolean?,
---F10: boolean?,
---F11: boolean?,
---F12: boolean?,
---F13: boolean?,
---F14: boolean?,
---F15: boolean?,
---F16: boolean?,
---F17: boolean?,
---F18: boolean?,
---F19: boolean?,
---F20: boolean?,
---F21: boolean?,
---F22: boolean?,
---F23: boolean?,
---F24: boolean?,
---numlock: boolean?,
---scrolllock: boolean?,
---semicolon: boolean?,
---plus: boolean?,
---comma: boolean?,
---minus: boolean?,
---period: boolean?,
---slash: boolean?,
---tilde: boolean?,
---leftbracket: boolean?,
---backslash: boolean?,
---rightbracket: boolean?,
---quote: boolean?,
---xmouse: integer,
---ymouse: integer,
---ywmouse: integer,
---}

---Returns the state of all keyboard keys and the mouse position in a table.
---Ex: `input.get() -> {xmouse=297, ymouse=120, A=true, B=true}`.
---@nodiscard
---@return Keys
function input.get() end

--#endregion

-- clipboard functions
--#region

---@alias ClipboardContentType "text"

---Gets the clipboard content as text.
---@param type ClipboardContentType["text"] The clipboard content type.
---@return string? The clipboard content in the desired type, or `nil` if the clipboard content isn't of the same type as requested.
function clipboard.get(type) end

---Sets the clipboard content to the specified text.
---@param type ClipboardContentType["text"] The clipboard content type.
---@param value string The new clipboard value.
---@return boolean # Whether the operation succeeded.
function clipboard.set(type, value) end

--#endregion
