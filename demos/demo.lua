--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source_path = debug.getinfo(1).source:sub(2):gsub('\\', '/')
local path_root = assert(source_path:match('^(.*)/[^/]+$')) .. '/'
dofile(path_root .. 'base.lua')

local tab_names = {
    'core', 'stress', 'button', 'toggle_button', 'textbox', 'joystick', 'listbox', 'scrollbar',
    'combobox', 'carrousel_button', 'panel', 'numberbox', 'label', 'spinner', 'tabcontrol', 'window',
}

local tab_uid_names = {
    'TabCore', 'TabStress', 'TabButton', 'TabToggleButton', 'TabTextbox', 'TabJoystick',
    'TabListbox', 'TabScrollbar', 'TabCombobox', 'TabCarrouselButton', 'TabPanel',
    'TabNumberbox', 'TabLabel', 'TabSpinner', 'TabTabcontrol', 'TabWindow',
}
local tabcontrol_items = {'Overview', 'Details', 'Settings', 'More options'}
local window_titlebar_positions = {'top', 'left', 'right', 'bottom'}
local overflow_modes = {ugui.overflow.visible, ugui.overflow.clip, ugui.overflow.scroll}
local x_overflow_items = {'X: visible', 'X: clip', 'X: scroll'}
local y_overflow_items = {'Y: visible', 'Y: clip', 'Y: scroll'}
local icon_gallery = {
    'arrow_left', 'arrow_right', 'arrow_up', 'arrow_down', 'checkmark',
    'hgrip', 'vgrip',
    'diagonal_grip_top_left', 'diagonal_grip_top_right',
    'diagonal_grip_bottom_left', 'diagonal_grip_bottom_right',
    'minimize', 'maximize', 'close',
}
local icon_gallery_labels = {
    diagonal_grip_top_left = 'Diagonal arrow top-left',
    diagonal_grip_top_right = 'Diagonal arrow top-right',
    diagonal_grip_bottom_left = 'Diagonal arrow bottom-left',
    diagonal_grip_bottom_right = 'Diagonal arrow bottom-right',
}

local stress_instance_count = 100
local stress_panel_depth = 10

local UID = UIDProvider.allocate_once('OverlappingControlsDemoTabsV27', function(enum_next)
    local card_uid_count = 3
    return {
        TabCore = enum_next(),
        TabButton = enum_next(),
        TabToggleButton = enum_next(),
        TabTextbox = enum_next(),
        TabJoystick = enum_next(),
        TabListbox = enum_next(),
        TabScrollbar = enum_next(),
        TabCombobox = enum_next(),
        TabCarrouselButton = enum_next(),
        TabPanel = enum_next(),
        TabNumberbox = enum_next(),
        TabLabel = enum_next(),
        TabStress = enum_next(),
        TabSpinner = enum_next(),
        TabTabcontrol = enum_next(),
        TabWindow = enum_next(),

        CardCoreOverlap = enum_next(),
        CardCoreChildPosition = enum_next(),
        CardCoreClipChildren = enum_next(),
        CardCoreStylerMixins = enum_next(),
        CardCoreEnabled = enum_next(),
        CardCoreTooltips = enum_next(),
        CardCoreContextMenu = enum_next(),
        CardSpinner = enum_next(),
        CardTabcontrol = enum_next(),
        CardWindow = enum_next(),
        CardButtonBasic = enum_next(),
        CardButtonCustom = enum_next(),
        CardToggleChecked = enum_next(),
        CardTextAlignment = enum_next(),
        CardTextColorfulSelection = enum_next(),
        CardStickPositions = enum_next(),
        CardListLong = enum_next(),
        CardListHorizontal = enum_next(),
        CardListNoSelection = enum_next(),
        CardListEmpty = enum_next(),
        CardScrollAxes = enum_next(),
        CardComboBasic = enum_next(),
        CardComboEditable = enum_next(),
        CardComboStylerMixin = enum_next(),
        CardCarouselSelection = enum_next(),
        CardPanelStyles = enum_next(),
        CardPanelImages = enum_next(),
        CardNumberValues = enum_next(),
        CardLabelStyles = enum_next(),
        CardLabelIcons = enum_next(),
        CardLabelRichText = enum_next(),
        CardLabelRichTextFit = enum_next(),
        CardButtonChildSlot = enum_next(),
        CardToggleChildSlot = enum_next(),
        CardTextboxChildSlot = enum_next(),
        CardJoystickChildSlot = enum_next(),
        CardListboxChildSlot = enum_next(),
        CardScrollbarChildSlot = enum_next(),
        CardComboboxChildSlot = enum_next(),
        CardCarouselChildSlot = enum_next(),
        CardPanelChildSlot = enum_next(),
        CardNumberboxChildSlot = enum_next(),
        CardLabelChildSlot = enum_next(),
        CardSpinnerChildSlot = enum_next(),
        CardTabcontrolChildSlot = enum_next(),

        ControlHeader = enum_next(),
        ControlHeaderLeftPanel = enum_next(),
        ControlHeaderRightPanel = enum_next(),
        ControlViewport = enum_next(),
        ControlScrollbar = enum_next(),
        ControlCoreBackButton = enum_next(),
        ControlCoreFrontButton = enum_next(),
        ControlCoreOverlapSwap = enum_next(),
        ControlCoreClipButton = enum_next(),
        ControlCoreMovingButton = enum_next(),
        ControlCoreClipParentButton = enum_next(),
        ControlCoreStylerParentButton = enum_next(),
        ControlCoreStylerOverrideButton = enum_next(),
        ControlCoreStylerInheritedButton = enum_next(),
        ControlCoreEnabledButton = enum_next(),
        ControlCoreEnabledToggle = enum_next(),
        ControlCoreTooltipNormal = enum_next(),
        ControlCoreTooltipLong = enum_next(),
        ControlCoreTooltipTall = enum_next(),
        ControlCoreContextMenu = enum_next(),
        ControlButtonBasic = enum_next(),
        ControlButtonDisabled = enum_next(),
        ControlButtonCustom = enum_next(),
        ControlRichTextButton = enum_next(),
        ControlToggleChecked = enum_next(),
        ControlRichTextPlaintext = enum_next(),
        ControlTextStart = enum_next(),
        ControlTextCenter = enum_next(),
        ControlTextEnd = enum_next(),
        ControlTextColorfulSelection = enum_next(),
        ControlStickCenter = enum_next(),
        ControlStickUpper = enum_next(),
        ControlStickLower = enum_next(),
        ControlListLong = enum_next(),
        ControlListHorizontal = enum_next(),
        ControlListNoSelection = enum_next(),
        ControlListEmpty = enum_next(),
        ControlRichTextList = enum_next(),
        ControlScrollHorizontal = enum_next(),
        ControlScrollVertical = enum_next(),
        ControlComboBasic = enum_next(),
        ControlComboEditable = enum_next(),
        ControlComboStylerMixin = enum_next(),
        ControlRichTextHorizontalAlignment = enum_next(),
        ControlRichTextVerticalAlignment = enum_next(),
        ControlCarouselSelection = enum_next(),
        ControlCoreMovingPanel = enum_next(),
        ControlCoreClipPanel = enum_next(),
        ControlCoreEnabledPanel = enum_next(),
        ControlPanelBlue = enum_next(),
        ControlPanelDashed = enum_next(),
        ControlPanelImage = enum_next(),
        ControlPanelBackground = enum_next(),
        ControlPanelRepeatX = enum_next(),
        ControlPanelRepeatY = enum_next(),
        ControlPanelNoRepeat = enum_next(),
        ControlPanelCover = enum_next(),
        ControlPanelContain = enum_next(),
        ControlPanelNineSlice = enum_next(),
        ControlPanelPainterImage = enum_next(),
        ControlNumberPositive = enum_next(),
        ControlNumberNegative = enum_next(),
        ControlCoreMovingX = enum_next(),
        ControlCoreEnabledCount = enum_next(),
        ControlTextCaptionStart = enum_next(),
        ControlTextCaptionCenter = enum_next(),
        ControlTextCaptionEnd = enum_next(),
        ControlLabelHitTest = enum_next(),
        ControlLabelWingdings = enum_next(),
        ControlLabelConsolas = enum_next(),
        ControlLabelIcons = enum_next(#icon_gallery),
        ControlLabelIconsIconSizeLabel = enum_next(),
        ControlLabelIconsIconSizeSpinner = enum_next(),

        ControlRichTextLabel = enum_next(),
        ControlRichTextFit = enum_next(),
        ControlPlaintextFit = enum_next(),
        ControlSimpleTextFit = enum_next(),
        ControlPanelRepeatLabel = enum_next(),
        ControlPanelRepeatXLabel = enum_next(),
        ControlPanelRepeatYLabel = enum_next(),
        ControlPanelNoRepeatLabel = enum_next(),
        ControlPanelCoverLabel = enum_next(),
        ControlPanelContainLabel = enum_next(),
        ControlPanelNineSliceLabel = enum_next(),
        ControlPanelPainterImageLabel = enum_next(),

        ControlStressViewport = enum_next(),
        ControlStressNestedPanels = enum_next(stress_panel_depth),
        ControlStressButtons = enum_next(stress_instance_count),
        ControlStressCarrouselButtons = enum_next(stress_instance_count),
        ControlStressComboboxes = enum_next(stress_instance_count),
        ControlStressJoysticks = enum_next(stress_instance_count),
        ControlStressLabels = enum_next(stress_instance_count),
        ControlStressListboxes = enum_next(stress_instance_count),
        ControlStressMenus = enum_next(stress_instance_count),
        ControlStressNumberboxes = enum_next(stress_instance_count),
        ControlStressPanels = enum_next(stress_instance_count),
        ControlStressScrollbars = enum_next(stress_instance_count),
        ControlStressSpinners = enum_next(stress_instance_count),
        ControlStressTabcontrols = enum_next(stress_instance_count),
        ControlStressTextboxes = enum_next(stress_instance_count),
        ControlStressToggleButtons = enum_next(stress_instance_count),
        ControlStressTrackbars = enum_next(stress_instance_count),
        ControlSpinnerDefault = enum_next(),
        ControlSpinnerBounded = enum_next(),
        ControlSpinnerHorizontal = enum_next(),
        ControlTabcontrol = enum_next(),
        ControlWindow = enum_next(),
        ControlWindowContentPanel = enum_next(),
        ControlWindowContentLabel = enum_next(),
        ControlWindowClickCountLabel = enum_next(),
        ControlWindowResultLabel = enum_next(),
        ControlWindowContentButton = enum_next(),
        ControlWindowReopen = enum_next(),
        ControlWindowEnabledToggle = enum_next(),
        ControlWindowDraggableToggle = enum_next(),
        ControlWindowResizableToggle = enum_next(),
        ControlWindowMinimizableToggle = enum_next(),
        ControlWindowMaximizableToggle = enum_next(),
        ControlWindowClosableToggle = enum_next(),
        ControlWindowTitlebarSizeLabel = enum_next(),
        ControlWindowTitlebarSizeSpinner = enum_next(),
        ControlWindowResizeGripSizeLabel = enum_next(),
        ControlWindowResizeGripSizeSpinner = enum_next(),
        ControlWindowTitlebarPositionLabel = enum_next(),
        ControlWindowTitlebarPosition = enum_next(),
        ControlTabcontrolPanel = enum_next(),
        ControlTabcontrolLabel = enum_next(),
        ControlSpinnerDefaultLabel = enum_next(),
        ControlSpinnerBoundedLabel = enum_next(),
        ControlSpinnerHorizontalLabel = enum_next(),

        ControlButtonChildSlot = enum_next(),
        ControlButtonChildLabel = enum_next(),
        ControlToggleChildSlot = enum_next(),
        ControlToggleChildLabel = enum_next(),
        ControlTextboxChildSlot = enum_next(),
        ControlTextboxChildLabel = enum_next(),
        ControlJoystickChildSlot = enum_next(),
        ControlJoystickChildLabel = enum_next(),
        ControlListboxChildSlot = enum_next(),
        ControlListboxChildLabel = enum_next(),
        ControlScrollbarChildSlot = enum_next(),
        ControlScrollbarChildLabel = enum_next(),
        ControlComboboxChildSlot = enum_next(),
        ControlComboboxChildLabel = enum_next(),
        ControlCarouselChildSlot = enum_next(),
        ControlCarouselChildLabel = enum_next(),
        ControlPanelChildSlot = enum_next(),
        ControlPanelChildLabel = enum_next(),
        ControlNumberboxChildSlot = enum_next(),
        ControlNumberboxChildLabel = enum_next(),
        ControlLabelChildSlot = enum_next(),
        ControlLabelChildLabel = enum_next(),
        ControlSpinnerChildSlot = enum_next(),
        ControlSpinnerChildLabel = enum_next(),
        ControlTabcontrolChildSlot = enum_next(),
        ControlTabcontrolChildLabel = enum_next(),
        ControlCoreXOverflow = enum_next(),
        ControlCoreYOverflow = enum_next(),
        ControlCoreOverflowRightButton = enum_next(),
        ControlCoreOverflowBottomButton = enum_next(),
        ControlCoreOverflowCornerButton = enum_next(),
        CardCoreTransforms = enum_next(card_uid_count),
        ControlCoreTransformSettings = enum_next(),
        ControlCoreTransformPreview = enum_next(),
        ControlCoreTransformLegend = enum_next(),
        CardCoreTransitions = enum_next(card_uid_count),
        ControlCoreTransitionSettings = enum_next(),
        ControlCoreTransitionPreview = enum_next(),
    }
end)

local transform_fields = {
    {key = 'tx', min = -180, max = 180, default = 0, decimals = 1},
    {key = 'ty', min = -120, max = 120, default = 0, decimals = 1},
    {key = 'cx', min = -90, max = 270, default = 90, decimals = 1},
    {key = 'cy', min = -45, max = 135, default = 45, decimals = 1},
    {key = 'sx', min = -2, max = 2, default = 1, decimals = 2},
    {key = 'sy', min = -2, max = 2, default = 1, decimals = 2},
    {key = 'r', min = 0, max = 255, default = 90, decimals = 0},
    {key = 'g', min = 0, max = 255, default = 165, decimals = 0},
    {key = 'b', min = 0, max = 255, default = 235, decimals = 0},
    {key = 'a', min = 0, max = 255, default = 210, decimals = 0},
}

local transition_items = {'fade', 'fly'}
local easing_items = {
    'linear',
    'in_sine', 'out_sine', 'in_out_sine',
    'in_quad', 'out_quad', 'in_out_quad',
    'in_cubic', 'out_cubic', 'in_out_cubic',
    'in_quart', 'out_quart', 'in_out_quart',
    'in_quint', 'out_quint', 'in_out_quint',
    'in_expo', 'out_expo', 'in_out_expo',
    'in_circ', 'out_circ', 'in_out_circ',
    'in_back', 'out_back', 'in_out_back',
    'in_elastic', 'out_elastic', 'in_out_elastic',
    'in_bounce', 'out_bounce', 'in_out_bounce',
}
local transition_fields = {
    {key = 'duration', label = 'Duration (s)', min = 0, max = 2, decimals = 2},
    {key = 'delay', label = 'Delay (s)', min = 0, max = 1, decimals = 2},
    {key = 'opacity', label = 'Endpoint opacity', min = 0, max = 1, decimals = 2},
    {key = 'x', label = 'X translation (fly)', min = -120, max = 120, decimals = 0},
    {key = 'y', label = 'Y translation (fly)', min = -120, max = 120, decimals = 0},
}

local state = {
    transition = {
        visible = false,
        enter = {kind = 1, easing = 1, duration = 0.25, delay = 0, opacity = 0, x = 0, y = 20},
        exit = {kind = 1, easing = 1, duration = 0.25, delay = 0, opacity = 0, x = 0, y = 20},
    },
    transform = {tx = 0, ty = 0, cx = 90, cy = 45, sx = 1, sy = 1, r = 90, g = 165, b = 235, a = 210},
    transform_clicks = 0,
    selected_tab = 1,
    scroll = {},
    checked = true,
    text = {'Hello world', 'Centered text', 'Right-aligned text'},
    colorful_text = 'Hello World!',
    richtext_align_x = ugui.alignment.center,
    richtext_align_y = ugui.alignment.center,
    richtext_plaintext = false,
    richtext_selected_index = 1,
    icon_gallery_icon_size = 12,
    joystick = {x = 0, y = 0},
    number = 50,
    negative_number = -50,
    selected_index = 1,
    no_selection_index = nil,
    spinner_values = {5, 2.5, 7},
    tabcontrol_index = 1,
    window_open = true,
    window_position = {x = 18, y = 76},
    window_size = {x = 560, y = 180},
    window_titlebar_size = 24,
    window_titlebar_position = 'top',
    window_resize_grip_size = 8,
    window_options = {
        is_enabled = true,
        draggable = true,
        resizable = true,
        minimizable = true,
        maximizable = true,
        closable = true,
    },
    window_clicks = 0,
    window_result_text = 'No window result yet.',
    combo_styled_index = 1,
    carousel_index = 1,
    x_overflow_index = 2,
    y_overflow_index = 2,
    enabled_outer = true,
    moving_button = 0,
    front_button_on_top = true,
    scroll_horizontal = 0.35,
    scroll_vertical = 0.55,
}

local richtext_alignments = {
    'Start [icon:arrow_left]',
    'Center [icon:arrow_up]',
    'End [icon:arrow_right]',
}
local richtext_items = {
    '[icon:arrow_up] Hello',
    '[icon:arrow_up] Hello',
    '[icon:arrow_up] Hello',
    '[icon:arrow_up] Hello',
    '[icon:arrow_up] Hello',
    '[icon:arrow_up] Hello',
    'ok[icon:arrow_right][icon:arrow_right]',
}

local stress_menu_items = {
    {text = 'menu item 1'},
    {text = 'menu item 2'},
}
local stress_tab_items = {'tab 1', 'tab 2'}
local stress_list_items = {'item 1', 'item 2', 'item 3'}

local items = {}
for i = 1, 100 do
    items[i] = string.format('Item %03d - a longer entry', i)
end
local horizontal_list_items = {
    'This deliberately long first row demonstrates horizontal listbox scrolling.',
    'The second row also extends beyond the visible listbox width.',
    'Use the horizontal scrollbar to read the rest of this long entry.',
    'This deliberately long first row demonstrates horizontal listbox scrolling.',
    'The second row also extends beyond the visible listbox width.',
    'Use the horizontal scrollbar to read the rest of this long entry.',
    'This deliberately long first row demonstrates horizontal listbox scrolling.',
    'The second row also extends beyond the visible listbox width.',
    'Use the horizontal scrollbar to read the rest of this long entry.',
    'This deliberately long first row demonstrates horizontal listbox scrolling.',
    'The second row also extends beyond the visible listbox width.',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'wow',
    'Use the horizontal scrollbar to read the rest of this long entry.',
    'This deliberately long first row demonstrates horizontal listbox scrolling.',
    'The second row also extends beyond the visible listbox width.',
    'Use the horizontal scrollbar to read the rest of this long entry.',
    'This deliberately long first row demonstrates horizontal listbox scrolling.',
    'The second row also extends beyond the visible listbox width.',
    'Use the horizontal scrollbar to read the rest of this long entry.',
    'This deliberately long first row demonstrates horizontal listbox scrolling.',
    'The second row also extends beyond the visible listbox width.',
    'Use the horizontal scrollbar to read the rest of this long entry.',
}
local no_selection_items = {'First item', 'Second item', 'Third item'}

local function make_context_menu_branch(depth)
    local menu_items = {}
    for i = 1, 8 do
        local item = {text = string.format('Option %02d', i)}
        if i % 3 ~= 2 then
            item.checked = i % 3 == 0
        end
        if depth > 0 and (i == 2 or i == 5) then
            item.items = make_context_menu_branch(depth - 1)
        end
        menu_items[i] = item
    end
    return menu_items
end

local nested_context_menu_items = make_context_menu_branch(4)

local black = {r = 0, g = 0, b = 0}

local function rainbow(progress)
    local div = math.abs(progress % 1) * 3
    local transition = math.floor((div % 1) * 255)
    local inverse = 255 - transition
    local section = math.floor(div)
    if section == 0 then
        return {255, transition, 0, 255}
    elseif section == 1 then
        return {inverse, 255, 0, 255}
    end
    return {0, inverse, 255, 255}
end
local background_image = assert(painter.load_image(path_root .. '../assets/ugui.png'))
local broadband_image = assert(painter.load_image(path_root .. '../assets/breitbandgraphics.png'))
local nineslice_image = assert(painter.load_image(path_root .. 'res/ninesliced.png'))

local function make_card(uid, rectangle, title, subtitle, draw_contents)
    local card_panel_uid_count = 1
    ugui.panel({
        uid = uid,
        rectangle = rectangle,
        fill = {r = 255, g = 255, b = 255},
        stroke = {r = 215, g = 220, b = 228},
        stroke_style = {width = 1},
        border_radius = {x = 8, y = 8},
        x_overflow = ugui.overflow.clip,
        y_overflow = ugui.overflow.clip,
    }, function()
        ugui.label({
            uid = uid + card_panel_uid_count,
            rectangle = {x = 16, y = 10, width = rectangle.width - 32, height = 21},
            text = title,
            color = {r = 30, g = 36, b = 48},
            font_size = 16,
            hittestable = false,
        })
        ugui.label({
            uid = uid + card_panel_uid_count + 1,
            rectangle = {x = 16, y = 33, width = rectangle.width - 32, height = 28},
            text = subtitle,
            color = {r = 90, g = 96, b = 108},
            font_size = 12,
            hittestable = false,
            wrap = true,
        })
        draw_contents(rectangle.width, rectangle.height)
    end)
end

local function draw_child_slot_label(uid)
    ugui.label({
        uid = uid,
        rectangle = {x = 8, y = 8, width = 160, height = 26},
        text = 'Slot',
        color = {r = 255, g = 255, b = 255},
        fill = {r = 255, g = 0, b = 0},
        align_x = ugui.alignment.center,
        align_y = ugui.alignment.center,
        hittestable = false,
    })
end

local function make_cards(view_width)
    local cards = {}
    local function add(id, title, subtitle, height, draw)
        cards[#cards + 1] = {
            uid = UID['Card' .. id],
            title = title,
            subtitle = subtitle,
            height = height,
            draw = draw,
        }
    end

    if state.selected_tab == 1 then
        add('CoreOverlap', 'Z-Index',
            'Sibling controls can specify a Z-index to influence how they are ordered.', 155,
            function(width)
                local group_x = (width - 380) / 2
                local rear_z = state.front_button_on_top and 0 or 1
                local front_z = state.front_button_on_top and 1 or 0
                ugui.button({
                    uid = UID.ControlCoreBackButton,
                    rectangle = {x = group_x, y = 88, width = 170, height = 42},
                    text = 'Rear button',
                    fill = {r = 219, g = 231, b = 250},
                    z_index = rear_z,
                })
                ugui.button({
                    uid = UID.ControlCoreFrontButton,
                    rectangle = {x = group_x + 85, y = 88, width = 170, height = 42},
                    text = 'Front button',
                    z_index = front_z,
                })
                if ugui.button({
                        uid = UID.ControlCoreOverlapSwap,
                        rectangle = {x = group_x + 260, y = 88, width = 120, height = 42},
                        text = 'Switch z order',
                    }) then
                    state.front_button_on_top = not state.front_button_on_top
                end
            end)
        add('CoreChildPosition', 'Child positioning',
            'The child button is positioned relative to its moving parent panel.', 172,
            function(width)
                local moving_x = 18 + (math.sin(os.clock()) + 1) * math.max(0, math.min(130, width - 390))
                ugui.panel({
                    uid = UID.ControlCoreMovingPanel,
                    rectangle = {x = moving_x, y = 76, width = 260, height = 78},
                    fill = {r = 225, g = 239, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                    stroke_style = {width = 2},
                }, function()
                    ugui.label({
                        uid = UID.ControlCoreMovingX,
                        rectangle = {x = 10, y = 10, width = 95, height = 20},
                        text = string.format('Parent x: %.0f', moving_x),
                        color = black,
                        hittestable = false,
                    })
                    ugui.button({
                        uid = UID.ControlCoreMovingButton,
                        rectangle = {x = 112, y = 22, width = 130, height = 42},
                        text = 'Child button',
                    })
                end)
            end)
        add('CoreTransforms', 'Transforms and fill',
            'Translate, choose a local origin, scale (including zero and reflection), and edit the panel fill.', 658,
            function(width)
                local values = state.transform
                ugui.panel({
                    uid = UID.ControlCoreTransformSettings,
                    rectangle = {x = 18, y = 72, width = width - 36, height = 266},
                }, function()
                    local column_width = (width - 52) / 2
                    for i, field in ipairs(transform_fields) do
                        local x = ((i - 1) % 2) * (column_width + 16)
                        local y = math.floor((i - 1) / 2) * 44
                        local normalized = ugui.trackbar({
                            uid = i * 2,
                            rectangle = {x = x, y = y + 22, width = column_width, height = 18},
                            value = (values[field.key] - field.min) / (field.max - field.min),
                        })
                        -- Quantization makes zero scale reachable and keeps RGBA integral.
                        local precision = 10 ^ field.decimals
                        values[field.key] = math.floor((field.min + normalized * (field.max - field.min))
                            * precision + 0.5) / precision
                        ugui.label({
                            uid = i * 2 + 1,
                            rectangle = {x = x, y = y, width = column_width, height = 20},
                            text = string.format('%s = %.' .. field.decimals .. 'f  [%g .. %g]',
                                i > 6 and 'fill.' .. field.key or field.key, values[field.key], field.min, field.max),
                            color = black,
                            hittestable = false,
                        })
                    end
                    if ugui.button({
                            uid = 1,
                            rectangle = {x = 0, y = 230, width = 120, height = 30},
                            text = 'Reset',
                        }) then
                        for _, field in ipairs(transform_fields) do
                            values[field.key] = field.default
                        end
                        state.transform_clicks = 0
                    end
                    ugui.label({
                        uid = 22,
                        rectangle = {x = 136, y = 230, width = width - 172, height = 30},
                        text = 'Child clicks: ' .. state.transform_clicks,
                        color = black,
                        hittestable = false,
                    })
                end)
                ugui.panel({
                    uid = UID.ControlCoreTransformPreview,
                    rectangle = {x = 18, y = 350, width = width - 36, height = 250},
                    fill = {r = 245, g = 247, b = 250},
                    stroke = {r = 190, g = 200, b = 215},
                    x_overflow = ugui.overflow.clip,
                    y_overflow = ugui.overflow.clip,
                }, function()
                    local x = (width - 36 - 180) / 2
                    local y = 80
                    ugui.panel({
                        uid = 1,
                        rectangle = {x = x, y = y, width = 180, height = 90},
                        fill = {r = 0, g = 0, b = 0, a = 0},
                        stroke = {r = 110, g = 120, b = 135},
                        stroke_style = {width = 1},
                        hittestable = false,
                    })
                    ugui.panel({
                        uid = 2,
                        rectangle = {x = x, y = y, width = 180, height = 90},
                        tx = values.tx,
                        ty = values.ty,
                        cx = values.cx,
                        cy = values.cy,
                        sx = values.sx,
                        sy = values.sy,
                        fill = {r = values.r, g = values.g, b = values.b, a = values.a},
                        stroke = {r = 35, g = 80, b = 140},
                        stroke_style = {width = 2},
                    }, function()
                        if ugui.button({
                                uid = 1,
                                rectangle = {x = 20, y = 25, width = 140, height = 40},
                                text = 'Click transformed child',
                            }) then
                            state.transform_clicks = state.transform_clicks + 1
                        end
                    end)
                    for i = 1, 2 do
                        ugui.panel({
                            uid = 2 + i,
                            rectangle = {
                                x = x + values.cx - (i == 1 and 6 or 1),
                                y = y + values.cy - (i == 1 and 1 or 6),
                                width = i == 1 and 12 or 2,
                                height = i == 1 and 2 or 12,
                            },
                            fill = {r = 210, g = 45, b = 60},
                            hittestable = false,
                        })
                    end
                end)
                ugui.label({
                    uid = UID.ControlCoreTransformLegend,
                    rectangle = {x = 18, y = 608, width = width - 36, height = 38},
                    text = 'Preview: 180 x 90 panel. Outline: original layout. Red cross: local origin before translation.\nThe child inherits transforms and hit testing; zero scale collapses that axis.',
                    color = black,
                    font_size = 12,
                    hittestable = false,
                    wrap = true,
                })
            end)
        add('CoreTransitions', 'Transitions',
            'Configure enter and exit independently, then show or hide the preview to trigger them.', 594,
            function(width)
                local values = state.transition
                ugui.panel({
                    uid = UID.ControlCoreTransitionSettings,
                    rectangle = {x = 18, y = 72, width = width - 36, height = 370},
                }, function()
                    local column_width = (width - 52) / 2
                    local function draw_settings(uid, x, title, settings)
                        ugui.panel({
                            uid = uid,
                            rectangle = {x = x, y = 0, width = column_width, height = 320},
                        }, function()
                            ugui.label({
                                uid = 1,
                                rectangle = {x = 0, y = 0, width = column_width, height = 22},
                                text = title,
                                color = black,
                                font_size = 14,
                            })
                            settings.kind = ugui.carrousel_button({
                                uid = 2,
                                rectangle = {x = 0, y = 28, width = column_width, height = 28},
                                items = transition_items,
                                selected_index = settings.kind,
                            })
                            settings.easing = ugui.combobox({
                                uid = 3,
                                rectangle = {x = 0, y = 62, width = column_width, height = 28},
                                items = easing_items,
                                selected_index = settings.easing,
                            })
                            for i, field in ipairs(transition_fields) do
                                if i <= 3 or settings.kind == 2 then
                                    local y = 100 + (i - 1) * 44
                                    local normalized = ugui.trackbar({
                                        uid = i * 2 + 2,
                                        rectangle = {x = 0, y = y + 22, width = column_width, height = 18},
                                        value = (settings[field.key] - field.min) / (field.max - field.min),
                                    })
                                    local precision = 10 ^ field.decimals
                                    settings[field.key] = math.floor((field.min + normalized * (field.max - field.min))
                                        * precision + 0.5) / precision
                                    ugui.label({
                                        uid = i * 2 + 3,
                                        rectangle = {x = 0, y = y, width = column_width, height = 20},
                                        text = string.format('%s = %.' .. field.decimals .. 'f', field.label, settings[field.key]),
                                        color = black,
                                        hittestable = false,
                                    })
                                end
                            end
                        end)
                    end
                    draw_settings(1, 0, 'Enter transition', values.enter)
                    draw_settings(2, column_width + 16, 'Exit transition', values.exit)
                    if ugui.button({
                            uid = 3,
                            rectangle = {x = 0, y = 334, width = column_width, height = 30},
                            text = values.visible and 'Hide preview' or 'Show preview',
                        }) then
                        values.visible = not values.visible
                    end
                    ugui.PREFERS_REDUCED_MOTION = ugui.toggle_button({
                        uid = 4,
                        rectangle = {x = column_width + 16, y = 334, width = column_width, height = 30},
                        text = 'Reduced motion',
                        is_checked = ugui.PREFERS_REDUCED_MOTION,
                    })
                end)
                ugui.panel({
                    uid = UID.ControlCoreTransitionPreview,
                    rectangle = {x = 18, y = 458, width = width - 36, height = 120},
                    fill = {r = 245, g = 247, b = 250},
                    stroke = {r = 190, g = 200, b = 215},
                    x_overflow = ugui.overflow.clip,
                    y_overflow = ugui.overflow.clip,
                }, function()
                    if values.visible then
                        local function make_transition(settings)
                            return ugui.transition[transition_items[settings.kind]]({
                                duration = settings.duration,
                                delay = settings.delay,
                                easing = ugui.easing[easing_items[settings.easing]],
                                opacity = settings.opacity,
                                x = settings.x,
                                y = settings.y,
                            })
                        end
                        local column_width = (width - 52) / 2
                        local button_width = math.min(160, column_width - 24)
                        ugui.toggle_button({
                            uid = 1,
                            rectangle = {x = (column_width - button_width) / 2, y = 40, width = button_width, height = 40},
                            text = 'Transition preview',
                            is_checked = true,
                            in_transition = make_transition(values.enter),
                            out_transition = make_transition(values.exit),
                        })
                        ugui.panel({
                            uid = 2,
                            rectangle = {x = column_width + 16, y = 16, width = column_width, height = 88},
                            fill = {r = 225, g = 239, b = 255},
                            stroke = {r = 45, g = 100, b = 175},
                        }, function()
                            ugui.button({
                                uid = 1,
                                rectangle = {x = (column_width - button_width) / 2, y = 24, width = button_width, height = 40},
                                text = 'Child transition',
                                in_transition = make_transition(values.enter),
                                out_transition = make_transition(values.exit),
                            })
                        end)
                    end
                end)
            end)
        add('CoreClipChildren', 'Child overflow',
            'Content overflows both axes. Choose visible, clip, or scroll independently for X and Y.', 360,
            function(width)
                local selector_width = math.min(250, (width - 54) / 2)
                state.x_overflow_index = ugui.carrousel_button({
                    uid = UID.ControlCoreXOverflow,
                    rectangle = {x = 18, y = 76, width = selector_width, height = 30},
                    items = x_overflow_items,
                    selected_index = state.x_overflow_index,
                })
                state.y_overflow_index = ugui.carrousel_button({
                    uid = UID.ControlCoreYOverflow,
                    rectangle = {x = 36 + selector_width, y = 76, width = selector_width, height = 30},
                    items = y_overflow_items,
                    selected_index = state.y_overflow_index,
                })
                ugui.panel({
                    uid = UID.ControlCoreClipPanel,
                    rectangle = {x = 45, y = 132, width = 250, height = 110},
                    fill = {r = 225, g = 239, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                    stroke_style = {width = 2},
                    x_overflow = overflow_modes[state.x_overflow_index],
                    y_overflow = overflow_modes[state.y_overflow_index],
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreClipParentButton,
                        rectangle = {x = 10, y = 10, width = 140, height = 38},
                        text = 'Top left',
                    })
                    ugui.button({
                        uid = UID.ControlCoreOverflowRightButton,
                        rectangle = {x = 210, y = 10, width = 140, height = 38},
                        text = 'X overflow',
                    })
                    ugui.button({
                        uid = UID.ControlCoreOverflowBottomButton,
                        rectangle = {x = 10, y = 150, width = 140, height = 38},
                        text = 'Y overflow',
                    })
                    ugui.button({
                        uid = UID.ControlCoreOverflowCornerButton,
                        rectangle = {x = 210, y = 150, width = 140, height = 38},
                        text = 'X + Y overflow',
                    })
                end)
            end)
        add('CoreStylerMixins', 'Styler mixin inheritance',
            'Children inherit their parent’s styler mixins. A child can override inherited font settings.', 200,
            function(width)
                local parent_width = math.min(400, width - 36)
                ugui.button({
                    uid = UID.ControlCoreStylerParentButton,
                    rectangle = {x = (width - parent_width) / 2, y = 72, width = parent_width, height = 112},
                    text = 'Large-font parent',
                    styler_mixin = {font_size = 20},
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreStylerOverrideButton,
                        rectangle = {x = 12, y = 64, width = 180, height = 36},
                        text = 'Override: Consolas 10pt',
                        styler_mixin = {font_name = 'Consolas', font_size = 10},
                    })
                    ugui.button({
                        uid = UID.ControlCoreStylerInheritedButton,
                        rectangle = {x = 204, y = 64, width = 180, height = 36},
                        text = 'Inherited font size',
                    })
                end)
            end)
        add('CoreEnabled', 'Enabled inheritance',
            'Control disabling is forcibly inherited all the way down the tree.',
            150,
            function(width)
                ugui.panel({
                    uid = UID.ControlCoreEnabledPanel,
                    rectangle = {x = 18, y = 76, width = math.min(360, width - 36), height = 58},
                    fill = {r = 245, g = 245, b = 230},
                    stroke = {r = 100, g = 100, b = 70},
                    stroke_style = {width = 1},
                    x_overflow = ugui.overflow.clip,
                    y_overflow = ugui.overflow.clip,
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreEnabledButton,
                        rectangle = {x = 10, y = 10, width = 165, height = 38},
                        text = state.enabled_outer and 'Enabled parent' or 'Disabled parent',
                        is_enabled = state.enabled_outer,
                    }, function()
                        if ugui.button({
                                uid = UID.ControlCoreClipButton,
                                rectangle = {x = 12, y = 5, width = 130, height = 27},
                                text = 'Nested action',
                            }) then
                            state.moving_button = state.moving_button + 1
                        end
                    end)
                    if ugui.button({
                            uid = UID.ControlCoreEnabledToggle,
                            rectangle = {x = 190, y = 10, width = 150, height = 38},
                            text = state.enabled_outer and 'Disable parent' or 'Enable parent',
                        }) then
                        state.enabled_outer = not state.enabled_outer
                    end
                end)
                ugui.label({
                    uid = UID.ControlCoreEnabledCount,
                    rectangle = {x = 390, y = 89, width = width - 410, height = 30},
                    text = 'Nested clicks: ' .. state.moving_button,
                    color = black,
                    hittestable = false,
                })
            end)
        add('CoreTooltips', 'Tooltips', 'Hover each button to compare a short, long, and multiline tooltip.', 155,
            function(width)
                local button_width = 160
                local gap = 16
                local group_width = button_width * 3 + gap * 2
                local start_x = (width - group_width) / 2
                ugui.button({
                    uid = UID.ControlCoreTooltipNormal,
                    rectangle = {x = start_x, y = 82, width = button_width, height = 42},
                    text = 'Normal tooltip',
                    tooltip = '[icon:checkmark:#2E8B57] Ready to go.',
                })
                ugui.button({
                    uid = UID.ControlCoreTooltipLong,
                    rectangle = {x = start_x + button_width + gap, y = 82, width = button_width, height = 42},
                    text = 'Long tooltip',
                    tooltip = '[icon:arrow_left:#2D6CDF] This lengthy tooltip is intentionally much longer than the usual helper text. It gives the tooltip renderer enough content to wrap across multiple lines and demonstrate how larger descriptions are laid out for the user. [icon:checkmark:#D28B00]',
                })
                ugui.button({
                    uid = UID.ControlCoreTooltipTall,
                    rectangle = {x = start_x + (button_width + gap) * 2, y = 82, width = button_width, height = 42},
                    text = 'Tall tooltip',
                    tooltip = '[icon:checkmark:#2E8B57] First line of the tooltip.\n[icon:arrow_left:#2D6CDF] Second line follows.\n[icon:checkmark:#D28B00] Third line adds more height.\n[icon:arrow_left:#9B59B6] Fourth line keeps going.\n[icon:checkmark:#E74C3C] Fifth line makes it tall.\n[icon:arrow_left:#16A085] Sixth line completes the example.',
                })
            end)
        add('CoreContextMenu', 'Nested context menu', 'Right-click to explore many entries, checkable items, and deeply nested submenus.', 155,
            function(width)
                local button_width = 240
                local _, meta = ugui.button({
                    uid = UID.ControlCoreContextMenu,
                    rectangle = {x = (width - button_width) / 2, y = 82, width = button_width, height = 42},
                    text = 'Right-click for nested menu',
                    context_menu = nested_context_menu_items,
                })
                if meta.context_menu_result then
                    print(meta.context_menu_result)
                end
            end)
    elseif state.selected_tab == 3 then
        add('ButtonBasic', 'Button states', 'Some buttons.', 128,
            function()
                ugui.button({uid = UID.ControlButtonBasic, rectangle = {x = 18, y = 76, width = 180, height = 36}, text = 'Enabled button'})
                ugui.button({uid = UID.ControlButtonDisabled, rectangle = {x = 220, y = 76, width = 180, height = 36}, text = 'Disabled button', is_enabled = false})
            end)
        add('ButtonCustom', 'Custom drawing', 'Users can provide a `Button.draw` callback to draw their own button graphics.', 150,
            function()
                ugui.button({
                    uid = UID.ControlButtonCustom,
                    rectangle = {x = 18, y = 76, width = 190, height = 58},
                    text = 'Custom-drawn button',
                    draw = function(control)
                        local p = painter.current()
                        local rect = control._render_rect
                        local visual_state = ugui.get_visual_state(control)
                        local scale = visual_state == ugui.visual_states.active and 0.96
                            or visual_state == ugui.visual_states.hovered and 1.02 or 1
                        p:save()
                        p:translate(rect.x + rect.width / 2, rect.y + rect.height / 2)
                        p:scale(scale, scale)
                        p:translate(-(rect.x + rect.width / 2), -(rect.y + rect.height / 2))
                        p:begin_path()
                        p:round_rect({x = rect.x, y = rect.y + 5, w = rect.width, h = rect.height - 5}, 12)
                        p:fill('#29205B')
                        p:begin_path()
                        p:round_rect({x = rect.x, y = rect.y, w = rect.width, h = rect.height - 5}, 12)
                        p:fill({
                            type = 'linear_gradient',
                            x0 = rect.x,
                            y0 = rect.y,
                            x1 = rect.x + rect.width,
                            y1 = rect.y + rect.height,
                            stops = {{offset = 0, color = '#FF4FA3'}, {offset = 0.5, color = '#8B5CF6'},
                                {offset = 1, color = '#20D9D2'}},
                        })
                        p:stroke('#FFD5F0', {width = 2})
                        p:restore()
                    end,
                })
            end)
        add('ButtonChildSlot', 'Slot', 'A label is placed inside the button through its child callback.', 150,
            function()
                ugui.button({
                    uid = UID.ControlButtonChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    text = 'Button parent',
                }, function()
                    draw_child_slot_label(UID.ControlButtonChildLabel)
                end)
            end)
    elseif state.selected_tab == 4 then
        add('ToggleChecked', 'Checked state', 'Toggle the value and observe the checked visual state.', 125,
            function()
                state.checked = ugui.toggle_button({uid = UID.ControlToggleChecked, rectangle = {x = 18, y = 76, width = 240, height = 38}, text = 'Remember this choice', is_checked = state.checked})
            end)
        add('ToggleChildSlot', 'Slot', 'A label is placed inside the toggle button through its child callback.', 150,
            function()
                ugui.toggle_button({
                    uid = UID.ControlToggleChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    text = 'Toggle parent',
                    is_checked = false,
                }, function()
                    draw_child_slot_label(UID.ControlToggleChildLabel)
                end)
            end)
    elseif state.selected_tab == 5 then
        add('TextAlignment', 'Text alignment and editing', 'Edit each field. The same text is shown with start, centered, and end alignment.', 190,
            function(width)
                local alignments = {nil, ugui.alignment.center, ugui.alignment['end']}
                local captions = {'Start', 'Center', 'End'}
                local row_width = math.min(width - 36, 570)
                local field_width = (row_width - 16) / 3
                for i = 1, 3 do
                    local caption_uids = {UID.ControlTextCaptionStart, UID.ControlTextCaptionCenter, UID.ControlTextCaptionEnd}
                    ugui.label({uid = caption_uids[i], rectangle = {x = 18 + (i - 1) * field_width, y = 72, width = field_width - 8, height = 18}, text = captions[i], color = black, hittestable = false})
                    state.text[i] = ugui.textbox({uid = ({UID.ControlTextStart, UID.ControlTextCenter, UID.ControlTextEnd})[i], rectangle = {x = 18 + (i - 1) * field_width, y = 94, width = field_width - 8, height = 36}, text = state.text[i], text_x_align = alignments[i]})
                end
            end)
        add('TextColorfulSelection', 'Animated selection color',
            'Select some text and watch the highlight cycle through the rainbow.', 145,
            function(width)
                state.colorful_text = ugui.textbox({
                    uid = UID.ControlTextColorfulSelection,
                    rectangle = {x = 18, y = 76, width = math.min(460, width - 36), height = 38},
                    text = state.colorful_text,
                    styler_mixin = {textbox = {selection = rainbow(os.clock() / 2)}},
                })
            end)
        add('TextboxChildSlot', 'Slot', 'A label is placed inside the textbox through its child callback.', 150,
            function()
                ugui.textbox({
                    uid = UID.ControlTextboxChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    text = 'Textbox parent',
                }, function()
                    draw_child_slot_label(UID.ControlTextboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 6 then
        add('StickPositions', 'Joysticks', 'A few joysticks.', 230,
            function()
                state.joystick = ugui.joystick({uid = UID.ControlStickCenter, rectangle = {x = 18, y = 74, width = 120, height = 80}, position = state.joystick})
                ugui.joystick({uid = UID.ControlStickUpper, rectangle = {x = 168, y = 74, width = 90, height = 80}, position = {x = math.sin(os.clock()) * 80, y = math.cos(os.clock()) * 80}, styler_mixin = {joystick = {tip_size = 36}}})
                ugui.joystick({uid = UID.ControlStickLower, rectangle = {x = 278, y = 74, width = 90, height = 140}, position = {x = math.sin(os.clock()) * 80, y = math.cos(os.clock()) * 80}})
            end)
        add('JoystickChildSlot', 'Slot', 'A label is placed inside the joystick through its child callback.', 150,
            function()
                ugui.joystick({
                    uid = UID.ControlJoystickChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    position = {x = 0, y = 0},
                }, function()
                    draw_child_slot_label(UID.ControlJoystickChildLabel)
                end)
            end)
    elseif state.selected_tab == 7 then
        add('ListLong', 'Long list and scrolling', 'Select an item and scroll through the full list.', 230,
            function()
                state.selected_index = ugui.listbox({uid = UID.ControlListLong, rectangle = {x = 18, y = 74, width = 300, height = 150}, items = items, selected_index = state.selected_index})
            end)
        add('ListHorizontal', 'Horizontal scrolling', 'Enable horizontal scrolling to inspect rows wider than the listbox.', 190,
            function()
                ugui.listbox({
                    uid = UID.ControlListHorizontal,
                    rectangle = {x = 18, y = 74, width = 360, height = 92},
                    items = horizontal_list_items,
                    selected_index = 1,
                    horizontal_scroll = true,
                })
            end)
        add('ListNoSelection', 'No selected item', 'A non-empty list can start with selected_index = nil.', 142,
            function()
                state.no_selection_index = ugui.listbox({
                    uid = UID.ControlListNoSelection,
                    rectangle = {x = 18, y = 74, width = 240, height = 52},
                    items = no_selection_items,
                    selected_index = state.no_selection_index,
                })
            end)
        add('ListEmpty', 'Empty list', 'An empty list remains a valid, inert control.', 142,
            function()
                ugui.listbox({uid = UID.ControlListEmpty, rectangle = {x = 18, y = 74, width = 220, height = 52}, items = {}, selected_index = nil})
            end)
        add('ListboxChildSlot', 'Slot', 'A label is placed inside the listbox through its child callback.', 150,
            function()
                ugui.listbox({
                    uid = UID.ControlListboxChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    items = {'First item', 'Second item'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlListboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 8 then
        add('ScrollAxes', 'Horizontal and vertical scrollbars', 'Drag either thumb or click on its track while holding Shift.', 300,
            function()
                state.scroll_vertical = ugui.scrollbar({uid = UID.ControlScrollVertical, rectangle = {x = 24, y = 74, width = 14, height = 150}, value = state.scroll_vertical, ratio = 0.35})
                state.scroll_horizontal = ugui.scrollbar({uid = UID.ControlScrollHorizontal, rectangle = {x = 58, y = 88, width = 320, height = 14}, value = state.scroll_horizontal, ratio = 0.55})
            end)
        add('ScrollbarChildSlot', 'Slot', 'A label is placed inside the scrollbar through its child callback.', 150,
            function()
                ugui.scrollbar({
                    uid = UID.ControlScrollbarChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    value = 0.5,
                    ratio = 0.5,
                }, function()
                    draw_child_slot_label(UID.ControlScrollbarChildLabel)
                end)
            end)
    elseif state.selected_tab == 9 then
        add('ComboBasic', 'Choose from a list', 'Open the list and select an item.', 135,
            function()
                state.selected_index = ugui.combobox({uid = UID.ControlComboBasic, rectangle = {x = 18, y = 76, width = 240, height = 28}, items = items, selected_index = state.selected_index})
            end)
        add('ComboEditable', 'Editable and searchable', 'Type to filter the choices, then confirm a selection.', 135,
            function()
                state.selected_index = ugui.combobox({uid = UID.ControlComboEditable, rectangle = {x = 18, y = 76, width = 280, height = 28}, items = items, selected_index = state.selected_index, editable = true})
            end)
        add('ComboStylerMixin', 'Font size styler mixin', 'The combobox and its dropdown inherit the larger font size.', 145,
            function()
                state.combo_styled_index = ugui.combobox({
                    uid = UID.ControlComboStylerMixin,
                    rectangle = {x = 18, y = 76, width = 320, height = 36},
                    items = items,
                    selected_index = state.combo_styled_index,
                    styler_mixin = {font_size = 18},
                })
            end)
        add('ComboboxChildSlot', 'Slot', 'A label is placed inside the combobox through its child callback.', 150,
            function()
                ugui.combobox({
                    uid = UID.ControlComboboxChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    items = {'First item', 'Second item'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlComboboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 10 then
        add('CarouselSelection', 'Carousel selection', 'Use the arrows or click either side to cycle through the list.', 135,
            function()
                state.carousel_index = ugui.carrousel_button({uid = UID.ControlCarouselSelection, rectangle = {x = 18, y = 76, width = 280, height = 30}, items = items, selected_index = state.carousel_index})
            end)
        add('CarouselChildSlot', 'Slot', 'A label is placed inside the carousel button through its child callback.', 150,
            function()
                ugui.carrousel_button({
                    uid = UID.ControlCarouselChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    items = {'First item', 'Second item'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlCarouselChildLabel)
                end)
            end)
    elseif state.selected_tab == 11 then
        add('PanelStyles', 'Panel fills, borders, and corners', 'Compare a solid fill, a dashed outline, and a textured panel with its own fill and border.', 166,
            function(width)
                local gap = 16
                local panel_width = math.min(250, (width - 36 - gap * 2) / 3)
                local start_x = (width - (panel_width * 3 + gap * 2)) / 2
                ugui.panel({
                    uid = UID.ControlPanelBlue,
                    rectangle = {x = start_x, y = 78, width = panel_width, height = 72},
                    fill = {r = 225, g = 239, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                    stroke_style = {width = 3, join = 'round'},
                    border_radius = {x = 12, y = 12},
                })
                ugui.panel({
                    uid = UID.ControlPanelDashed,
                    rectangle = {x = start_x + panel_width + gap, y = 78, width = panel_width, height = 72},
                    fill = {r = 245, g = 235, b = 255},
                    stroke = {r = 125, g = 75, b = 170},
                    stroke_style = {width = 3, cap = 'round', dashes = {6, 3}},
                    border_radius = {x = 8, y = 8},
                })
                ugui.panel({
                    uid = UID.ControlPanelImage,
                    rectangle = {x = start_x + (panel_width + gap) * 2, y = 78, width = panel_width, height = 72},
                    fill = {r = 230, g = 248, b = 237},
                    background_image = broadband_image,
                    background_repeat = 'no-repeat',
                    background_position = {x = panel_width - 52, y = 18},
                    background_size = {x = 36, y = 36},
                    stroke = {r = 55, g = 125, b = 80},
                    stroke_style = {width = 3, join = 'round'},
                    border_radius = {x = 12, y = 12},
                })
            end)
        add('PanelImages', 'Panel background image configurations', 'Explore repeat modes, image position and size, cover, contain, and nine-slice backgrounds.', 326,
            function(width)
                local column_width = (width - 60) / 3
                local examples = {
                    {
                        uid = UID.ControlPanelBackground,
                        label_uid = UID.ControlPanelRepeatLabel,
                        title = 'repeat',
                        image = background_image,
                        repeat_mode = 'repeat',
                        size = {x = 28, y = 28},
                    },
                    {
                        uid = UID.ControlPanelRepeatX,
                        label_uid = UID.ControlPanelRepeatXLabel,
                        title = 'repeat-x',
                        image = broadband_image,
                        repeat_mode = 'repeat-x',
                        size = {x = 44, y = 44},
                    },
                    {
                        uid = UID.ControlPanelRepeatY,
                        label_uid = UID.ControlPanelRepeatYLabel,
                        title = 'repeat-y',
                        image = broadband_image,
                        repeat_mode = 'repeat-y',
                        size = {x = 44, y = 44},
                    },
                    {
                        uid = UID.ControlPanelNoRepeat,
                        label_uid = UID.ControlPanelNoRepeatLabel,
                        title = 'no-repeat + position + size',
                        image = broadband_image,
                        repeat_mode = 'no-repeat',
                        position = {x = 18, y = 8},
                        size = {x = 42, y = 42},
                    },
                    {
                        uid = UID.ControlPanelCover,
                        label_uid = UID.ControlPanelCoverLabel,
                        title = 'cover',
                        image = broadband_image,
                        repeat_mode = 'no-repeat',
                        size = 'cover',
                    },
                    {
                        uid = UID.ControlPanelContain,
                        label_uid = UID.ControlPanelContainLabel,
                        title = 'contain',
                        image = broadband_image,
                        repeat_mode = 'no-repeat',
                        size = 'contain',
                    },
                    {
                        uid = UID.ControlPanelNineSlice,
                        label_uid = UID.ControlPanelNineSliceLabel,
                        title = 'nine-slice',
                        image = nineslice_image,
                        repeat_mode = 'no-repeat',
                        nineslice_source = {x = 0, y = 0, w = 32, h = 32},
                        nineslice_center = {x = 15, y = 15, w = 2, h = 2},
                    },
                    {
                        uid = UID.ControlPanelPainterImage,
                        label_uid = UID.ControlPanelPainterImageLabel,
                        title = 'PainterImage object background',
                        image = broadband_image,
                        repeat_mode = 'no-repeat',
                        position = {x = 2, y = 2},
                        size = {x = 24, y = 24},
                        fill = {r = 225, g = 245, b = 235},
                    },
                }
                for i = 1, #examples do
                    local example = examples[i]
                    local row = math.floor((i - 1) / 3)
                    local column = (i - 1) % 3
                    local x = 18 + column * (column_width + 12)
                    local y = 74 + row * 80
                    ugui.label({
                        uid = example.label_uid,
                        rectangle = {x = x, y = y, width = column_width, height = 17},
                        text = example.title,
                        color = black,
                        font_name = 'Consolas',
                        font_size = 12,
                        hittestable = false,
                    })
                    ugui.panel({
                        uid = example.uid,
                        rectangle = {x = x, y = y + 19, width = column_width, height = 54},
                        fill = example.fill or {r = 235, g = 240, b = 248},
                        background_image = example.image,
                        background_repeat = example.repeat_mode,
                        background_position = example.position,
                        background_size = example.size,
                        background_nineslice_source = example.nineslice_source,
                        background_nineslice_center = example.nineslice_center,
                        stroke = {r = 80, g = 95, b = 115},
                        stroke_style = {width = 2},
                        border_radius = {x = 8, y = 8},
                    })
                end
            end)
        add('PanelChildSlot', 'Slot', 'A label is placed inside the panel through its child callback.', 150,
            function()
                ugui.panel({
                    uid = UID.ControlPanelChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    fill = {r = 225, g = 239, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                }, function()
                    draw_child_slot_label(UID.ControlPanelChildLabel)
                end)
            end)
    elseif state.selected_tab == 12 then
        add('NumberValues', 'Number editing and sign', 'Use arrow keys or the wheel to change the selected digit. The second control also toggles sign.', 150,
            function()
                state.number = ugui.numberbox({uid = UID.ControlNumberPositive, rectangle = {x = 18, y = 76, width = 170, height = 30}, value = state.number, places = 4})
                state.negative_number = ugui.numberbox({uid = UID.ControlNumberNegative, rectangle = {x = 210, y = 76, width = 170, height = 30}, value = state.negative_number, places = 4, show_negative = true})
            end)
        add('NumberboxChildSlot', 'Slot', 'A label is placed inside the numberbox through its child callback.', 150,
            function()
                ugui.numberbox({
                    uid = UID.ControlNumberboxChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    value = 42,
                    places = 2,
                }, function()
                    draw_child_slot_label(UID.ControlNumberboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 13 then
        add('LabelStyles', 'Text and fitting', 'Labels support different fonts, fitting, and explicit hit testing.', 155,
            function()
                ugui.label({uid = UID.ControlLabelWingdings, rectangle = {x = 18, y = 76, width = 150, height = 30}, text = 'Wingdings sample', color = black, font_name = 'Wingdings', font_size = 18, fit = true, hittestable = false})
                ugui.label({uid = UID.ControlLabelConsolas, rectangle = {x = 190, y = 76, width = 200, height = 30}, text = 'Hit-testable label', color = black, font_name = 'Consolas', font_size = 16, hittestable = true})
            end)
        add('LabelIcons', 'Icon gallery', 'All built-in arrows, grips, and window action icons.', 340,
            function(width)
                ugui.label({
                    uid = UID.ControlLabelIconsIconSizeLabel,
                    rectangle = {x = 18, y = 76, width = 78, height = 30},
                    text = 'Icon size',
                    color = black,
                    align_y = ugui.alignment.center,
                    hittestable = false,
                })
                state.icon_gallery_icon_size = ugui.spinner({
                    uid = UID.ControlLabelIconsIconSizeSpinner,
                    rectangle = {x = 100, y = 76, width = 120, height = 30},
                    value = state.icon_gallery_icon_size,
                    increment = 1,
                    minimum_value = 4,
                    maximum_value = 32,
                })

                local columns = 3
                local cell_width = (width - 36) / columns
                for i = 1, #icon_gallery do
                    local row = math.floor((i - 1) / columns)
                    local column = (i - 1) % columns
                    ugui.label({
                        uid = UID.ControlLabelIcons + (i - 1) * 1,
                        rectangle = {
                            x = 18 + column * cell_width,
                            y = 120 + row * 44,
                            width = 32,
                            height = 32,
                        },

                        text = '[icon:' .. icon_gallery[i] .. ']',
                        color = black,
                        fill = {r = 235, g = 242, b = 250},
                        styler_mixin = {icon_size = state.icon_gallery_icon_size},
                        align_y = ugui.alignment.center,
                        hittestable = false,
                    })
                end
            end)

        add('LabelRichText', 'Rich text and alignment',
            'Combine text and inline icons. Change alignment or toggle plaintext to compare rendering modes.', 245,
            function(width)
                ugui.button({
                    uid = UID.ControlRichTextButton,
                    rectangle = {x = 18, y = 76, width = 190, height = 42},
                    text = '[icon:arrow_left] Go Back',
                    tooltip = 'In the [icon:arrow_up] middle',
                    plaintext = state.richtext_plaintext,
                })
                state.richtext_align_x = ugui.combobox({
                    uid = UID.ControlRichTextHorizontalAlignment,
                    rectangle = {x = 18, y = 130, width = 180, height = 28},
                    items = richtext_alignments,
                    selected_index = state.richtext_align_x,
                    plaintext = state.richtext_plaintext,
                })
                state.richtext_align_y = ugui.combobox({
                    uid = UID.ControlRichTextVerticalAlignment,
                    rectangle = {x = 18, y = 170, width = 180, height = 28},
                    items = richtext_alignments,
                    selected_index = state.richtext_align_y,
                    plaintext = state.richtext_plaintext,
                })
                state.richtext_plaintext = ugui.toggle_button({
                    uid = UID.ControlRichTextPlaintext,
                    rectangle = {x = 18, y = 208, width = 180, height = 28},
                    text = 'Plaintext mode',
                    is_checked = state.richtext_plaintext,
                    tooltip = "Draw this control's text without rich rendering.",
                })
                state.richtext_selected_index = ugui.listbox({
                    uid = UID.ControlRichTextList,
                    rectangle = {x = 218, y = 76, width = 150, height = 150},
                    items = richtext_items,
                    selected_index = state.richtext_selected_index,
                    plaintext = state.richtext_plaintext,
                })
                ugui.label({
                    uid = UID.ControlRichTextLabel,
                    rectangle = {x = 386, y = 76, width = width - 404, height = 150},
                    text = '[icon:arrow_up:#FF00FF]party time[icon:arrow_up:textbox.selection]',
                    color = black,
                    align_x = state.richtext_align_x,
                    align_y = state.richtext_align_y,
                    plaintext = state.richtext_plaintext,
                    wrap = true,
                    stroke = {r = 220, g = 45, b = 45},
                    stroke_style = {width = 1},
                })
            end)
        add('LabelRichTextFit', 'Text fitting',
            '`Label.fit` makes text fit to the control rectangle.', 300,
            function(width)
                local time = os.clock()
                local max_fit_width = math.max(80, math.min(width - 36, 360))
                local fit_width = 80 + (max_fit_width - 80) * (0.5 + 0.5 * math.sin(time * 1.7 + math.sin(time * 0.31)))
                local fit_height = 28 + 38 * (0.5 + 0.5 * math.sin(time * 2.3 + math.sin(time * 0.47 + 1.2)))
                local plaintext_width = 80 + (max_fit_width - 80) * (0.5 + 0.5 * math.sin(time * 1.1 + math.sin(time * 0.53 + 0.8)))
                local plaintext_height = 28 + 38 * (0.5 + 0.5 * math.sin(time * 2.8 + math.sin(time * 0.37)))
                local simple_width = 80 + (max_fit_width - 80) * (0.5 + 0.5 * math.sin(time * 2.1 + math.sin(time * 0.29 + 1.5)))
                local simple_height = 28 + 38 * (0.5 + 0.5 * math.sin(time * 1.6 + math.sin(time * 0.61 + 0.4)))
                ugui.label({uid = UID.ControlRichTextFit, rectangle = {x = 18, y = 76, width = fit_width, height = fit_height}, text = '[icon:arrow_left] Fit me! [icon:arrow_right]', color = black, font_size = 30, fit = true, stroke = {r = 220, g = 45, b = 45}})
                ugui.label({uid = UID.ControlPlaintextFit, rectangle = {x = 18, y = 148, width = plaintext_width, height = plaintext_height}, text = '[icon:arrow_left] Plaintext fit [icon:arrow_right]', color = black, font_size = 30, plaintext = true, fit = true, stroke = {r = 220, g = 45, b = 45}})
                ugui.label({uid = UID.ControlSimpleTextFit, rectangle = {x = 18, y = 220, width = simple_width, height = simple_height}, text = 'Simple text fit', color = black, font_size = 30, fit = true, stroke = {r = 220, g = 45, b = 45}})
            end)
        add('LabelChildSlot', 'Slot', 'A label is placed inside the label through its child callback.', 150,
            function()
                ugui.label({
                    uid = UID.ControlLabelChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    text = 'Label parent',
                    color = black,
                    hittestable = false,
                }, function()
                    draw_child_slot_label(UID.ControlLabelChildLabel)
                end)
            end)
    elseif state.selected_tab == 14 then
        add('Spinner', 'Spinner configurations', 'Edit values directly or use the increment buttons; the bounded spinner clamps to its limits.', 230,
            function()
                state.spinner_values[1] = ugui.spinner({
                    uid = UID.ControlSpinnerDefault,
                    rectangle = {x = 18, y = 78, width = 210, height = 32},
                    value = state.spinner_values[1],
                })
                ugui.label({uid = UID.ControlSpinnerDefaultLabel, rectangle = {x = 246, y = 78, width = 430, height = 32}, text = 'Default increment and vertical buttons', color = black, hittestable = false})

                state.spinner_values[2] = ugui.spinner({
                    uid = UID.ControlSpinnerBounded,
                    rectangle = {x = 18, y = 123, width = 210, height = 32},
                    value = state.spinner_values[2],
                    increment = 0.25,
                    minimum_value = 0,
                    maximum_value = 10,
                })
                ugui.label({uid = UID.ControlSpinnerBoundedLabel, rectangle = {x = 246, y = 123, width = 430, height = 32}, text = 'Increment 0.25, clamped from 0 to 10', color = black, hittestable = false})

                state.spinner_values[3] = ugui.spinner({
                    uid = UID.ControlSpinnerHorizontal,
                    rectangle = {x = 18, y = 168, width = 210, height = 32},
                    value = state.spinner_values[3],
                    increment = 5,
                    is_horizontal = true,
                })
                ugui.label({uid = UID.ControlSpinnerHorizontalLabel, rectangle = {x = 246, y = 168, width = 430, height = 32}, text = 'Increment 5 with horizontal buttons', color = black, hittestable = false})
            end)
        add('SpinnerChildSlot', 'Slot', 'A label is placed inside the spinner through its child callback.', 150,
            function()
                ugui.spinner({
                    uid = UID.ControlSpinnerChildSlot,
                    rectangle = {x = 18, y = 76, width = 300, height = 52},
                    value = 42,
                }, function()
                    draw_child_slot_label(UID.ControlSpinnerChildLabel)
                end)
            end)
    elseif state.selected_tab == 15 then
        add('Tabcontrol', 'Tabcontrol and page content', 'Switch tabs to see the callback-built content panel update with the selected page.', 230,
            function(width)
                local control_width = math.min(560, width - 36)
                local page_colors = {
                    {r = 235, g = 245, b = 255},
                    {r = 245, g = 238, b = 255},
                    {r = 235, g = 250, b = 240},
                    {r = 255, g = 245, b = 230},
                }
                local result = ugui.tabcontrol({
                    uid = UID.ControlTabcontrol,
                    rectangle = {x = 18, y = 76, width = control_width, height = 142},
                    items = tabcontrol_items,
                    selected_index = state.tabcontrol_index,
                }, function()
                    ugui.panel({
                        uid = UID.ControlTabcontrolPanel,
                        rectangle = {x = 0, y = 0, width = control_width, height = 80},
                        fill = page_colors[state.tabcontrol_index],
                        stroke = {r = 130, g = 140, b = 155},
                        stroke_style = {width = 1},
                    }, function()
                        ugui.label({
                            uid = UID.ControlTabcontrolLabel,
                            rectangle = {x = 14, y = 14, width = control_width - 28, height = 28},
                            text = 'Content for: ' .. tabcontrol_items[state.tabcontrol_index],
                            color = black,
                            font_size = 16,
                            hittestable = false,
                        })
                    end)
                end)
                state.tabcontrol_index = result.selected_index
            end)
        add('TabcontrolChildSlot', 'Slot', 'A label is placed in the selected tab through the tabcontrol child callback.', 150,
            function()
                ugui.tabcontrol({
                    uid = UID.ControlTabcontrolChildSlot,
                    rectangle = {x = 18, y = 76, width = 320, height = 86},
                    items = {'First', 'Second'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlTabcontrolChildLabel)
                end)
            end)
    elseif state.selected_tab == 16 then
        local window_card_height = 400
        add('Window', 'Window with hosted content', 'Drag the titlebar to move the window and the lower-right grip to resize it.', window_card_height,
            function(width)
                local window_width = 560
                local option_x = 18 + window_width + 16
                local option_width = math.max(1, math.min(220, width - option_x - 18))

                local function draw_window_option(uid, text, option, row)
                    state.window_options[option] = ugui.toggle_button({
                        uid = uid,
                        rectangle = {x = option_x, y = 76 + (row - 1) * 28, width = option_width, height = 24},
                        text = text,
                        is_checked = state.window_options[option],
                    })
                end

                draw_window_option(UID.ControlWindowEnabledToggle, 'Enabled', 'is_enabled', 1)
                draw_window_option(UID.ControlWindowDraggableToggle, 'Draggable', 'draggable', 2)
                draw_window_option(UID.ControlWindowResizableToggle, 'Resizable', 'resizable', 3)
                draw_window_option(UID.ControlWindowMinimizableToggle, 'Minimizable', 'minimizable', 4)
                draw_window_option(UID.ControlWindowMaximizableToggle, 'Maximizable', 'maximizable', 5)
                draw_window_option(UID.ControlWindowClosableToggle, 'Closable', 'closable', 6)

                local titlebar_size_y = 250
                ugui.label({
                    uid = UID.ControlWindowTitlebarSizeLabel,
                    rectangle = {x = option_x, y = titlebar_size_y, width = 100, height = 28},
                    text = 'Titlebar size',
                    color = black,
                    hittestable = false,
                })
                state.window_titlebar_size = ugui.spinner({
                    uid = UID.ControlWindowTitlebarSizeSpinner,
                    rectangle = {x = option_x + 104, y = titlebar_size_y, width = option_width - 104, height = 28},
                    value = state.window_titlebar_size,
                    increment = 1,
                    minimum_value = 0,
                    maximum_value = 64,
                })

                local resize_grip_size_y = 286
                ugui.label({
                    uid = UID.ControlWindowResizeGripSizeLabel,
                    rectangle = {x = option_x, y = resize_grip_size_y, width = 100, height = 28},
                    text = 'Resize grip size',
                    color = black,
                    hittestable = false,
                })
                state.window_resize_grip_size = ugui.spinner({
                    uid = UID.ControlWindowResizeGripSizeSpinner,
                    rectangle = {x = option_x + 104, y = resize_grip_size_y, width = option_width - 104, height = 28},
                    value = state.window_resize_grip_size,
                    increment = 1,
                    minimum_value = 0,
                    maximum_value = 32,
                })

                local titlebar_position_y = 322
                ugui.label({
                    uid = UID.ControlWindowTitlebarPositionLabel,
                    rectangle = {x = option_x, y = titlebar_position_y, width = 100, height = 28},
                    text = 'Titlebar position',
                    color = black,
                    hittestable = false,
                })
                local selected_titlebar_position = 1
                for i = 1, #window_titlebar_positions do
                    if window_titlebar_positions[i] == state.window_titlebar_position then
                        selected_titlebar_position = i
                        break
                    end
                end
                local titlebar_position_result = ugui.carrousel_button({
                    uid = UID.ControlWindowTitlebarPosition,
                    rectangle = {
                        x = option_x + 104,
                        y = titlebar_position_y,
                        width = option_width - 104,
                        height = 28,
                    },
                    items = window_titlebar_positions,
                    selected_index = selected_titlebar_position,
                })
                state.window_titlebar_position = window_titlebar_positions[titlebar_position_result]

                if state.window_open then
                    local vertical_titlebar = state.window_titlebar_position == 'left'
                        or state.window_titlebar_position == 'right'
                    local content_width = math.max(0,
                        state.window_size.x - (vertical_titlebar and state.window_titlebar_size or 0))
                    local content_height = math.max(0,
                        state.window_size.y - (vertical_titlebar and 0 or state.window_titlebar_size))
                    local result = ugui.window({
                        uid = UID.ControlWindow,
                        rectangle = {
                            x = state.window_position.x,
                            y = state.window_position.y,
                            width = state.window_size.x,
                            height = state.window_size.y,
                        },
                        title = 'Sample window',
                        titlebar_size = state.window_titlebar_size,
                        titlebar_position = state.window_titlebar_position,
                        resize_grip_size = state.window_resize_grip_size,
                        is_enabled = state.window_options.is_enabled,
                        draggable = state.window_options.draggable,
                        resizable = state.window_options.resizable,
                        minimizable = state.window_options.minimizable,
                        maximizable = state.window_options.maximizable,
                        closable = state.window_options.closable,
                        fill = {r = 255, g = 255, b = 255},
                        stroke = {r = 145, g = 151, b = 162},
                        x_overflow = ugui.overflow.clip,
                        y_overflow = ugui.overflow.clip,
                    }, function()
                        ugui.panel({
                            uid = UID.ControlWindowContentPanel,
                            rectangle = {
                                x = 0,
                                y = 0,
                                width = content_width,
                                height = content_height,
                            },
                            fill = {r = 240, g = 246, b = 255},
                            stroke = {r = 190, g = 205, b = 225},
                        }, function()
                            ugui.label({
                                uid = UID.ControlWindowContentLabel,
                                rectangle = {x = 12, y = 10, width = math.max(0, content_width - 48), height = 28},
                                text = 'This panel is hosted below the titlebar.',
                                color = black,
                                hittestable = false,
                            })
                            if ugui.button({
                                    uid = UID.ControlWindowContentButton,
                                    rectangle = {x = 12, y = 52, width = 150, height = 32},
                                    text = 'Click me',
                                }) then
                                state.window_clicks = state.window_clicks + 1
                            end
                            ugui.label({
                                uid = UID.ControlWindowClickCountLabel,
                                rectangle = {x = 176, y = 52, width = math.max(0, content_width - 212), height = 32},
                                text = 'Clicks: ' .. state.window_clicks,
                                color = black,
                                hittestable = false,
                            })
                        end)
                    end)
                    if result.new_position then
                        state.window_position = result.new_position
                        state.window_result_text = string.format('Window moved to (%.0f, %.0f).',
                            result.new_position.x, result.new_position.y)
                    end
                    if result.new_size then
                        state.window_size = {
                            x = math.max(220, result.new_size.x),
                            y = result.new_size.y,
                        }
                        state.window_result_text = string.format('Window resized to %.0f x %.0f.',
                            state.window_size.x, state.window_size.y)
                    end
                    if result.minimized then
                        state.window_result_text = 'Minimize requested.'
                    end
                    if result.maximized then
                        state.window_result_text = 'Maximize requested.'
                    end
                    if result.closed then
                        state.window_open = false
                        state.window_result_text = 'Window closed.'
                    end
                else
                    ugui.label({
                        uid = UID.ControlWindowContentLabel,
                        rectangle = {x = 18, y = 92, width = 280, height = 28},
                        text = 'The sample window is closed.',
                        color = black,
                        hittestable = false,
                    })
                    if ugui.button({
                            uid = UID.ControlWindowReopen,
                            rectangle = {x = 18, y = 132, width = 150, height = 32},
                            text = 'Reopen window',
                        }) then
                        state.window_open = true
                    end
                end
                ugui.label({
                    uid = UID.ControlWindowResultLabel,
                    rectangle = {
                        x = 18,
                        y = 76 + 180 + 8,
                        width = window_width,
                        height = 28,
                    },
                    text = state.window_result_text,
                    color = black,
                    hittestable = false,
                })
            end)
    end

    return cards
end

local function draw_tabs(window_width)
    local tab_widths = {}
    local total_width = 0
    local gap = 2
    for i = 1, #tab_names do
        local text_width = painter.measure_text(tab_names[i], {
            family = ugui.standard_styler.params.font_name,
            size = ugui.standard_styler.params.font_size,
        }).w
        tab_widths[i] = text_width + 18
        total_width = total_width + tab_widths[i]
    end
    total_width = total_width + gap * (#tab_names - 1)
    local x = math.max(8, (window_width - total_width) / 2)

    for i = 1, #tab_names do
        local selected = state.selected_tab == i
        if ugui.button({
                uid = UID[tab_uid_names[i]],
                rectangle = {x = x, y = 42, width = tab_widths[i], height = 26},
                text = tab_names[i],
            }) then
            state.selected_tab = i
        end
        x = x + tab_widths[i] + gap
    end
end

local stress_tabcontrol_uid_count = 1

local stress_control_builders = {
    {
        first_uid = UID.ControlStressButtons,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.button({uid = uid, rectangle = rectangle, text = string.format('B%02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressCarrouselButtons,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.carrousel_button({uid = uid, rectangle = rectangle, items = {'left', 'right'}, selected_index = index % 2 + 1})
        end,
    },
    {
        first_uid = UID.ControlStressComboboxes,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.combobox({uid = uid, rectangle = rectangle, items = stress_list_items, selected_index = index % #stress_list_items + 1})
        end,
    },
    {
        first_uid = UID.ControlStressJoysticks,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.joystick({uid = uid, rectangle = rectangle, position = {x = 0, y = 0}, mag = 0})
        end,
    },
    {
        first_uid = UID.ControlStressLabels,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.label({uid = uid, rectangle = rectangle, text = string.format('label_%02d', index), color = black})
        end,
    },
    {
        first_uid = UID.ControlStressListboxes,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.listbox({uid = uid, rectangle = rectangle, items = stress_list_items, selected_index = index % #stress_list_items + 1})
        end,
    },
    {
        first_uid = UID.ControlStressMenus,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.menu({uid = uid, rectangle = rectangle, items = stress_menu_items})
        end,
    },
    {
        first_uid = UID.ControlStressNumberboxes,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.numberbox({uid = uid, rectangle = rectangle, value = index, places = 2, show_negative = true})
        end,
    },
    {
        first_uid = UID.ControlStressPanels,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.panel({uid = uid, rectangle = rectangle})
        end,
    },
    {
        first_uid = UID.ControlStressScrollbars,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.scrollbar({uid = uid, rectangle = rectangle, value = 0.5, ratio = 0.35})
        end,
    },
    {
        first_uid = UID.ControlStressSpinners,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.spinner({uid = uid, rectangle = rectangle, value = index, increment = 1, minimum_value = 0, maximum_value = 99})
        end,
    },
    {
        first_uid = UID.ControlStressTabcontrols,
        uid_count = stress_tabcontrol_uid_count,
        place = function(uid, index, rectangle)
            ugui.tabcontrol({uid = uid, rectangle = rectangle, items = stress_tab_items, selected_index = 1})
        end,
    },
    {
        first_uid = UID.ControlStressTextboxes,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.textbox({uid = uid, rectangle = rectangle, text = string.format('text_%02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressToggleButtons,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.toggle_button({uid = uid, rectangle = rectangle, text = string.format('T%02d', index), is_checked = index % 2 == 0})
        end,
    },
    {
        first_uid = UID.ControlStressTrackbars,
        uid_count = 1,
        place = function(uid, index, rectangle)
            ugui.trackbar({uid = uid, rectangle = rectangle, value = 0.5})
        end,
    },
}

local function place_stress_controls(width, height)
    local columns = 10
    local rows = math.ceil(stress_instance_count / columns)
    local x_step = math.max(1, (width - 120 - 8) / (columns - 1))
    local y_step = math.max(1, (height - 60) / math.max(1, rows - 1))

    for builder_index = 1, #stress_control_builders do
        local builder = stress_control_builders[builder_index]
        local uid_count = builder.uid_count
        if type(uid_count) == 'function' then
            uid_count = uid_count()
        end
        for index = 1, stress_instance_count do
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

local function place_stress_nested_panels(level, width, height)
    if level > stress_panel_depth then
        place_stress_controls(width, height)
        return
    end

    local inset = 2
    local panel_width = math.max(1, width - inset * 2)
    local panel_height = math.max(1, height - inset * 2)
    ugui.panel({
        uid = UID.ControlStressNestedPanels + (level - 1) * 1,
        rectangle = {x = inset, y = inset, width = panel_width, height = panel_height},
        x_overflow = ugui.overflow.clip,
        y_overflow = ugui.overflow.clip,
    }, function()
        place_stress_nested_panels(level + 1, panel_width, panel_height)
    end)
end

local function draw_stress_content(window_width, window_height)
    local viewport_y = 82
    local viewport_width = math.max(1, window_width - 16)
    local viewport_height = math.max(1, window_height - viewport_y - 8)
    ugui.panel({
        uid = UID.ControlStressViewport,
        rectangle = {x = 8, y = viewport_y, width = viewport_width, height = viewport_height},
        fill = {r = 246, g = 247, b = 250},
        stroke = {r = 222, g = 225, b = 231},
        x_overflow = ugui.overflow.clip,
        y_overflow = ugui.overflow.clip,
        hittestable = false,
    }, function()
        place_stress_nested_panels(1, viewport_width, viewport_height)
    end)
end

local function draw_content(window_width, window_height)
    if state.selected_tab == 2 then
        draw_stress_content(window_width, window_height)
        return
    end

    local cards = make_cards(0)
    local content_width = math.min(900, window_width - 32)
    local viewport_width = content_width - 22
    local viewport_x = (window_width - content_width) / 2
    local viewport_y = 82
    local viewport_height = math.max(100, window_height - viewport_y - 16)
    local total_height = 14
    for i = 1, #cards do
        total_height = total_height + cards[i].height + 12
    end
    local scroll_max = math.max(0, total_height - viewport_height)
    local scroll = state.scroll[state.selected_tab] or 0

    local mouse = ugui.internal.environment.mouse_position
    if scroll_max > 0 and ugui.internal.point_in_rect(mouse, {
            x = viewport_x, y = viewport_y, width = viewport_width, height = viewport_height,
        }) then
        scroll = ugui.internal.clamp(scroll + ugui.internal.environment._scroll_delta.y * -0.06, 0, 1)
    end
    if scroll_max > 0 then
        scroll = ugui.scrollbar({
            uid = UID.ControlScrollbar,
            rectangle = {x = viewport_x + viewport_width + 7, y = viewport_y, width = 14, height = viewport_height},
            value = scroll,
            ratio = viewport_height / total_height,
        })
    else
        scroll = 0
    end
    state.scroll[state.selected_tab] = scroll

    ugui.panel({
        uid = UID.ControlViewport,
        rectangle = {x = viewport_x, y = viewport_y, width = viewport_width, height = viewport_height},
        fill = {r = 246, g = 247, b = 250},
        stroke = {r = 222, g = 225, b = 231},
        x_overflow = ugui.overflow.clip,
        y_overflow = ugui.overflow.clip,
        hittestable = false,
    }, function()
        local y = 14 - scroll * scroll_max
        for i = 1, #cards do
            local card = cards[i]
            make_card(card.uid, {x = 0, y = y, width = viewport_width - 4, height = card.height},
                card.title, card.subtitle, card.draw)
            y = y + card.height + 12
        end
    end)
end

emu.atpaint(function()
    begin_frame()
    local window = wgui.info()
    local window_width = window.width
    local window_height = window.height - 23

    local header_text<const> = "ugui demo"
    ugui.label({
        uid = UID.ControlHeader,
        rectangle = {x = 0, y = 8, width = window_width, height = 26},
        text = header_text,
        color = {r = 35, g = 42, b = 54},
        font_size = 16,
        align_x = ugui.alignment.center,
        hittestable = false,
    })
    local title_width = painter.measure_text(header_text, {
        family = ugui.standard_styler.params.font_name,
        size = 16,
    }).w
    local image_size = 22
    local image_gap = 8
    local group_width = title_width + image_size * 2 + image_gap * 2
    local group_x = (window_width - group_width) / 2
    ugui.panel({
        uid = UID.ControlHeaderLeftPanel,
        rectangle = {x = group_x, y = 10, width = image_size, height = image_size},
        background_image = background_image,
        background_repeat = 'no-repeat',
        background_size = {x = image_size, y = image_size},
    })
    ugui.panel({
        uid = UID.ControlHeaderRightPanel,
        rectangle = {x = group_x + image_size + image_gap * 2 + title_width, y = 10, width = image_size, height = image_size},
        background_image = background_image,
        background_repeat = 'no-repeat',
        background_size = {x = image_size, y = image_size},
    })
    draw_tabs(window_width)
    draw_content(window_width, window_height)

    end_frame()
end)
