--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

local source_path = debug.getinfo(1).source:sub(2):gsub('\\', '/')
local path_root = assert(source_path:match('^(.*)/[^/]+$')) .. '/'
dofile(path_root .. 'base.lua')

local tab_names = {
    'core', 'stress', 'stress2', 'button', 'toggle_button', 'textbox', 'joystick', 'listbox', 'scrollbar',
    'combobox', 'carrousel_button', 'panel', 'numberbox', 'label', 'spinner', 'tabcontrol', 'window',
    'checkbox', 'colorpicker', 'trackbar',
}

local tabcontrol_items = {'Overview', 'Details', 'Settings', 'More options'}
local window_titlebar_positions = {'top', 'left', 'right', 'bottom'}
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

local stress_instance_count = 50
local stress_panel_depth = 10
local stress2_depth = 10
local stress2_column_uid_count = stress2_depth * 10

local UID = UIDProvider.allocate_once('OverlappingControlsDemoTabsV38', function(enum_next)
    local card_uid_count = 1
    return {
        CardCoreTransforms = enum_next(),
        ControlCoreTransformSettings = enum_next(),
        ControlCoreTransformPreview = enum_next(),
        ControlCoreTransformLegend = enum_next(),
        CardCoreTransitions = enum_next(),
        ControlCoreTransitionSettings = enum_next(),
        ControlCoreTransitionPreview = enum_next(),
        MainTabcontrol = enum_next(1),

        CardCoreOverlap = enum_next(card_uid_count),
        CardCoreChildPosition = enum_next(card_uid_count),
        CardCoreAlignment = enum_next(card_uid_count),
        CardCoreClipChildren = enum_next(card_uid_count),
        CardCoreFontInheritance = enum_next(card_uid_count),
        CardCoreEnabled = enum_next(card_uid_count),
        CardCoreTooltips = enum_next(card_uid_count),
        CardCoreContextMenu = enum_next(card_uid_count),
        CardSpinner = enum_next(card_uid_count),
        CardTabcontrol = enum_next(card_uid_count),
        CardWindow = enum_next(card_uid_count),
        CardButtonBasic = enum_next(card_uid_count),
        CardButtonCustom = enum_next(card_uid_count),
        CardToggleChecked = enum_next(card_uid_count),
        CardTextAlignment = enum_next(card_uid_count),
        CardTextAuto = enum_next(card_uid_count),
        CardStickPositions = enum_next(card_uid_count),
        CardListLong = enum_next(card_uid_count),
        CardListHorizontal = enum_next(card_uid_count),
        CardListAuto = enum_next(card_uid_count),
        CardListNoSelection = enum_next(card_uid_count),
        CardListEmpty = enum_next(card_uid_count),
        CardScrollAxes = enum_next(card_uid_count),
        CardComboBasic = enum_next(card_uid_count),
        CardComboEditable = enum_next(card_uid_count),
        CardComboFontSize = enum_next(card_uid_count),
        CardCarouselSelection = enum_next(card_uid_count),
        CardPanelStyles = enum_next(card_uid_count),
        CardPanelImages = enum_next(card_uid_count),
        CardNumberValues = enum_next(card_uid_count),
        CardLabelStyles = enum_next(card_uid_count),
        CardLabelIcons = enum_next(card_uid_count),
        CardLabelRichText = enum_next(card_uid_count),
        CardLabelRichTextFit = enum_next(card_uid_count),
        CardButtonChildSlot = enum_next(card_uid_count),
        CardToggleChildSlot = enum_next(card_uid_count),
        CardTextboxChildSlot = enum_next(card_uid_count),
        CardJoystickChildSlot = enum_next(card_uid_count),
        CardListboxChildSlot = enum_next(card_uid_count),
        CardScrollbarChildSlot = enum_next(card_uid_count),
        CardComboboxChildSlot = enum_next(card_uid_count),
        CardCarouselChildSlot = enum_next(card_uid_count),
        CardPanelChildSlot = enum_next(card_uid_count),
        CardNumberboxChildSlot = enum_next(card_uid_count),
        CardLabelChildSlot = enum_next(card_uid_count),
        CardSpinnerChildSlot = enum_next(card_uid_count),
        CardTabcontrolChildSlot = enum_next(card_uid_count),

        ControlHeader = enum_next(1),
        ControlHeaderLeftPanel = enum_next(1),
        ControlHeaderRightPanel = enum_next(1),
        ControlViewport = enum_next(1),
        ControlViewportEnabled = enum_next(1),
        ControlCoreBackButton = enum_next(1),
        ControlCoreFrontButton = enum_next(1),
        ControlCoreOverlapSwap = enum_next(1),
        ControlCoreClipButton = enum_next(1),
        ControlCoreMovingButton = enum_next(1),
        ControlCoreAlignmentOuterButton = enum_next(1),
        ControlCoreAlignmentInnerButton = enum_next(1),
        ControlCoreClipParentButton = enum_next(1),
        ControlCoreFontParentButton = enum_next(1),
        ControlCoreFontOverrideButton = enum_next(1),
        ControlCoreFontInheritedLabel = enum_next(1),
        ControlCoreEnabledButton = enum_next(1),
        ControlCoreEnabledToggle = enum_next(1),
        ControlCoreTooltipNormal = enum_next(1),
        ControlCoreTooltipLong = enum_next(1),
        ControlCoreTooltipTall = enum_next(1),
        ControlCoreContextMenu = enum_next(1),
        ControlCoreContextMenuResult = enum_next(1),
        ControlButtonBasic = enum_next(1),
        ControlButtonDisabled = enum_next(1),
        ControlButtonCustom = enum_next(1),
        ControlRichTextButton = enum_next(1),
        ControlToggleChecked = enum_next(1),
        ControlRichTextPlaintext = enum_next(1),
        ControlTextStart = enum_next(1),
        ControlTextCenter = enum_next(1),
        ControlTextEnd = enum_next(1),
        ControlTextAuto = enum_next(1),
        ControlStickCenter = enum_next(1),
        ControlStickUpper = enum_next(1),
        ControlStickLower = enum_next(1),
        ControlListLong = enum_next(1),
        ControlListHorizontal = enum_next(1),
        ControlListAuto = enum_next(1),
        ControlListNoSelection = enum_next(1),
        ControlListEmpty = enum_next(1),
        ControlRichTextList = enum_next(1),
        ControlScrollHorizontal = enum_next(1),
        ControlScrollVertical = enum_next(1),
        ControlComboBasic = enum_next(1),
        ControlComboEditable = enum_next(1),
        ControlComboFontSize = enum_next(1),
        ControlRichTextHorizontalAlignment = enum_next(1),
        ControlRichTextVerticalAlignment = enum_next(1),
        ControlCarouselSelection = enum_next(1),
        ControlCoreMovingPanel = enum_next(1),
        ControlCoreClipPanel = enum_next(1),
        ControlCoreEnabledPanel = enum_next(1),
        ControlPanelBlue = enum_next(1),
        ControlPanelDashed = enum_next(1),
        ControlPanelImage = enum_next(1),
        ControlPanelBackground = enum_next(1),
        ControlPanelRepeatX = enum_next(1),
        ControlPanelRepeatY = enum_next(1),
        ControlPanelNoRepeat = enum_next(1),
        ControlPanelCover = enum_next(1),
        ControlPanelContain = enum_next(1),
        ControlPanelNineSlice = enum_next(1),
        ControlPanelPainterImage = enum_next(1),
        ControlNumberPositive = enum_next(1),
        ControlNumberNegative = enum_next(1),
        ControlCoreMovingX = enum_next(1),
        ControlCoreEnabledCount = enum_next(1),
        ControlTextCaptionStart = enum_next(1),
        ControlTextCaptionCenter = enum_next(1),
        ControlTextCaptionEnd = enum_next(1),
        ControlLabelHitTest = enum_next(1),
        ControlLabelWingdings = enum_next(1),
        ControlLabelConsolas = enum_next(1),
        ControlLabelIcons = enum_next(#icon_gallery),
        ControlRichTextLabel = enum_next(1),
        ControlRichTextFit = enum_next(1),
        ControlPlaintextFit = enum_next(1),
        ControlSimpleTextFit = enum_next(1),
        ControlPanelRepeatLabel = enum_next(1),
        ControlPanelRepeatXLabel = enum_next(1),
        ControlPanelRepeatYLabel = enum_next(1),
        ControlPanelNoRepeatLabel = enum_next(1),
        ControlPanelCoverLabel = enum_next(1),
        ControlPanelContainLabel = enum_next(1),
        ControlPanelNineSliceLabel = enum_next(1),
        ControlPanelPainterImageLabel = enum_next(1),

        ControlStressViewport = enum_next(1),
        ControlStressNestedPanels = enum_next(10),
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
        ControlStressCheckboxes = enum_next(stress_instance_count),
        ControlStressColorpickers = enum_next(stress_instance_count),
        ControlStressWindows = enum_next(stress_instance_count),
        ControlStress2Viewport = enum_next(1),
        ControlStress2Caption = enum_next(1),
        ControlStress2Columns = enum_next(stress2_column_uid_count * stress_instance_count),
        ControlSpinnerDefault = enum_next(1),
        ControlSpinnerBounded = enum_next(1),
        ControlSpinnerHorizontal = enum_next(1),
        ControlTabcontrol = enum_next(1),
        ControlWindow = enum_next(1),
        ControlWindowContentPanel = enum_next(1),
        ControlWindowContentLabel = enum_next(1),
        ControlWindowClickCountLabel = enum_next(1),
        ControlWindowResultLabel = enum_next(1),
        ControlWindowContentButton = enum_next(1),
        ControlWindowReopen = enum_next(1),
        ControlWindowEnabledToggle = enum_next(1),
        ControlWindowDraggableToggle = enum_next(1),
        ControlWindowResizableToggle = enum_next(1),
        ControlWindowMinimizableToggle = enum_next(1),
        ControlWindowMaximizableToggle = enum_next(1),
        ControlWindowClosableToggle = enum_next(1),
        ControlWindowTitlebarSizeLabel = enum_next(1),
        ControlWindowTitlebarSizeSpinner = enum_next(1),
        ControlWindowResizeGripSizeLabel = enum_next(1),
        ControlWindowResizeGripSizeSpinner = enum_next(1),
        ControlWindowTitlebarPositionLabel = enum_next(1),
        ControlWindowTitlebarPosition = enum_next(1),
        ControlTabcontrolPanel = enum_next(1),
        ControlTabcontrolLabel = enum_next(1),
        ControlSpinnerDefaultLabel = enum_next(1),
        ControlSpinnerBoundedLabel = enum_next(1),
        ControlSpinnerHorizontalLabel = enum_next(1),

        ControlButtonChildSlot = enum_next(1),
        ControlButtonChildLabel = enum_next(1),
        ControlToggleChildSlot = enum_next(1),
        ControlToggleChildLabel = enum_next(1),
        ControlTextboxChildSlot = enum_next(1),
        ControlTextboxChildLabel = enum_next(1),
        ControlJoystickChildSlot = enum_next(1),
        ControlJoystickChildLabel = enum_next(1),
        ControlListboxChildSlot = enum_next(1),
        ControlListboxChildLabel = enum_next(1),
        ControlScrollbarChildSlot = enum_next(1),
        ControlScrollbarChildLabel = enum_next(1),
        ControlComboboxChildSlot = enum_next(1),
        ControlComboboxChildLabel = enum_next(1),
        ControlCarouselChildSlot = enum_next(1),
        ControlCarouselChildLabel = enum_next(1),
        ControlPanelChildSlot = enum_next(1),
        ControlPanelChildLabel = enum_next(1),
        ControlNumberboxChildSlot = enum_next(1),
        ControlNumberboxChildLabel = enum_next(1),
        ControlLabelChildSlot = enum_next(1),
        ControlLabelChildLabel = enum_next(1),
        ControlSpinnerChildSlot = enum_next(1),
        ControlSpinnerChildLabel = enum_next(1),
        ControlTabcontrolChildSlot = enum_next(1),
        ControlTabcontrolChildLabel = enum_next(1),
        CardCoreTextColorInheritance = enum_next(card_uid_count),
        ControlCoreTextColorPanel = enum_next(1),
        ControlCoreTextColorLabel = enum_next(1),
        ControlCoreFontSizePanel = enum_next(1),
        ControlCoreFontSizeLabel = enum_next(1),
        ControlCoreFontNamePanel = enum_next(1),
        ControlCoreFontNameLabel = enum_next(1),
        ControlCoreTextAntialiasPanel = enum_next(1),
        ControlCoreTextAntialiasLabel = enum_next(1),
        CardCoreComboboxOpacity = enum_next(card_uid_count),
        ControlCoreOpacityCombobox = enum_next(1),
        ControlCoreOpacityTrackbar = enum_next(1),
        ControlCoreOpacityLabel = enum_next(1),
        CardCorePadding = enum_next(card_uid_count),
        ControlCorePaddingButton = enum_next(1),
        ControlCorePaddingPlTrackbar = enum_next(1),
        ControlCorePaddingPtTrackbar = enum_next(1),
        ControlCorePaddingPrTrackbar = enum_next(1),
        ControlCorePaddingPbTrackbar = enum_next(1),
        ControlCorePaddingPlLabel = enum_next(1),
        ControlCorePaddingPtLabel = enum_next(1),
        ControlCorePaddingPrLabel = enum_next(1),
        ControlCorePaddingPbLabel = enum_next(1),
        CardCheckboxChecked = enum_next(card_uid_count),
        CardCheckboxChildSlot = enum_next(card_uid_count),
        ControlCheckboxChecked = enum_next(1),
        ControlCheckboxChildSlot = enum_next(1),
        ControlCheckboxChildLabel = enum_next(1),
        ControlCheckboxWidthTrackbar = enum_next(1),
        ControlCheckboxHeightTrackbar = enum_next(1),
        ControlCheckboxWidthLabel = enum_next(1),
        ControlCheckboxHeightLabel = enum_next(1),
        ControlCheckboxEnabledToggle = enum_next(1),
        CardCoreStyleMerge = enum_next(card_uid_count),
        ControlCoreStyleDefaultButton = enum_next(1),
        ControlCoreStyleOverrideButton = enum_next(1),
        ControlCoreIconSizePanel = enum_next(1),
        ControlCoreIconSizeLabel = enum_next(1),
        ControlCoreTextWrapCheckbox = enum_next(1),
        ControlCoreTextClipCheckbox = enum_next(1),
        ControlCoreTextFitCheckbox = enum_next(1),
        ControlCoreTextAlignXCarrousel = enum_next(1),
        ControlCoreTextAlignYCarrousel = enum_next(1),
        CardColorpicker = enum_next(card_uid_count),
        ControlColorpicker = enum_next(1),
        ControlColorpickerShape = enum_next(1),
        ControlColorpickerBand = enum_next(1),
        ControlColorpickerEnabled = enum_next(1),
        ControlColorpickerSwatch = enum_next(1),
        ControlColorpickerValue = enum_next(1),
        CardTrackbar = enum_next(card_uid_count),
        ControlTrackbar = enum_next(1),
        ControlTrackbarOrientation = enum_next(1),
        ControlTrackbarPalette = enum_next(1),
        ControlTrackbarThickness = enum_next(1),
        ControlTrackbarBarWidth = enum_next(1),
        ControlTrackbarBarHeight = enum_next(1),
        ControlTrackbarValueLabel = enum_next(1),
        ControlTrackbarThicknessLabel = enum_next(1),
        ControlTrackbarBarWidthLabel = enum_next(1),
        ControlTrackbarBarHeightLabel = enum_next(1),
        CardCoreRotation = enum_next(card_uid_count),
        ControlCoreRotationPanel = enum_next(1),
        ControlCoreRotationLabel = enum_next(1),
        ControlCoreRotationButton = enum_next(1),
        ControlCoreRotationCheckbox = enum_next(1),
        ControlCoreRotationAngleLabel = enum_next(1),
        ControlCoreRotationTrackbar = enum_next(1),
        CardCoreLengthArithmetic = enum_next(card_uid_count),
        ControlCoreLengthPanel = enum_next(1),
        ControlCoreLengthButton = enum_next(1),
        ControlCoreLengthPercentTrackbar = enum_next(1),
        ControlCoreLengthOffsetTrackbar = enum_next(1),
        ControlCoreLengthPercentLabel = enum_next(1),
        ControlCoreLengthOffsetLabel = enum_next(1),
        CardCoreOverflow = enum_next(card_uid_count),
        ControlCoreOverflowPanel = enum_next(1),
        ControlCoreOverflowButton = enum_next(1),
        ControlCoreOverflowXCarrousel = enum_next(1),
        ControlCoreOverflowYCarrousel = enum_next(1),
        ControlCoreOverflowXLabel = enum_next(1),
        ControlCoreOverflowYLabel = enum_next(1),
        CardCoreStacks = enum_next(card_uid_count),
        ControlCoreStackPanels = enum_next(2),
        ControlCoreStackLabels = enum_next(2),
        ControlCoreStackButtons = enum_next(4),
        Fixme = enum_next(1),
        PageLayout = enum_next(1),
        CardViewportLayout = enum_next(1),
        HeaderLayout = enum_next(1),
        ToolbarLayout = enum_next(1),
        TabcontrolLayout = enum_next(1),
        ControlCoreRotationActionsRow = enum_next(1),
        ControlCoreFontChildrenRow = enum_next(1),
        ControlCoreTextOptionsRow = enum_next(1),
        ControlCoreTextAlignmentsRow = enum_next(1),
        ControlCoreTextPropertiesRow = enum_next(1),
        ControlCoreStylesRow = enum_next(1),
        ControlCoreTooltipsRow = enum_next(1),
        ControlButtonStatesRow = enum_next(1),
        ControlTextAlignmentRow = enum_next(1),
        ControlTextAlignmentColumns = enum_next(3),
        ControlStickPositionsRow = enum_next(1),
        ControlScrollAxesRow = enum_next(1),
        ControlPanelStylesLayout = enum_next(1),
        ControlPanelImagesLayout = enum_next(1),
        ControlPanelImageCells = enum_next(8),
        ControlNumberValuesLayout = enum_next(1),
        ControlLabelStylesLayout = enum_next(1),
        ControlLabelIconsLayout = enum_next(1),
        ControlRichTextLayout = enum_next(1),
        ControlRichTextOptionsLayout = enum_next(1),
        ControlLabelFitLayout = enum_next(1),
        ControlWindowLayout = enum_next(1),
        ControlWindowOptionsLayout = enum_next(1),
        ControlWindowStage = enum_next(1),
        ControlColorpickerLayout = enum_next(1),
        ControlColorpickerOptionsLayout = enum_next(1),
        ControlStressCells = enum_next(stress_instance_count),
        ControlStress2Root = enum_next(1),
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
    viewport_enabled = true,
    plaintext = false,
    checked = true,
    checkbox_checked = true,
    checkbox_width = 300,
    checkbox_height = 13,
    checkbox_enabled = true,
    text = {'Hello world', 'Centered text', 'Right-aligned text'},
    text_auto = 'This textbox sizes itself to its text.',
    richtext_align_x = ugui.alignment.center,
    richtext_align_y = ugui.alignment.center,
    richtext_selected_index = 1,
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
    context_menu_result = nil,
    combo_font_size_index = 1,
    carousel_index = 1,
    enabled_outer = true,
    moving_button = 0,
    front_button_on_top = true,
    combobox_opacity = 1,
    combobox_opacity_selected_index = 1,
    button_padding = {pl = 0, pt = 0, pr = 0, pb = 0},
    label_layout_wrap = false,
    label_layout_clip = false,
    label_layout_fit = false,
    label_layout_align_x_index = 2,
    label_layout_align_y_index = 2,
    scroll_horizontal = 0.35,
    scroll_vertical = 0.55,
    colorpicker_color = {r = 1, g = 0.2, b = 0.05, a = 1},
    colorpicker_shape_index = 1,
    colorpicker_band_index = 1,
    colorpicker_enabled = true,
    trackbar_value = 0.45,
    trackbar_orientation_index = 1,
    trackbar_palette_index = 1,
    trackbar_thickness = 2,
    trackbar_bar_width = 6,
    trackbar_bar_height = 16,
    core_rotation_value = 0.5,
    core_rotation_clicks = 0,
    core_rotation_checked = true,
    core_length_percent = 0.55,
    core_length_offset = 18,
    core_overflow_x_index = 1,
    core_overflow_y_index = 1,
}

local richtext_alignments = {
    'Start [icon:arrow_left]',
    'Center [icon:arrow_up]',
    'End [icon:arrow_right]',
}
local label_layout_alignments = {'Start', 'Center', 'End'}
local overflow_values = {'visible', 'clip', 'scroll'}
local label_layout_alignment_values = {
    ugui.alignment.start,
    ugui.alignment.center,
    ugui.alignment['end'],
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


local stress_panel_depth = 10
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

local background_image = assert(painter.load_image(path_root .. '../assets/ugui.png'))
local broadband_image = assert(painter.load_image(path_root .. '../assets/breitbandgraphics.png'))
local nineslice_image = assert(painter.load_image(path_root .. 'res/ninesliced.png'))

local function make_card(uid, title, subtitle, draw_contents)
    ugui.panel({
        uid = uid,
        layout = ugui.flex():direction('column'):gap(8):align_items('start'):shrink(0),
        w = ugui.pct(1) - ugui.px(32),
        px = 16,
        py = 16,
        fill = {r = 255, g = 255, b = 255},
        stroke = {r = 215, g = 220, b = 228},
        stroke_style = {width = 1},
        border_radius = {x = 8, y = 8},
        x_overflow = 'clip',
        y_overflow = 'clip',
    }, function()
        ugui.label({
            uid = 1,
            w = ugui.pct(1),
            text = title,
            text_color = {r = 30, g = 36, b = 48},
            font_size = 16,
            hittestable = false,
        })
        ugui.label({
            uid = 2,
            w = ugui.pct(1),
            text = subtitle,
            text_color = {r = 90, g = 96, b = 108},
            font_size = 12,
            hittestable = false,
            wrap = true,
        })
        ugui.panel({
            uid = 3,
            layout = ugui.flex():direction('column'):gap(12):align_items('start'):shrink(0),
            w = ugui.pct(1),
        }, function()
            draw_contents(ugui.pct(1))
        end)
    end)
end

local function draw_child_slot_label(uid)
    ugui.label({
        uid = uid,
        x = 8,
        y = 8,
        w = 160,
        h = 26,
        text = 'Slot',
        text_color = {r = 255, g = 255, b = 255},
        fill = {r = 255, g = 0, b = 0},
        align_x = ugui.alignment.center,
        align_y = ugui.alignment.center,
        hittestable = false,
    })
end

local function make_cards()
    local cards = {}
    local function add(id, title, subtitle, draw)
        cards[#cards + 1] = {
            uid = UID['Card' .. id],
            title = title,
            subtitle = subtitle,
            draw = draw,
        }
    end

    if state.selected_tab == 1 then
        add('CoreOverlap', 'Z-Index',
            'Sibling controls can specify a Z-index to influence how they are ordered.',
            function()
                ugui.panel({
                    uid = UID.Fixme,
                    layout = ugui.flex():gap(10):align_items('start'),
                }, function()
                    local rear_z = state.front_button_on_top and 0 or 1
                    local front_z = state.front_button_on_top and 1 or 0
                    ugui.button({
                        uid = UID.ControlCoreBackButton,
                        layout = ugui.flex():shrink(0),
                        p = 10,
                        text = 'Rear button',
                        z_index = rear_z,
                    })
                    ugui.button({
                        uid = UID.ControlCoreFrontButton,
                        layout = ugui.flex():shrink(0),
                        x = -30,
                        p = 10,
                        text = 'Front button',
                        z_index = front_z,
                    })
                    if ugui.button({
                            uid = UID.ControlCoreOverlapSwap,
                            layout = ugui.flex():shrink(0),
                            text = 'Switch z order',
                        }) then
                        state.front_button_on_top = not state.front_button_on_top
                    end
                end)
            end)
        add('CoreChildPosition', 'Child positioning',
            'The child button is positioned relative to its moving parent panel.',
            function()
                local moving_x = (math.sin((type(love) == 'table' and love.timer.getTime() or os.clock())) + 1) * 65
                ugui.panel({
                    uid = UID.ControlCoreMovingPanel,
                    x = moving_x,
                    w = ugui.auto() + ugui.px(8),
                    h = ugui.auto() + ugui.px(8),
                    fill = {r = 225, g = 239, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                    stroke_style = {width = 2},
                }, function()
                    ugui.label({
                        uid = UID.ControlCoreMovingX,
                        x = 10,
                        y = 10,
                        w = 95,
                        h = 20,
                        text = string.format('Parent x: %.0f', moving_x),
                        text_color = black,
                        hittestable = false,
                    })
                    ugui.button({
                        uid = UID.ControlCoreMovingButton,
                        x = 112,
                        y = 22,
                        w = 130,
                        h = 42,
                        text = 'Child button',
                    })
                end)
            end)
        add('CoreTransforms', 'Transforms and fill',
            'Translate, choose a local origin, scale (including zero and reflection), and edit the panel fill.',
            function(width)
                local values = state.transform
                ugui.panel({
                    uid = UID.ControlCoreTransformSettings,
                    w = width, h = 266,
                }, function()
                    local column_width = (width - 52) / 2
                    for i, field in ipairs(transform_fields) do
                        local x = ((i - 1) % 2) * (column_width + 16)
                        local y = math.floor((i - 1) / 2) * 44
                        local normalized = ugui.trackbar({
                            uid = i * 2,
                            x = x, y = y + 22, w = column_width, h = 18,
                            value = (values[field.key] - field.min) / (field.max - field.min),
                        })
                        -- Quantization makes zero scale reachable and keeps RGBA integral.
                        local precision = 10 ^ field.decimals
                        local quantized = math.floor((field.min + normalized * (field.max - field.min))
                            * precision + 0.5)
                        values[field.key] = field.decimals == 0 and quantized or quantized / precision
                        ugui.label({
                            uid = i * 2 + 1,
                            x = x, y = y, w = column_width, h = 20,
                            text = string.format('%s = %.' .. field.decimals .. 'f  [%g .. %g]',
                                i > 6 and 'fill.' .. field.key or field.key, values[field.key], field.min, field.max),
                            text_color = black,
                            hittestable = false,
                        })
                    end
                    if ugui.button({
                            uid = 1,
                            x = 0, y = 230, w = 120, h = 30,
                            text = 'Reset',
                        }) then
                        for _, field in ipairs(transform_fields) do
                            values[field.key] = field.default
                        end
                        state.transform_clicks = 0
                    end
                    ugui.label({
                        uid = 22,
                        x = 136, y = 230, w = width - 172, h = 30,
                        text = 'Child clicks: ' .. state.transform_clicks,
                        text_color = black,
                        hittestable = false,
                    })
                end)
                ugui.panel({
                    uid = UID.ControlCoreTransformPreview,
                    w = width, h = 250,
                    fill = {r = 245, g = 247, b = 250},
                    stroke = {r = 190, g = 200, b = 215},
                    x_overflow = ugui.overflow.clip,
                    y_overflow = ugui.overflow.clip,
                }, function()
                    local x = (width - 36 - 180) / 2
                    local y = 80
                    ugui.panel({
                        uid = 1,
                        x = x, y = y, w = 180, h = 90,
                        fill = {r = 0, g = 0, b = 0, a = 0},
                        stroke = {r = 110, g = 120, b = 135},
                        stroke_style = {width = 1},
                        hittestable = false,
                    })
                    ugui.panel({
                        uid = 2,
                        x = x, y = y, w = 180, h = 90,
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
                                x = 20, y = 25, w = 140, h = 40,
                                text = 'Click transformed child',
                            }) then
                            state.transform_clicks = state.transform_clicks + 1
                        end
                    end)
                    for i = 1, 2 do
                        ugui.panel({
                            uid = 2 + i,
                            x = x + values.cx - (i == 1 and 6 or 1),
                            y = y + values.cy - (i == 1 and 1 or 6),
                            w = i == 1 and 12 or 2,
                            h = i == 1 and 2 or 12,
                            fill = {r = 210, g = 45, b = 60},
                            hittestable = false,
                        })
                    end
                end)
                ugui.label({
                    uid = UID.ControlCoreTransformLegend,
                    w = width, h = 38,
                    text = 'Preview: 180 x 90 panel. Outline: original layout. Red cross: local origin before translation.\nThe child inherits transforms and hit testing; zero scale collapses that axis.',
                    text_color = black,
                    font_size = 12,
                    hittestable = false,
                    wrap = true,
                })
            end)
        add('CoreTransitions', 'Transitions',
            'Configure enter and exit independently, then show or hide the preview to trigger them.',
            function(width)
                local values = state.transition
                ugui.panel({
                    uid = UID.ControlCoreTransitionSettings,
                    w = width, h = 370,
                }, function()
                    local column_width = (width - 52) / 2
                    local function draw_settings(uid, x, title, settings)
                        ugui.panel({
                            uid = uid,
                            x = x, y = 0, w = column_width, h = 320,
                        }, function()
                            ugui.label({
                                uid = 1,
                                x = 0, y = 0, w = ugui.pct(1), h = 22,
                                text = title,
                                text_color = black,
                                font_size = 14,
                            })
                            settings.kind = ugui.carrousel_button({
                                uid = 2,
                                x = 0, y = 28, w = ugui.pct(1), h = 28,
                                items = transition_items,
                                selected_index = settings.kind,
                            })
                            settings.easing = ugui.combobox({
                                uid = 3,
                                x = 0, y = 62, w = ugui.pct(1), h = 28,
                                items = easing_items,
                                selected_index = settings.easing,
                            })
                            for i, field in ipairs(transition_fields) do
                                if i <= 3 or settings.kind == 2 then
                                    local y = 100 + (i - 1) * 44
                                    local normalized = ugui.trackbar({
                                        uid = i * 2 + 2,
                                        x = 0, y = y + 22, w = ugui.pct(1), h = 18,
                                        value = (settings[field.key] - field.min) / (field.max - field.min),
                                    })
                                    local precision = 10 ^ field.decimals
                                    settings[field.key] = math.floor((field.min + normalized * (field.max - field.min))
                                        * precision + 0.5) / precision
                                    ugui.label({
                                        uid = i * 2 + 3,
                                        x = 0, y = y, w = ugui.pct(1), h = 20,
                                        text = string.format('%s = %.' .. field.decimals .. 'f', field.label, settings[field.key]),
                                        text_color = black,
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
                            x = 0, y = 334, w = column_width, h = 30,
                            text = values.visible and 'Hide preview' or 'Show preview',
                        }) then
                        values.visible = not values.visible
                    end
                    ugui.PREFERS_REDUCED_MOTION = ugui.toggle_button({
                        uid = 4,
                        x = column_width + 16, y = 334, w = column_width, h = 30,
                        text = 'Reduced motion',
                        is_checked = ugui.PREFERS_REDUCED_MOTION,
                    })
                end)
                ugui.panel({
                    uid = UID.ControlCoreTransitionPreview,
                    w = width, h = 120,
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
                        local button_width = 160
                        ugui.button({
                            uid = 1,
                            x = (column_width - button_width) / 2, y = 40, w = button_width, h = 40,
                            text = 'Transition preview',
                            in_transition = make_transition(values.enter),
                            out_transition = make_transition(values.exit),
                        })
                        ugui.panel({
                            uid = 2,
                            x = column_width + 16, y = 16, w = column_width, h = 88,
                            fill = {r = 225, g = 239, b = 255},
                            stroke = {r = 45, g = 100, b = 175},
                        }, function()
                            ugui.button({
                                uid = 1,
                                x = ugui.align(0.5), y = 24, w = button_width, h = 40,
                                text = 'Child transition',
                                in_transition = make_transition(values.enter),
                                out_transition = make_transition(values.exit),
                            })
                        end)
                    end
                end)
            end)
        add('CoreAlignment', 'Aligned child positions',
            'ugui.align() centers a control within the remaining parent space on each axis.',
            function()
                local alignment_x = (math.sin((type(love) == 'table' and love.timer.getTime() or os.clock())) + 1) / 2
                local alignment_y = (math.cos((type(love) == 'table' and love.timer.getTime() or os.clock())) + 1) / 2
                ugui.button({
                    uid = UID.ControlCoreAlignmentOuterButton,
                    w = ugui.pct(1),
                    h = 130,
                    text = 'Parent button',
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreAlignmentInnerButton,
                        x = ugui.align(alignment_x),
                        y = ugui.align(alignment_y),
                        w = 120,
                        h = 34,
                        text = 'Aligned child',
                    })
                end)
            end)
        add('CoreStacks', 'Horizontal and vertical flex layouts',
            'Panels arrange children with ugui.flex():direction("row" or "column"):gap(size).',
            function()
                local directions = {'row', 'column'}
                local gaps = {8, 12}
                for index, direction in ipairs(directions) do
                    ugui.panel({
                        uid = UID.ControlCoreStackPanels + (index - 1),
                        w = ugui.auto(),
                        h = ugui.auto(),
                        p = 10,
                        layout = ugui.flex():direction(direction):gap(gaps[index]):align_items('start'),
                        fill = {r = 238, g = 246, b = 255},
                        stroke = {r = 45, g = 100, b = 175},
                        stroke_style = {width = 1},
                    }, function()
                        ugui.label({
                            uid = UID.ControlCoreStackLabels + (index - 1),
                            layout = ugui.flex():shrink(0),
                            x = math.sin((type(love) == 'table' and love.timer.getTime() or os.clock()) * 5) * 20,
                            y = math.sin((type(love) == 'table' and love.timer.getTime() or os.clock()) * 5) * 20,
                            w = ugui.auto(),
                            h = ugui.auto(),
                            text = string.format('%s flex: %d px gap', direction, gaps[index]),
                            text_color = black,
                            hittestable = false,
                        })
                        for button_index, text in ipairs({'Short', 'Longer button'}) do
                            ugui.button({
                                uid = UID.ControlCoreStackButtons
                                    + ((index - 1) * 2 + button_index - 1),
                                layout = ugui.flex():shrink(0),
                                w = ugui.auto(),
                                h = ugui.auto(),
                                p = 8,
                                text = text,
                            })
                        end
                    end)
                end
            end)
        add('CoreLengthArithmetic', 'Calculated child position',
            'x = ugui.pct(percent) - ugui.px(offset); at 100%, the button edge is inset by the pixel offset.',
            function()
                local preview_width = ugui.pct(1)
                local percent_min, percent_max = 0, 1
                local offset_max = 40

                ugui.panel({
                    uid = UID.ControlCoreLengthPanel,
                    w = preview_width,
                    maxw = 480,
                    h = 72,
                    fill = {r = 238, g = 246, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                    stroke_style = {width = 2},
                    x_overflow = 'clip',
                    y_overflow = 'clip',
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreLengthButton,
                        x = ugui.pct(state.core_length_percent) - ugui.px(state.core_length_offset),
                        y = 16,
                        w = ugui.pct(0.3),
                        maxw = 120,
                        h = 38,
                        text = 'Button',
                    })
                end)

                ugui.label({
                    uid = UID.ControlCoreLengthPercentLabel,
                    w = ugui.pct(1),
                    h = 18,
                    text = string.format('Available travel: %.0f%%', state.core_length_percent * 100),
                    text_color = black,
                    hittestable = false,
                })
                state.core_length_percent = percent_min + ugui.trackbar({
                    uid = UID.ControlCoreLengthPercentTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = (state.core_length_percent - percent_min) / (percent_max - percent_min),
                }) * (percent_max - percent_min)

                ugui.label({
                    uid = UID.ControlCoreLengthOffsetLabel,
                    w = ugui.pct(1),
                    h = 18,
                    text = string.format('Pixel offset: %d px', state.core_length_offset),
                    text_color = black,
                    hittestable = false,
                })
                state.core_length_offset = math.floor(ugui.trackbar({
                    uid = UID.ControlCoreLengthOffsetTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = state.core_length_offset / offset_max,
                }) * offset_max + 0.5)
            end)
        add('CoreRotation', 'Rotated panel and children',
            'Drag the trackbar to rotate the panel and its child controls. The button remains clickable as it rotates.',
            function()
                local rotation_degrees = state.core_rotation_value * 360
                ugui.panel({
                    uid = UID.ControlCoreRotationPanel,
                    w = 226,
                    h = 98,
                    px = 12,
                    pt = 8,
                    pb = 12,
                    layout = ugui.flex():direction('column'):gap(10):align_items('start'),
                    rotate_z = math.rad(rotation_degrees),
                    fill = {r = 238, g = 246, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                    stroke_style = {width = 2},
                }, function()
                    ugui.label({
                        uid = UID.ControlCoreRotationLabel,
                        w = ugui.pct(1),
                        h = 24,
                        text = 'Children rotate with their parent',
                        text_color = black,
                        hittestable = false,
                    })
                    ugui.panel({
                        uid = UID.ControlCoreRotationActionsRow,
                        w = ugui.pct(1),
                        layout = ugui.flex():wrap(true):gap(8):align_items('center'),
                    }, function()
                        if ugui.button({
                                uid = UID.ControlCoreRotationButton,
                                layout = ugui.flex():shrink(0),
                                w = 128,
                                h = 38,
                                text = 'Clicks: ' .. state.core_rotation_clicks,
                            }) then
                            state.core_rotation_clicks = state.core_rotation_clicks + 1
                        end
                        state.core_rotation_checked = ugui.checkbox({
                            uid = UID.ControlCoreRotationCheckbox,
                            layout = ugui.flex():gap(4):shrink(0),
                            w = 90,
                            h = 28,
                            text = 'Enabled',
                            checked = state.core_rotation_checked,
                        })
                    end)
                end)
                ugui.label({
                    uid = UID.ControlCoreRotationAngleLabel,
                    w = ugui.pct(1),
                    h = 18,
                    text = string.format('Rotation: %.0f°', rotation_degrees),
                    text_color = black,
                    hittestable = false,
                })
                state.core_rotation_value = ugui.trackbar({
                    uid = UID.ControlCoreRotationTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = state.core_rotation_value,
                })
            end)
        add('CoreOverflow', 'Child overflow',
            'Choose whether overflowing children remain visible, are clipped, or can be scrolled on each axis.',
            function()
                local panel_width = ugui.pct(1)
                ugui.panel({
                    uid = UID.ControlCoreOverflowPanel,
                    w = panel_width,
                    minw = 150,
                    maxw = 360,
                    h = 92,
                    fill = {r = 225, g = 239, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                    stroke_style = {width = 2},
                    x_overflow = overflow_values[state.core_overflow_x_index],
                    y_overflow = overflow_values[state.core_overflow_y_index],
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreOverflowButton,
                        x = ugui.pct(1) - ugui.px(76),
                        y = 58,
                        w = 140,
                        h = 48,
                        text = 'Overflowing child',
                    })
                end)

                ugui.label({
                    uid = UID.ControlCoreOverflowXLabel,
                    w = ugui.pct(1),
                    h = 18,
                    text = 'Horizontal overflow',
                    text_color = black,
                    hittestable = false,
                })
                state.core_overflow_x_index = ugui.carrousel_button({
                    uid = UID.ControlCoreOverflowXCarrousel,
                    w = ugui.pct(1),
                    h = 28,
                    items = overflow_values,
                    selected_index = state.core_overflow_x_index,
                    font_size = 12,
                })
                ugui.label({
                    uid = UID.ControlCoreOverflowYLabel,
                    w = ugui.pct(1),
                    h = 18,
                    text = 'Vertical overflow',
                    text_color = black,
                    hittestable = false,
                })
                state.core_overflow_y_index = ugui.carrousel_button({
                    uid = UID.ControlCoreOverflowYCarrousel,
                    w = ugui.pct(1),
                    h = 28,
                    items = overflow_values,
                    selected_index = state.core_overflow_y_index,
                    font_size = 12,
                })
            end)
        add('CoreFontInheritance', 'Inherited font properties',
            'Children inherit font properties; wrap, clip, fit, and alignment apply directly to the child label.',
            function()
                ugui.button({
                    uid = UID.ControlCoreFontParentButton,
                    w = ugui.pct(1) - ugui.px(24),
                    maxw = 376,
                    minh = 88,
                    p = 12,
                    text = 'Large-font parent',
                    font_size = 20,
                }, function()
                    ugui.panel({
                        uid = UID.ControlCoreFontChildrenRow,
                        w = ugui.pct(1),
                        h = ugui.pct(1),
                        layout = ugui.flex():wrap(true):gap(12):align_items('end'):align_content('end'),
                    }, function()
                        ugui.button({
                            uid = UID.ControlCoreFontOverrideButton,
                            layout = ugui.flex():shrink(0),
                            w = 180,
                            h = 36,
                            text = 'Override: Consolas 10pt',
                            font_name = 'Consolas',
                            font_size = 10,
                        })
                        ugui.label({
                            uid = UID.ControlCoreFontInheritedLabel,
                            layout = ugui.flex():shrink(0),
                            w = 180,
                            h = 36,
                            text = 'Inherited font size',
                            wrap = state.label_layout_wrap,
                            clip = state.label_layout_clip,
                            fit = state.label_layout_fit,
                            align_x = label_layout_alignment_values[state.label_layout_align_x_index],
                            align_y = label_layout_alignment_values[state.label_layout_align_y_index],
                        })
                    end)
                end)
                local function place_text_option(uid, text, checked)
                    return ugui.checkbox({
                        uid = uid,
                        layout = ugui.flex():gap(4):shrink(0),
                        w = 100,
                        h = 26,
                        text = text,
                        checked = checked,
                        font_size = 12,
                    })
                end
                ugui.panel({
                    uid = UID.ControlCoreTextOptionsRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    state.label_layout_wrap = place_text_option(UID.ControlCoreTextWrapCheckbox,
                        'Wrap', state.label_layout_wrap)
                    state.label_layout_clip = place_text_option(UID.ControlCoreTextClipCheckbox,
                        'Clip', state.label_layout_clip)
                    state.label_layout_fit = place_text_option(UID.ControlCoreTextFitCheckbox,
                        'Fit', state.label_layout_fit)
                end)
                ugui.panel({
                    uid = UID.ControlCoreTextAlignmentsRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    state.label_layout_align_x_index = ugui.carrousel_button({
                        uid = UID.ControlCoreTextAlignXCarrousel,
                        layout = ugui.flex():justify_content('space-between'):align_items('start'):grow(1):basis(180),
                        w = 180,
                        h = 28,
                        items = label_layout_alignments,
                        selected_index = state.label_layout_align_x_index,
                        font_size = 12,
                    })
                    state.label_layout_align_y_index = ugui.carrousel_button({
                        uid = UID.ControlCoreTextAlignYCarrousel,
                        layout = ugui.flex():justify_content('space-between'):align_items('start'):grow(1):basis(180),
                        w = 180,
                        h = 28,
                        items = label_layout_alignments,
                        selected_index = state.label_layout_align_y_index,
                        font_size = 12,
                    })
                end)
            end)
        add('CoreTextColorInheritance', 'Inherited text properties',
            'Each panel sets a text property; its child label leaves that property unset and inherits it.',
            function()
                local panel_height = 58
                local label_height = 30
                local function draw_sample_panel(uid, label_uid, style, text)
                    ugui.panel({
                        uid = uid,
                        w = 120,
                        h = panel_height,
                        px = 10,
                        layout = ugui.flex():align_items('center'):shrink(0),
                        text_color = style.text_color,
                        font_size = style.font_size,
                        font_name = style.font_name,
                        icon_size = style.icon_size,
                        text_antialiased = style.text_antialiased,
                        fill = style.fill,
                        stroke = style.stroke,
                        stroke_style = {width = 1},
                    }, function()
                        ugui.label({
                            uid = label_uid,
                            w = ugui.pct(1),
                            h = label_height,
                            text = text,
                            clip = true,
                            hittestable = false,
                        })
                    end)
                end

                ugui.panel({
                    uid = UID.ControlCoreTextPropertiesRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    draw_sample_panel(UID.ControlCoreTextColorPanel, UID.ControlCoreTextColorLabel, {
                        text_color = {r = 220, g = 35, b = 35},
                        fill = {r = 255, g = 240, b = 240},
                        stroke = {r = 220, g = 35, b = 35},
                    }, 'Red text')
                    draw_sample_panel(UID.ControlCoreFontSizePanel, UID.ControlCoreFontSizeLabel, {
                        font_size = 20,
                        fill = {r = 240, g = 246, b = 255},
                        stroke = {r = 100, g = 145, b = 205},
                    }, '20pt font')
                    draw_sample_panel(UID.ControlCoreFontNamePanel, UID.ControlCoreFontNameLabel, {
                        font_name = 'Consolas',
                        fill = {r = 240, g = 250, b = 240},
                        stroke = {r = 105, g = 165, b = 115},
                    }, 'Consolas')
                    draw_sample_panel(UID.ControlCoreTextAntialiasPanel, UID.ControlCoreTextAntialiasLabel, {
                        text_antialiased = false,
                        font_size = 18,
                        fill = {r = 245, g = 245, b = 245},
                        stroke = {r = 125, g = 125, b = 125},
                    }, 'Aliased text')
                    draw_sample_panel(UID.ControlCoreIconSizePanel, UID.ControlCoreIconSizeLabel, {
                        icon_size = 48,
                        fill = {r = 250, g = 242, b = 255},
                        stroke = {r = 150, g = 105, b = 180},
                    }, '[icon:checkmark]')
                end)
            end)
        add('CoreStyleMerge', 'Partial style overrides',
            'The second button overrides its normal fill and provides a rainbow text palette; unspecified state props remain inherited from the base style.',
            function()
                ugui.panel({
                    uid = UID.ControlCoreStylesRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreStyleDefaultButton,
                        layout = ugui.flex():shrink(0),
                        w = 220,
                        h = 42,
                        text = 'Default style',
                    })
                    ugui.button({
                        uid = UID.ControlCoreStyleOverrideButton,
                        layout = ugui.flex():shrink(0),
                        w = 220,
                        h = 42,
                        text = 'Partial override',
                        states = {
                            [ugui.visual_states.normal] = {
                                fill = {r = 205, g = 230, b = 255},
                                text_color = '#E53935',
                            },
                            [ugui.visual_states.hovered] = {text_color = '#F57C00'},
                            [ugui.visual_states.active] = {text_color = '#7B1FA2'},
                            [ugui.visual_states.disabled] = {text_color = '#1976D2'},
                        },
                    })
                end)
            end)
        add('CoreComboboxOpacity', 'Opacity',
            'Adjust the trackbar to change the opacity.',
            function()
                local opacity_items = {'First option', 'Second option', 'Third option'}


                ugui.label({
                    uid = UID.ControlCoreOpacityLabel,
                    w = ugui.pct(1),
                    h = 18,
                    text = string.format('Opacity: %.0f%%', state.combobox_opacity * 100),
                    text_color = black,
                    hittestable = false,
                })
                state.combobox_opacity = ugui.trackbar({
                    uid = UID.ControlCoreOpacityTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = state.combobox_opacity,
                })
                state.combobox_opacity_selected_index = ugui.combobox({
                    uid = UID.ControlCoreOpacityCombobox,
                    w = 204,
                    h = 30,
                    items = opacity_items,
                    selected_index = state.combobox_opacity_selected_index,
                    opacity = state.combobox_opacity,
                })
            end)
        add('CorePadding', 'Button padding',
            'Adjust the trackbars to change the left, top, right, and bottom padding of the button.',
            function()
                ugui.button({
                    uid = UID.ControlCorePaddingButton,
                    text = 'Padding Demo',
                    pl = state.button_padding.pl,
                    pt = state.button_padding.pt,
                    pr = state.button_padding.pr,
                    pb = state.button_padding.pb,
                })


                local row_height = 28
                local label_width = 60

                ugui.label({
                    uid = UID.ControlCorePaddingPlLabel,
                    w = label_width,
                    h = row_height,
                    text = 'Left:',
                    text_color = black,
                })
                local pl_value = (state.button_padding.pl - 0) / (60 - 0)
                local pl_new = ugui.trackbar({
                    uid = UID.ControlCorePaddingPlTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = pl_value,
                })
                state.button_padding.pl = math.floor(0 + pl_new * (60 - 0) + 0.5)

                ugui.label({
                    uid = UID.ControlCorePaddingPtLabel,
                    w = label_width,
                    h = row_height,
                    text = 'Top:',
                    text_color = black,
                })
                local pt_value = (state.button_padding.pt - 0) / (60 - 0)
                local pt_new = ugui.trackbar({
                    uid = UID.ControlCorePaddingPtTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = pt_value,
                })
                state.button_padding.pt = math.floor(0 + pt_new * (60 - 0) + 0.5)

                ugui.label({
                    uid = UID.ControlCorePaddingPrLabel,
                    w = label_width,
                    h = row_height,
                    text = 'Right:',
                    text_color = black,
                })
                local pr_value = (state.button_padding.pr - 0) / (60 - 0)
                local pr_new = ugui.trackbar({
                    uid = UID.ControlCorePaddingPrTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = pr_value,
                })
                state.button_padding.pr = math.floor(0 + pr_new * (60 - 0) + 0.5)

                ugui.label({
                    uid = UID.ControlCorePaddingPbLabel,
                    w = label_width,
                    h = row_height,
                    text = 'Bottom:',
                    text_color = black,
                })
                local pb_value = (state.button_padding.pb - 0) / (60 - 0)
                local pb_new = ugui.trackbar({
                    uid = UID.ControlCorePaddingPbTrackbar,
                    w = ugui.pct(1),
                    h = 16,
                    value = pb_value,
                })
                state.button_padding.pb = math.floor(0 + pb_new * (60 - 0) + 0.5)
            end)
        add('CoreEnabled', 'Enabled inheritance',
            'Control disabling is forcibly inherited all the way down the tree.',
            function()
                ugui.panel({
                    uid = UID.ControlCoreEnabledPanel,
                    layout = ugui.flex():gap(12):align_items('start'),
                    p = 8,
                    fill = {r = 245, g = 245, b = 230},
                    stroke = {r = 100, g = 100, b = 70},
                    stroke_style = {width = 1},
                    x_overflow = 'clip',
                    y_overflow = 'clip',
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreEnabledButton,
                        p = 20,
                        text = '',
                        is_enabled = state.enabled_outer,
                    }, function()
                        if ugui.button({
                                uid = UID.ControlCoreClipButton,
                                p = 4,
                                text = 'Nested action',
                            }) then
                            state.moving_button = state.moving_button + 1
                        end
                    end)
                    if ugui.button({
                            uid = UID.ControlCoreEnabledToggle,
                            w = 150, h = 38,
                            text = state.enabled_outer and 'Disable parent' or 'Enable parent',
                        }) then
                        state.enabled_outer = not state.enabled_outer
                    end
                end)
                ugui.label({
                    uid = UID.ControlCoreEnabledCount,
                    w = ugui.pct(1),
                    h = 30,
                    text = 'Nested clicks: ' .. state.moving_button,
                    text_color = black,
                    hittestable = false,
                })
            end)
        add('CoreTooltips', 'Tooltips', 'Hover each button to compare a short, long, and multiline tooltip.',
            function()
                local button_width = 160
                ugui.panel({
                    uid = UID.ControlCoreTooltipsRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(16):align_items('start'),
                }, function()
                    ugui.button({
                        uid = UID.ControlCoreTooltipNormal,
                        layout = ugui.flex():shrink(0),
                        w = button_width,
                        h = 42,
                        text = 'Normal tooltip',
                        tooltip = '[icon:checkmark:#2E8B57] Ready to go.',
                    })
                    ugui.button({
                        uid = UID.ControlCoreTooltipLong,
                        layout = ugui.flex():shrink(0),
                        w = button_width,
                        h = 42,
                        text = 'Long tooltip',
                        tooltip = '[icon:arrow_left:#2D6CDF] This lengthy tooltip is intentionally much longer than the usual helper text. It gives the tooltip renderer enough content to wrap across multiple lines and demonstrate how larger descriptions are laid out for the user. [icon:checkmark:#D28B00]',
                    })
                    ugui.button({
                        uid = UID.ControlCoreTooltipTall,
                        layout = ugui.flex():shrink(0),
                        w = button_width,
                        h = 42,
                        text = 'Tall tooltip',
                        tooltip = '[icon:checkmark:#2E8B57] First line of the tooltip.\n[icon:arrow_left:#2D6CDF] Second line follows.\n[icon:checkmark:#D28B00] Third line adds more height.\n[icon:arrow_left:#9B59B6] Fourth line keeps going.\n[icon:checkmark:#E74C3C] Fifth line makes it tall.\n[icon:arrow_left:#16A085] Sixth line completes the example.',
                    })
                end)
            end)
        add('CoreContextMenu', 'Nested context menu', 'Right-click to explore many entries, checkable items, and deeply nested submenus.',
            function()
                local button_width = 240
                local _, meta = ugui.button({
                    uid = UID.ControlCoreContextMenu,
                    w = button_width,
                    h = 42,
                    text = 'Right-click for nested menu',
                    context_menu = nested_context_menu_items,
                })
                local result = meta.context_menu_result
                if result then
                    if result.item or result.dismissed then
                        state.context_menu_result = result
                    else
                        state.context_menu_result = nil
                    end
                end
                if state.context_menu_result then
                    local result_text = state.context_menu_result.item
                        and ('Menu returned: ' .. tostring(state.context_menu_result.item.text))
                        or 'Menu dismissed'
                    ugui.label({
                        uid = UID.ControlCoreContextMenuResult,
                        w = button_width,
                        h = 24,
                        text = result_text,
                        hittestable = false,
                    })
                end
            end)
    elseif state.selected_tab == 4 then
        add('ButtonBasic', 'Button states', 'Some buttons.',
            function()
                ugui.panel({
                    uid = UID.ControlButtonStatesRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    ugui.button({uid = UID.ControlButtonBasic, layout = ugui.flex():shrink(0), text = 'Enabled button'})
                    ugui.button({uid = UID.ControlButtonDisabled, layout = ugui.flex():shrink(0), text = 'Disabled button', is_enabled = false})
                end)
            end)
        add('ButtonCustom', 'Custom drawing', 'Users can provide a `UguiButton.draw` callback to draw their own button graphics.',
            function()
                ugui.button({
                    uid = UID.ControlButtonCustom,
                    w = 190,
                    h = 58,
                    text = 'Custom-drawn button',
                    draw = function(control)
                        local p = painter.current()
                        local data = ugui.internal.control_data[control._uid]
                        local rect = data.render_rect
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
        add('ButtonChildSlot', 'Slot', 'A label is placed inside the button through its child callback.',
            function()
                ugui.button({
                    uid = UID.ControlButtonChildSlot,
                    w = 300,
                    h = 52,
                    text = 'Button parent',
                }, function()
                    draw_child_slot_label(UID.ControlButtonChildLabel)
                end)
            end)
    elseif state.selected_tab == 5 then
        add('ToggleChecked', 'Checked state', 'Toggle the value and observe the checked visual state.',
            function()
                state.checked = ugui.toggle_button({uid = UID.ControlToggleChecked, w = 240, h = 38, text = 'Remember this choice', is_checked = state.checked})
            end)
        add('ToggleChildSlot', 'Slot', 'A label is placed inside the toggle button through its child callback.',
            function()
                ugui.toggle_button({
                    uid = UID.ControlToggleChildSlot,
                    w = 300,
                    h = 52,
                    text = 'Toggle parent',
                    is_checked = false,
                }, function()
                    draw_child_slot_label(UID.ControlToggleChildLabel)
                end)
            end)
    elseif state.selected_tab == 6 then
        add('TextAlignment', 'Text alignment and editing', 'Edit each field. The same text is shown with start, centered, and end alignment.',
            function()
                local alignments = {nil, ugui.alignment.center, ugui.alignment['end']}
                local captions = {'Start', 'Center', 'End'}

                ugui.panel({
                    uid = UID.ControlTextAlignmentRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    for i = 1, 3 do
                        ugui.panel({
                            uid = UID.ControlTextAlignmentColumns + (i - 1),
                            w = ugui.auto(),
                            layout = ugui.flex():direction('column'):gap(4):align_items('start'):shrink(0),
                        }, function()
                            local caption_uids = {UID.ControlTextCaptionStart, UID.ControlTextCaptionCenter, UID.ControlTextCaptionEnd}
                            ugui.label({uid = caption_uids[i], w = ugui.pct(1), h = 18, text = captions[i], text_color = black, hittestable = false})
                            state.text[i] = ugui.textbox({uid = ({UID.ControlTextStart, UID.ControlTextCenter, UID.ControlTextEnd})[i], w = 180, h = 36, text = state.text[i], text_x_align = alignments[i]})
                        end)
                    end
                end)
            end)
        add('TextAuto', 'Auto sizing', 'The textbox sizes itself to fit its text without an explicit width or height.',
            function()
                state.text_auto = ugui.textbox({
                    uid = UID.ControlTextAuto,
                    text = state.text_auto,
                })
            end)
        add('TextboxChildSlot', 'Slot', 'A label is placed inside the textbox through its child callback.',
            function()
                ugui.textbox({
                    uid = UID.ControlTextboxChildSlot,
                    w = 300,
                    h = 52,
                    text = 'Textbox parent',
                }, function()
                    draw_child_slot_label(UID.ControlTextboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 7 then
        add('StickPositions', 'Joysticks', 'A few joysticks.',
            function()
                ugui.panel({
                    uid = UID.ControlStickPositionsRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(20):align_items('start'),
                }, function()
                    state.joystick = ugui.joystick({uid = UID.ControlStickCenter, layout = ugui.flex():shrink(0), w = 120, h = 80, position = state.joystick})
                    ugui.joystick({uid = UID.ControlStickUpper, layout = ugui.flex():shrink(0), w = 90, h = 80, position = {x = math.sin((type(love) == 'table' and love.timer.getTime() or os.clock())) * 80, y = math.cos((type(love) == 'table' and love.timer.getTime() or os.clock())) * 80}})
                    ugui.joystick({uid = UID.ControlStickLower, layout = ugui.flex():shrink(0), w = 90, h = 140, position = {x = math.sin((type(love) == 'table' and love.timer.getTime() or os.clock())) * 80, y = math.cos((type(love) == 'table' and love.timer.getTime() or os.clock())) * 80}})
                end)
            end)
        add('JoystickChildSlot', 'Slot', 'A label is placed inside the joystick through its child callback.',
            function()
                ugui.joystick({
                    uid = UID.ControlJoystickChildSlot,
                    w = 300,
                    h = 52,
                    position = {x = 0, y = 0},
                }, function()
                    draw_child_slot_label(UID.ControlJoystickChildLabel)
                end)
            end)
    elseif state.selected_tab == 8 then
        add('ListLong', 'Long list and scrolling', 'Select an item and scroll through the full list.',
            function()
                state.selected_index = ugui.listbox({uid = UID.ControlListLong, w = 300, h = 150, items = items, selected_index = state.selected_index})
            end)
        add('ListHorizontal', 'Horizontal scrolling', 'Enable horizontal scrolling to inspect rows wider than the listbox.',
            function()
                ugui.listbox({
                    uid = UID.ControlListHorizontal,
                    w = 360,
                    h = 92,
                    items = horizontal_list_items,
                    selected_index = 1,
                    horizontal_scroll = true,
                })
            end)
        add('ListAuto', 'Auto-sized list', 'The listbox sizes itself to fit the same rows without explicit width or height.',
            function()
                ugui.listbox({
                    uid = UID.ControlListAuto,
                    items = horizontal_list_items,
                    selected_index = 1,
                    horizontal_scroll = true,
                })
            end)
        add('ListNoSelection', 'No selected item', 'A non-empty list can start with selected_index = nil.',
            function()
                state.no_selection_index = ugui.listbox({
                    uid = UID.ControlListNoSelection,
                    w = 240,
                    h = 52,
                    items = no_selection_items,
                    selected_index = state.no_selection_index,
                })
            end)
        add('ListEmpty', 'Empty list', 'An empty list remains a valid, inert control.',
            function()
                ugui.listbox({uid = UID.ControlListEmpty, w = 220, h = 52, items = {}, selected_index = nil})
            end)
        add('ListboxChildSlot', 'Slot', 'A label is placed inside the listbox through its child callback.',
            function()
                ugui.listbox({
                    uid = UID.ControlListboxChildSlot,
                    w = 300,
                    h = 52,
                    items = {'First item', 'Second item'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlListboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 9 then
        add('ScrollAxes', 'Horizontal and vertical scrollbars', 'Drag either thumb or click on its track while holding Shift.',
            function()
                ugui.panel({
                    uid = UID.ControlScrollAxesRow,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(20):align_items('start'),
                }, function()
                    state.scroll_vertical = ugui.scrollbar({uid = UID.ControlScrollVertical, layout = ugui.flex():shrink(0), w = 14, h = 150, value = state.scroll_vertical, ratio = 0.35})
                    state.scroll_horizontal = ugui.scrollbar({uid = UID.ControlScrollHorizontal, layout = ugui.flex():shrink(0), w = 320, h = 14, value = state.scroll_horizontal, ratio = 0.55})
                end)
            end)
        add('ScrollbarChildSlot', 'Slot', 'A label is placed inside the scrollbar through its child callback.',
            function()
                ugui.scrollbar({
                    uid = UID.ControlScrollbarChildSlot,
                    w = 300,
                    h = 52,
                    value = 0.5,
                    ratio = 0.5,
                }, function()
                    draw_child_slot_label(UID.ControlScrollbarChildLabel)
                end)
            end)
    elseif state.selected_tab == 10 then
        add('ComboBasic', 'Choose from a list', 'Open the list and select an item.',
            function()
                state.selected_index = ugui.combobox({uid = UID.ControlComboBasic, items = items, selected_index = state.selected_index})
            end)
        add('ComboEditable', 'Editable and searchable', 'Type to filter the choices, then confirm a selection.',
            function()
                state.selected_index = ugui.combobox({uid = UID.ControlComboEditable, items = items, selected_index = state.selected_index, editable = true})
            end)
        add('ComboFontSize', 'Larger font', 'The selected value uses an explicit larger font size.',
            function()
                state.combo_font_size_index = ugui.combobox({
                    uid = UID.ControlComboFontSize,
                    items = items,
                    selected_index = state.combo_font_size_index,
                    font_size = 18,
                })
            end)
        add('ComboboxChildSlot', 'Slot', 'A label is placed inside the combobox through its child callback.',
            function()
                ugui.combobox({
                    uid = UID.ControlComboboxChildSlot,
                    items = {'First item', 'Second item'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlComboboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 11 then
        add('CarouselSelection', 'Carousel selection', 'Use the arrows or click either side to cycle through the list.',
            function()
                state.carousel_index = ugui.carrousel_button({uid = UID.ControlCarouselSelection, items = items, selected_index = state.carousel_index})
            end)
        add('CarouselChildSlot', 'Slot', 'A label is placed inside the carousel button through its child callback.',
            function()
                ugui.carrousel_button({
                    uid = UID.ControlCarouselChildSlot,
                    w = 300,
                    h = 52,
                    items = {'First item', 'Second item'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlCarouselChildLabel)
                end)
            end)
    elseif state.selected_tab == 12 then
        add('PanelStyles', 'Panel fills, borders, and corners', 'Compare a solid fill, a dashed outline, and a textured panel with its own fill and border.',
            function()
                ugui.panel({
                    uid = UID.ControlPanelStylesLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(16):justify_content('center'):align_items('start'),
                }, function()
                    local panel_width = 250
                    ugui.panel({
                        uid = UID.ControlPanelBlue,
                        w = panel_width,
                        maxw = 250,
                        h = 72,
                        fill = {r = 225, g = 239, b = 255},
                        stroke = {r = 45, g = 100, b = 175},
                        stroke_style = {width = 3, join = 'round'},
                        border_radius = {x = 12, y = 12},
                    })
                    ugui.panel({
                        uid = UID.ControlPanelDashed,
                        w = panel_width,
                        maxw = 250,
                        h = 72,
                        fill = {r = 245, g = 235, b = 255},
                        stroke = {r = 125, g = 75, b = 170},
                        stroke_style = {width = 3, cap = 'round', dashes = {6, 3}},
                        border_radius = {x = 8, y = 8},
                    })
                    ugui.panel({
                        uid = UID.ControlPanelImage,
                        w = panel_width,
                        maxw = 250,
                        h = 72,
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
            end)
        add('PanelImages', 'Panel background image configurations', 'Explore repeat modes, image position and size, cover, contain, and nine-slice backgrounds.',
            function()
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
                ugui.panel({
                    uid = UID.ControlPanelImagesLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    for i = 1, #examples do
                        local example = examples[i]
                        ugui.panel({
                            uid = UID.ControlPanelImageCells + (i - 1),
                            w = ugui.pct(1 / 3) - ugui.px(8),
                            layout = ugui.flex():direction('column'):gap(2):align_items('start'),
                        }, function()
                            ugui.label({
                                uid = example.label_uid,
                                w = ugui.pct(1),
                                h = 17,
                                text = example.title,
                                text_color = black,
                                font_name = 'Consolas',
                                font_size = 12,
                                hittestable = false,
                            })
                            ugui.panel({
                                uid = example.uid,
                                w = ugui.pct(1),
                                h = 54,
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
                        end)
                    end
                end)
            end)
        add('PanelChildSlot', 'Slot', 'A label is placed inside the panel through its child callback.',
            function()
                ugui.panel({
                    uid = UID.ControlPanelChildSlot,
                    w = 300,
                    h = 52,
                    fill = {r = 225, g = 239, b = 255},
                    stroke = {r = 45, g = 100, b = 175},
                }, function()
                    draw_child_slot_label(UID.ControlPanelChildLabel)
                end)
            end)
    elseif state.selected_tab == 13 then
        add('NumberValues', 'Number editing and sign', 'Use arrow keys or the wheel to change the selected digit. The second control also toggles sign.',
            function()
                ugui.panel({
                    uid = UID.ControlNumberValuesLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    state.number = ugui.numberbox({uid = UID.ControlNumberPositive, value = state.number, places = 4})
                    state.negative_number = ugui.numberbox({uid = UID.ControlNumberNegative, value = state.negative_number, places = 4, show_negative = true})
                end)
            end)
        add('NumberboxChildSlot', 'Slot', 'A label is placed inside the numberbox through its child callback.',
            function()
                ugui.numberbox({
                    uid = UID.ControlNumberboxChildSlot,
                    value = 42,
                    places = 2,
                }, function()
                    draw_child_slot_label(UID.ControlNumberboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 14 then
        add('LabelStyles', 'Text and fitting', 'Labels support different fonts, fitting, and explicit hit testing.',
            function()
                ugui.panel({
                    uid = UID.ControlLabelStylesLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    ugui.label({uid = UID.ControlLabelWingdings, text = 'Wingdings sample', text_color = black, font_name = 'Wingdings', font_size = 18, fit = true, hittestable = false})
                    ugui.label({uid = UID.ControlLabelConsolas, text = 'Hit-testable label', text_color = black, font_name = 'Consolas', font_size = 16, hittestable = true})
                end)
            end)
        add('LabelIcons', 'Icon gallery', 'All built-in arrows, grips, and window action icons.',
            function()
                ugui.panel({
                    uid = UID.ControlLabelIconsLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    for i = 1, #icon_gallery do
                        ugui.label({
                            uid = UID.ControlLabelIcons + (i - 1),
                            w = ugui.pct(1 / 3) - ugui.px(8),
                            h = 32,
                            text = '[icon:' .. icon_gallery[i] .. ']',
                            text_color = black,
                            fill = {r = 235, g = 242, b = 250},
                            align_y = ugui.alignment.center,
                            hittestable = false,
                        })
                    end
                end)
            end)

        add('LabelRichText', 'Rich text and alignment',
            'Combine text and inline icons. Use the global plaintext toggle to compare rendering modes.',
            function()
                ugui.panel({
                    uid = UID.ControlRichTextLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():wrap(true):gap(12):align_items('start'),
                }, function()
                    ugui.panel({
                        uid = UID.ControlRichTextOptionsLayout,
                        w = ugui.pct(1 / 3) - ugui.px(8),
                        layout = ugui.flex():direction('column'):gap(12):align_items('start'),
                    }, function()
                        ugui.button({
                            uid = UID.ControlRichTextButton,
                            w = ugui.pct(1),
                            text = '[icon:arrow_left] Go Back',
                            tooltip = 'In the [icon:arrow_up] middle',
                        })
                        state.richtext_align_x = ugui.combobox({
                            uid = UID.ControlRichTextHorizontalAlignment,
                            w = ugui.pct(1),
                            items = richtext_alignments,
                            selected_index = state.richtext_align_x,
                        })
                        state.richtext_align_y = ugui.combobox({
                            uid = UID.ControlRichTextVerticalAlignment,
                            w = ugui.pct(1),
                            items = richtext_alignments,
                            selected_index = state.richtext_align_y,
                        })
                    end)

                    state.richtext_selected_index = ugui.listbox({
                        uid = UID.ControlRichTextList,
                        w = ugui.pct(1 / 3) - ugui.px(8),
                        h = 140,
                        items = richtext_items,
                        selected_index = state.richtext_selected_index,
                    })
                    ugui.label({
                        uid = UID.ControlRichTextLabel,
                        w = ugui.pct(1 / 3) - ugui.px(8),
                        h = 140,
                        text = '[icon:arrow_up:#FF00FF]party time[icon:arrow_up:#2D6CDF]',
                        text_color = black,
                        align_x = state.richtext_align_x,
                        align_y = state.richtext_align_y,
                        wrap = true,
                        stroke = {r = 220, g = 45, b = 45},
                        stroke_style = {width = 1},
                    })
                end)
            end)
        add('LabelRichTextFit', 'Text fitting',
            '`UguiLabel.fit` makes text fit to the control rectangle.',
            function()
                ugui.panel({
                    uid = UID.ControlLabelFitLayout,
                    w = ugui.pct(1),
                    minw = 80,
                    maxw = 360,
                    layout = ugui.flex():direction('column'):gap(12):align_items('start'),
                }, function()
                    local time = (type(love) == 'table' and love.timer.getTime() or os.clock())
                    local max_fit_width = ugui.pct(1)
                    local fit_width = ugui.px(80) + (max_fit_width - ugui.px(80)) * (0.5 + 0.5 * math.sin(time * 1.7 + math.sin(time * 0.31)))
                    local fit_height = 28 + 38 * (0.5 + 0.5 * math.sin(time * 2.3 + math.sin(time * 0.47 + 1.2)))
                    local plaintext_width = ugui.px(80) + (max_fit_width - ugui.px(80)) * (0.5 + 0.5 * math.sin(time * 1.1 + math.sin(time * 0.53 + 0.8)))
                    local plaintext_height = 28 + 38 * (0.5 + 0.5 * math.sin(time * 2.8 + math.sin(time * 0.37)))
                    local simple_width = ugui.px(80) + (max_fit_width - ugui.px(80)) * (0.5 + 0.5 * math.sin(time * 2.1 + math.sin(time * 0.29 + 1.5)))
                    local simple_height = 28 + 38 * (0.5 + 0.5 * math.sin(time * 1.6 + math.sin(time * 0.61 + 0.4)))
                    ugui.label({uid = UID.ControlRichTextFit, w = fit_width, minw = 80, maxw = 360, h = fit_height, text = '[icon:arrow_left] Fit me! [icon:arrow_right]', text_color = black, font_size = 30, fit = true, stroke = {r = 220, g = 45, b = 45}})
                    ugui.label({uid = UID.ControlPlaintextFit, w = plaintext_width, minw = 80, maxw = 360, h = plaintext_height, text = '[icon:arrow_left] Plaintext fit [icon:arrow_right]', text_color = black, font_size = 30, plaintext = true, fit = true, stroke = {r = 220, g = 45, b = 45}})
                    ugui.label({uid = UID.ControlSimpleTextFit, w = simple_width, minw = 80, maxw = 360, h = simple_height, text = 'Simple text fit', text_color = black, font_size = 30, fit = true, stroke = {r = 220, g = 45, b = 45}})
                end)
            end)
        add('LabelChildSlot', 'Slot', 'A label is placed inside the label through its child callback.',
            function()
                ugui.label({
                    uid = UID.ControlLabelChildSlot,
                    w = 300,
                    h = 52,
                    text = 'Label parent',
                    text_color = black,
                    hittestable = false,
                }, function()
                    draw_child_slot_label(UID.ControlLabelChildLabel)
                end)
            end)
    elseif state.selected_tab == 15 then
        add('Spinner', 'Spinner configurations', 'Edit values directly or use the increment buttons; the bounded spinner clamps to its limits.',
            function()
                state.spinner_values[1] = ugui.spinner({
                    uid = UID.ControlSpinnerDefault,
                    value = state.spinner_values[1],
                })
                ugui.label({uid = UID.ControlSpinnerDefaultLabel, w = ugui.pct(1), h = 32, text = 'Default increment and vertical buttons', text_color = black, hittestable = false})

                state.spinner_values[2] = ugui.spinner({
                    uid = UID.ControlSpinnerBounded,
                    value = state.spinner_values[2],
                    increment = 0.25,
                    minimum_value = 0,
                    maximum_value = 10,
                })
                ugui.label({uid = UID.ControlSpinnerBoundedLabel, w = ugui.pct(1), h = 32, text = 'Increment 0.25, clamped from 0 to 10', text_color = black, hittestable = false})

                state.spinner_values[3] = ugui.spinner({
                    uid = UID.ControlSpinnerHorizontal,
                    value = state.spinner_values[3],
                    increment = 5,
                    is_horizontal = true,
                })
                ugui.label({uid = UID.ControlSpinnerHorizontalLabel, w = ugui.pct(1), h = 32, text = 'Increment 5 with horizontal buttons', text_color = black, hittestable = false})
            end)
        add('SpinnerChildSlot', 'Slot', 'A label is placed inside the spinner through its child callback.',
            function()
                ugui.spinner({
                    uid = UID.ControlSpinnerChildSlot,
                    value = 42,
                }, function()
                    draw_child_slot_label(UID.ControlSpinnerChildLabel)
                end)
            end)
    elseif state.selected_tab == 16 then
        add('Tabcontrol', 'Tabcontrol and page content', 'Switch tabs to see the callback-built content panel update with the selected page.',
            function()
                local page_colors = {
                    {r = 235, g = 245, b = 255},
                    {r = 245, g = 238, b = 255},
                    {r = 235, g = 250, b = 240},
                    {r = 255, g = 245, b = 230},
                }
                local result = ugui.tabcontrol({
                    uid = UID.ControlTabcontrol,
                    w = ugui.pct(1),
                    maxw = 560,
                    h = 142,
                    items = tabcontrol_items,
                    selected_index = state.tabcontrol_index,
                    tabcontrol_draw_frame = true,
                }, function()
                    ugui.label({
                        uid = UID.ControlTabcontrolLabel,
                        w = ugui.pct(1),
                        h = ugui.pct(1),
                        text = 'Content for: ' .. tabcontrol_items[state.tabcontrol_index],
                        text_color = black,
                        font_size = 16,
                        hittestable = false,
                        fill = page_colors[state.tabcontrol_index],
                    })
                end)
                state.tabcontrol_index = result.selected_index
            end)
        add('TabcontrolChildSlot', 'Slot', 'A label is placed in the selected tab through the tabcontrol child callback.',
            function()
                ugui.tabcontrol({
                    uid = UID.ControlTabcontrolChildSlot,
                    w = 320,
                    h = 86,
                    items = {'First', 'Second'},
                    selected_index = 1,
                }, function()
                    draw_child_slot_label(UID.ControlTabcontrolChildLabel)
                end)
            end)
    elseif state.selected_tab == 17 then
        add('Window', 'Window with hosted content', 'Drag the titlebar to move the window and the lower-right grip to resize it.',
            function()
                ugui.panel({
                    uid = UID.ControlWindowLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():direction('row-reverse'):gap(16):align_items('start'),
                }, function()
                    ugui.panel({
                        uid = UID.ControlWindowOptionsLayout,
                        w = ugui.pct(0.3),
                        maxw = 220,
                        layout = ugui.flex():direction('column'):gap(4):align_items('start'),
                    }, function()
                        local function draw_window_option(uid, text, option)
                            state.window_options[option] = ugui.toggle_button({
                                uid = uid,
                                w = ugui.pct(1),
                                h = 24,
                                text = text,
                                is_checked = state.window_options[option],
                            })
                        end

                        draw_window_option(UID.ControlWindowEnabledToggle, 'Enabled', 'is_enabled')
                        draw_window_option(UID.ControlWindowDraggableToggle, 'Draggable', 'draggable')
                        draw_window_option(UID.ControlWindowResizableToggle, 'Resizable', 'resizable')
                        draw_window_option(UID.ControlWindowMinimizableToggle, 'Minimizable', 'minimizable')
                        draw_window_option(UID.ControlWindowMaximizableToggle, 'Maximizable', 'maximizable')
                        draw_window_option(UID.ControlWindowClosableToggle, 'Closable', 'closable')

                        ugui.label({
                            uid = UID.ControlWindowTitlebarSizeLabel,
                            w = ugui.pct(1),
                            h = 28,
                            text = 'Titlebar size',
                            text_color = black,
                            hittestable = false,
                        })
                        state.window_titlebar_size = ugui.spinner({
                            uid = UID.ControlWindowTitlebarSizeSpinner,
                            w = ugui.pct(1),
                            h = 28,
                            value = state.window_titlebar_size,
                            increment = 1,
                            minimum_value = 0,
                            maximum_value = 64,
                        })

                        ugui.label({
                            uid = UID.ControlWindowResizeGripSizeLabel,
                            w = ugui.pct(1),
                            h = 28,
                            text = 'Resize grip size',
                            text_color = black,
                            hittestable = false,
                        })
                        state.window_resize_grip_size = ugui.spinner({
                            uid = UID.ControlWindowResizeGripSizeSpinner,
                            w = ugui.pct(1),
                            h = 28,
                            value = state.window_resize_grip_size,
                            increment = 1,
                            minimum_value = 0,
                            maximum_value = 32,
                        })

                        ugui.label({
                            uid = UID.ControlWindowTitlebarPositionLabel,
                            w = ugui.pct(1),
                            h = 28,
                            text = 'Titlebar position',
                            text_color = black,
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
                            w = ugui.pct(1),
                            h = 28,
                            items = window_titlebar_positions,
                            selected_index = selected_titlebar_position,
                        })
                        state.window_titlebar_position = window_titlebar_positions[titlebar_position_result]
                    end)

                    -- Keep dragging coordinates local to a non-flex stage, not flex margins.
                    ugui.panel({
                        uid = UID.ControlWindowStage,
                        w = ugui.pct(0.7) - ugui.px(16),
                        h = math.max(300, state.window_position.y + state.window_size.y),
                        layout = not state.window_open and ugui.flex():direction('column'):gap(12):align_items('start') or nil,
                    }, function()
                        if state.window_open then
                            local result = ugui.window({
                                uid = UID.ControlWindow,
                                x = state.window_position.x,
                                y = state.window_position.y,
                                w = state.window_size.x,
                                h = state.window_size.y,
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
                            }, function()
                                ugui.panel({
                                    uid = UID.ControlWindowContentPanel,
                                    layout = ugui.flex():direction('column'):gap(4):align_items('start'),
                                    w = ugui.pct(1),
                                    h = ugui.pct(1),
                                    x_overflow = 'scroll',
                                    y_overflow = 'scroll',
                                    fill = {r = 240, g = 246, b = 255},
                                    stroke = {r = 190, g = 205, b = 225},
                                }, function()
                                    ugui.label({
                                        uid = UID.ControlWindowContentLabel,
                                        layout = ugui.flex():shrink(0),
                                        p = 8,
                                        text = 'This panel is hosted below the titlebar.',
                                        text_color = black,
                                        hittestable = false,
                                    })
                                    if ugui.button({
                                            uid = UID.ControlWindowContentButton,
                                            layout = ugui.flex():shrink(0),
                                            p = 8,
                                            text = 'Click me',
                                        }) then
                                        state.window_clicks = state.window_clicks + 1
                                    end
                                    ugui.label({
                                        uid = UID.ControlWindowClickCountLabel,
                                        layout = ugui.flex():shrink(0),
                                        p = 8,
                                        text = 'Clicks: ' .. state.window_clicks,
                                        text_color = black,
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
                                w = 280,
                                h = 28,
                                text = 'The sample window is closed.',
                                text_color = black,
                                hittestable = false,
                            })
                            if ugui.button({
                                    uid = UID.ControlWindowReopen,
                                    w = 150, h = 32,
                                    text = 'Reopen window',
                                }) then
                                state.window_open = true
                            end
                        end
                    end)
                end)
                ugui.label({
                    uid = UID.ControlWindowResultLabel,
                    w = ugui.pct(1),
                    h = 28,
                    text = state.window_result_text,
                    text_color = black,
                    hittestable = false,
                })
            end)
    elseif state.selected_tab == 18 then
        add('CheckboxChecked', 'Checked state', 'Use the sliders to adjust the checkbox dimensions, or disable it with the togglebutton.',
            function()
                local checkbox_width_min = 80
                local checkbox_width_max = 480
                local checkbox_height_min = 8
                local checkbox_height_max = 48
                local slider_width = ugui.pct(1)

                ugui.label({
                    uid = UID.ControlCheckboxWidthLabel,
                    w = slider_width,
                    h = 18,
                    text = string.format('Width: %d px', state.checkbox_width),
                    text_color = black,
                    hittestable = false,
                })
                local width_value = (state.checkbox_width - checkbox_width_min)
                    / (checkbox_width_max - checkbox_width_min)
                width_value = ugui.internal.clamp(width_value, 0, 1)
                state.checkbox_width = math.floor(checkbox_width_min
                    + ugui.trackbar({
                        uid = UID.ControlCheckboxWidthTrackbar,
                        w = slider_width,
                        h = 16,
                        value = width_value,
                    }) * (checkbox_width_max - checkbox_width_min) + 0.5)

                ugui.label({
                    uid = UID.ControlCheckboxHeightLabel,
                    w = slider_width,
                    h = 18,
                    text = string.format('Height: %d px', state.checkbox_height),
                    text_color = black,
                    hittestable = false,
                })
                local height_value = (state.checkbox_height - checkbox_height_min)
                    / (checkbox_height_max - checkbox_height_min)
                height_value = ugui.internal.clamp(height_value, 0, 1)
                state.checkbox_height = math.floor(checkbox_height_min
                    + ugui.trackbar({
                        uid = UID.ControlCheckboxHeightTrackbar,
                        w = slider_width,
                        h = 16,
                        value = height_value,
                    }) * (checkbox_height_max - checkbox_height_min) + 0.5)

                state.checkbox_enabled = ugui.toggle_button({
                    uid = UID.ControlCheckboxEnabledToggle,
                    w = 180,
                    h = 26,
                    text = 'Checkbox enabled',
                    is_checked = state.checkbox_enabled,
                })
                state.checkbox_checked = ugui.checkbox({
                    uid = UID.ControlCheckboxChecked,
                    w = state.checkbox_width,
                    h = state.checkbox_height,
                    checked = state.checkbox_checked,
                    is_enabled = state.checkbox_enabled,
                    text = 'Remember this choice',
                })
            end)
        add('CheckboxChildSlot', 'Slot', 'A label is placed inside the checkbox through its child callback.',
            function()
                ugui.checkbox({
                    uid = UID.ControlCheckboxChildSlot,
                    checked = false,
                    text = 'Checkbox parent',
                }, function()
                    draw_child_slot_label(UID.ControlCheckboxChildLabel)
                end)
            end)
    elseif state.selected_tab == 19 then
        add('Colorpicker', 'Color picker configurations',
            'Choose a square or circular picker, move its hue/value band, and drag the picker to select a color.',
            function()
                local shape_items = {'Square', 'Circle'}
                local band_items = {'Right', 'Top', 'Left', 'Bottom', 'None'}
                local shapes = {'square', 'circle'}
                local band_positions = {'right', 'top', 'left', 'bottom', 'none'}
                ugui.panel({
                    uid = UID.ControlColorpickerLayout,
                    w = ugui.pct(1),
                    layout = ugui.flex():direction('row-reverse'):wrap(true):gap(18):align_items('start'),
                }, function()
                    ugui.panel({
                        uid = UID.ControlColorpickerOptionsLayout,
                        w = ugui.pct(1) - ugui.px(248),
                        minw = 200,
                        layout = ugui.flex():direction('column'):gap(12):align_items('start'):grow(1),
                    }, function()
                        state.colorpicker_shape_index = ugui.carrousel_button({
                            uid = UID.ControlColorpickerShape,
                            w = ugui.pct(1),
                            h = 28,
                            items = shape_items,
                            selected_index = state.colorpicker_shape_index,
                        })
                        state.colorpicker_band_index = ugui.carrousel_button({
                            uid = UID.ControlColorpickerBand,
                            w = ugui.pct(1),
                            h = 28,
                            items = band_items,
                            selected_index = state.colorpicker_band_index,
                        })
                        state.colorpicker_enabled = ugui.toggle_button({
                            uid = UID.ControlColorpickerEnabled,
                            w = ugui.pct(1),
                            h = 28,
                            text = 'Picker enabled',
                            is_checked = state.colorpicker_enabled,
                        })

                        ugui.panel({
                            uid = UID.ControlColorpickerSwatch,
                            w = 48,
                            h = 48,
                            fill = state.colorpicker_color,
                            stroke = {r = 40, g = 44, b = 52},
                            stroke_style = {width = 1},
                            hittestable = false,
                        })
                        ugui.label({
                            uid = UID.ControlColorpickerValue,
                            w = ugui.pct(1),
                            h = 42,
                            text = string.format('RGBA: %.2f, %.2f, %.2f, %.2f',
                                state.colorpicker_color.r, state.colorpicker_color.g,
                                state.colorpicker_color.b, state.colorpicker_color.a or 1),
                            text_color = black,
                            wrap = true,
                            hittestable = false,
                        })
                    end)
                    state.colorpicker_color = ugui.colorpicker({
                        uid = UID.ControlColorpicker,
                        layout = ugui.flex():shrink(0),
                        w = 230,
                        h = 230,
                        color = state.colorpicker_color,
                        shape = shapes[state.colorpicker_shape_index],
                        band_position = band_positions[state.colorpicker_band_index],
                        is_enabled = state.colorpicker_enabled,
                    })
                end)
            end)
    elseif state.selected_tab == 20 then
        add('Trackbar', 'Trackbar configuration',
            'Adjust the value, orientation, track thickness, thumb dimensions, and visual palette.',
            function()
                local orientation_items = {'Horizontal', 'Vertical'}
                local palette_items = {'Blue', 'Green', 'Monochrome'}

                state.trackbar_orientation_index = ugui.carrousel_button({
                    uid = UID.ControlTrackbarOrientation,
                    w = ugui.pct(1),
                    items = orientation_items,
                    selected_index = state.trackbar_orientation_index,
                })
                state.trackbar_palette_index = ugui.carrousel_button({
                    uid = UID.ControlTrackbarPalette,
                    w = ugui.pct(1),
                    items = palette_items,
                    selected_index = state.trackbar_palette_index,
                })

                local function place_trackbar_option(uid, label_uid, title, value, minimum, maximum)
                    ugui.label({
                        uid = label_uid,
                        w = ugui.pct(1),
                        h = 14,
                        text = string.format('%s: %d px', title, value),
                        text_color = black,
                        hittestable = false,
                    })
                    return math.floor(minimum + ugui.trackbar({
                        uid = uid,
                        w = ugui.pct(1),
                        h = 14,
                        value = (value - minimum) / (maximum - minimum),
                    }) * (maximum - minimum) + 0.5)
                end

                state.trackbar_thickness = place_trackbar_option(
                    UID.ControlTrackbarThickness, UID.ControlTrackbarThicknessLabel,
                    'Track thickness', state.trackbar_thickness, 1, 10)
                state.trackbar_bar_width = place_trackbar_option(
                    UID.ControlTrackbarBarWidth, UID.ControlTrackbarBarWidthLabel,
                    'Thumb width', state.trackbar_bar_width, 2, 24)
                state.trackbar_bar_height = place_trackbar_option(
                    UID.ControlTrackbarBarHeight, UID.ControlTrackbarBarHeightLabel,
                    'Thumb height', state.trackbar_bar_height, 8, 36)

                local palettes = {
                    {
                        back = '#E7EAEA',
                        border = '#D6D6D6',
                        thumb = '#007AD9',
                        hover = '#171717',
                        active = '#CCCCCC',
                    },
                    {
                        back = '#E5EFE8',
                        border = '#BDD2C2',
                        thumb = '#178A45',
                        hover = '#116B35',
                        active = '#8BC99F',
                    },
                    {
                        back = '#EEEEEE',
                        border = '#999999',
                        thumb = '#333333',
                        hover = '#000000',
                        active = '#777777',
                    },
                }
                local palette = palettes[state.trackbar_palette_index]
                local trackbar_states = {
                    [ugui.visual_states.normal] = {
                        trackbar_back_color = palette.back,
                        trackbar_border_color = palette.border,
                        trackbar_thumb_color = palette.thumb,
                    },
                    [ugui.visual_states.hovered] = {
                        trackbar_back_color = palette.back,
                        trackbar_border_color = palette.border,
                        trackbar_thumb_color = palette.hover,
                    },
                    [ugui.visual_states.active] = {
                        trackbar_back_color = palette.back,
                        trackbar_border_color = palette.border,
                        trackbar_thumb_color = palette.active,
                    },
                    [ugui.visual_states.disabled] = {
                        trackbar_back_color = palette.back,
                        trackbar_border_color = palette.border,
                        trackbar_thumb_color = palette.active,
                    },
                }
                local horizontal = state.trackbar_orientation_index == 1
                ugui.label({
                    uid = UID.ControlTrackbarValueLabel,
                    w = ugui.pct(1),
                    text = string.format('Value: %.2f', state.trackbar_value),
                    text_color = black,
                    hittestable = false,
                })
                state.trackbar_value = ugui.trackbar({
                    uid = UID.ControlTrackbar,
                    layout = ugui.flex():align_self(horizontal and 'start' or 'center'),
                    w = horizontal and ugui.pct(1) or 20,
                    h = horizontal and 20 or 100,
                    value = state.trackbar_value,
                    trackbar_track_thickness = state.trackbar_thickness,
                    trackbar_bar_width = state.trackbar_bar_width,
                    trackbar_bar_height = state.trackbar_bar_height,
                    states = trackbar_states,
                })
            end)
    end

    return cards
end

local stress_control_builders = {
    {
        first_uid = UID.ControlStressCheckboxes,
        place = function(uid, index)
            ugui.checkbox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('Check %02d', index), is_checked = index % 2 == 0})
        end,
    },
    {
        first_uid = UID.ControlStressColorpickers,
        place = function(uid, index)
            ugui.colorpicker({uid = uid, w = ugui.pct(1), h = ugui.pct(1), color = {r = math.floor(index / stress_instance_count * 255), g = 128, b = 200}})
        end,
    },
    {
        first_uid = UID.ControlStressWindows,
        place = function(uid, index)
            ugui.window({uid = uid, w = ugui.pct(1), h = ugui.pct(1), title = string.format('Window %02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressButtons,
        place = function(uid, index)
            ugui.button({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('B%02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressCarrouselButtons,
        place = function(uid, index)
            ugui.carrousel_button({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = {'left', 'right'}, selected_index = index % 2 + 1})
        end,
    },
    {
        first_uid = UID.ControlStressComboboxes,
        place = function(uid, index)
            ugui.combobox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_list_items, selected_index = index % #stress_list_items + 1})
        end,
    },
    {
        first_uid = UID.ControlStressJoysticks,
        place = function(uid, index)
            ugui.joystick({uid = uid, w = ugui.pct(1), h = ugui.pct(1), position = {x = 0, y = 0}, mag = 0})
        end,
    },
    {
        first_uid = UID.ControlStressLabels,
        place = function(uid, index)
            ugui.label({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('label_%02d', index), text_color = black})
        end,
    },
    {
        first_uid = UID.ControlStressListboxes,
        place = function(uid, index)
            ugui.listbox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_list_items, selected_index = index % #stress_list_items + 1})
        end,
    },
    {
        first_uid = UID.ControlStressMenus,
        place = function(uid, index)
            ugui.menu({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_menu_items})
        end,
    },
    {
        first_uid = UID.ControlStressNumberboxes,
        place = function(uid, index)
            -- Numberbox's internal unit merge currently requires numeric dimensions.
            ugui.numberbox({uid = uid, w = 120, h = 52, value = index, places = 2, show_negative = true})
        end,
    },
    {
        first_uid = UID.ControlStressPanels,
        place = function(uid, index)
            ugui.panel({uid = uid, w = ugui.pct(1), h = ugui.pct(1)})
        end,
    },
    {
        first_uid = UID.ControlStressScrollbars,
        place = function(uid, index)
            ugui.scrollbar({uid = uid, w = ugui.pct(1), h = ugui.pct(1), value = 0.5, ratio = 0.35})
        end,
    },
    {
        first_uid = UID.ControlStressSpinners,
        place = function(uid, index)
            ugui.spinner({uid = uid, w = ugui.pct(1), h = ugui.pct(1), value = index, increment = 1, minimum_value = 0, maximum_value = 99})
        end,
    },
    {
        first_uid = UID.ControlStressTabcontrols,
        place = function(uid, index)
            ugui.tabcontrol({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_tab_items, selected_index = 1})
        end,
    },
    {
        first_uid = UID.ControlStressTextboxes,
        place = function(uid, index)
            ugui.textbox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('text_%02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressToggleButtons,
        place = function(uid, index)
            ugui.toggle_button({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('T%02d', index), is_checked = index % 2 == 0})
        end,
    },
    {
        first_uid = UID.ControlStressTrackbars,
        place = function(uid, index)
            ugui.trackbar({uid = uid, w = ugui.pct(1), h = ugui.pct(1), value = 0.5})
        end,
    },
}

local function place_stress_controls()
    for index = 1, stress_instance_count do
        -- Keep each cell non-flex so all widget kinds deliberately overlap.
        ugui.panel({
            uid = UID.ControlStressCells + (index - 1),
            w = ugui.pct(0.1),
            maxw = 120,
            h = 52,
        }, function()
            for builder_index = 1, #stress_control_builders do
                local builder = stress_control_builders[builder_index]
                builder.place(builder.first_uid, index)
            end
        end)
    end
end

local function place_stress_nested_panels(level)
    if level > stress_panel_depth then
        place_stress_controls()
        return
    end

    local inset = 2
    ugui.panel({
        uid = UID.ControlStressNestedPanels + (level - 1),
        x = inset,
        y = inset,
        w = ugui.pct(1) - ugui.px(inset * 2),
        h = ugui.pct(1) - ugui.px(inset * 2),
        minw = 1,
        minh = 1,
        layout = level == stress_panel_depth and ugui.flex():direction('row'):wrap('wrap')
            :justify_content('space-between'):align_content('space-between') or nil,
        x_overflow = 'clip',
        y_overflow = 'clip',
    }, function()
        place_stress_nested_panels(level + 1)
    end)
end

local function draw_stress_content()
    ugui.panel({
        uid = UID.ControlStressViewport,
        x = 8,
        y = 8,
        w = ugui.pct(1) - ugui.px(16),
        h = ugui.pct(1) - ugui.px(16),
        minw = 1,
        minh = 1,
        fill = {r = 246, g = 247, b = 250},
        stroke = {r = 222, g = 225, b = 231},
        x_overflow = 'clip',
        y_overflow = 'clip',
        hittestable = false,
    }, function()
        place_stress_nested_panels(1)
    end)
end

local function draw_stress2_column(first_uid, column, time)
    local next_uid = first_uid
    local function allocate(count)
        local uid = next_uid
        next_uid = uid + count
        return uid
    end
    local directions = {'row', 'row-reverse', 'column', 'column-reverse'}
    local distributions = {'start', 'center', 'space-between', 'space-around', 'space-evenly'}
    local alignments = {'start', 'center', 'end', 'stretch'}

    local function place_level(level)
        local phase = time * 1.4 + level * 0.7 + column * 0.23
        local animated = level % 3 == 0
        -- Padding on these wrappers provides margin-like space around their children.
        local margin_x = animated and 4 + 4 * math.sin(phase) or 2
        local margin_y = animated and 3 + 3 * math.cos(phase * 0.8) or 2
        ugui.panel({
            uid = allocate(1),
            layout = ugui.flex():direction('column'):gap(3):shrink(0),
            w = level == 1 and 580 or ugui.pct(1),
            h = ugui.auto(),
            minw = level == 1 and 580 or 0,
            px = margin_x,
            py = margin_y,
            fill = {r = 225 + level * 2, g = 232 + level, b = 250 - level},
            stroke = {r = 130 + level * 6, g = 155, b = 190},
        }, function()
            ugui.panel({
                uid = allocate(1),
                layout = ugui.flex():direction(level % 2 == 0 and 'row-reverse' or 'row')
                    :gap(ugui.pct(0.01) + ugui.px(2)):align_items('center'),
                w = ugui.pct(1),
                h = ugui.auto(),
                p = 2,
            }, function()
                ugui.label({
                    uid = allocate(1),
                    layout = ugui.flex():basis(ugui.pct(0.6)):grow(1):shrink(1),
                    minw = 60,
                    maxw = 360,
                    h = ugui.auto(),
                    text = string.format('Column %02d / level %02d', column, level),
                    wrap = true,
                })
                ugui.label({
                    uid = allocate(1),
                    layout = ugui.flex():basis(80):grow(1):shrink(2):align_self('end'),
                    minw = 40,
                    maxw = 160,
                    h = ugui.auto(),
                    text = animated and 'Moving x/y spacing' or 'Intrinsic + flex',
                    wrap = true,
                    text_color = {r = 65, g = 90, b = 130},
                })
            end)

            ugui.panel({
                uid = allocate(1),
                layout = ugui.flex():direction(directions[(level - 1) % #directions + 1])
                    :wrap(level % 2 == 0 and 'wrap-reverse' or 'wrap')
                    :gap(4, 3):justify_content(distributions[(level - 1) % #distributions + 1])
                    :align_items(alignments[(level - 1) % #alignments + 1]):align_content('space-around'),
                w = ugui.pct(1) - ugui.px(4),
                h = level % 4 < 2 and 58 or 76,
                p = 2,
            }, function()
                for item = 1, 4 do
                    ugui.label({
                        uid = allocate(1),
                        layout = ugui.flex():basis(ugui.pct(0.3) + ugui.px(item * 2))
                            :grow(item % 2):shrink(item):align_self(item == 4 and 'center' or 'auto'),
                        w = ugui.auto(),
                        h = ugui.auto(),
                        minw = 42,
                        maxw = 150,
                        minh = 16,
                        maxh = 30,
                        px = 3,
                        py = 1,
                        text = ({'Auto size', '30% + px', 'Min / max', 'Grow / shrink'})[item],
                        fill = {r = 248 - item * 8, g = 245, b = 220 + item * 6},
                        text_color = black,
                        wrap = true,
                    })
                end
            end)

            if level < stress2_depth then
                place_level(level + 1)
            else
                ugui.label({
                    uid = allocate(1),
                    layout = ugui.flex():align_self('center'):shrink(0),
                    w = ugui.pct(0.75) + ugui.px(8),
                    h = ugui.auto(),
                    p = 4,
                    text = 'Ten levels deep: percentage sizing, intrinsic measurement, wrapping and animated spacing.',
                    wrap = true,
                    fill = {r = 210, g = 239, b = 221},
                })
            end
        end)
    end

    place_level(1)
end

local function draw_stress2_content()
    local time = (type(love) == 'table' and love.timer.getTime() or os.clock())
    ugui.panel({
        uid = UID.ControlStress2Root,
        w = ugui.pct(1) - ugui.px(16),
        h = ugui.pct(1) - ugui.px(8),
        layout = ugui.flex():direction('column'):gap(4),
        px = 8,
        py = 4,
    }, function()
        ugui.label({
            uid = UID.ControlStress2Caption,
            layout = ugui.flex():shrink(0),
            w = ugui.pct(1),
            h = ugui.auto(),
            minh = 32,
            text = '50 horizontal flex columns / 10 levels each / animated x-y spacing. Scroll to explore.',
            wrap = true,
            hittestable = false,
        })
        ugui.panel({
            uid = UID.ControlStress2Viewport,
            w = ugui.pct(1) - ugui.px(16),
            layout = ugui.flex():direction('row'):gap(12):align_items('start'):basis(0):grow(1),
            minh = 1,
            p = 8,
            x_overflow = 'scroll',
            y_overflow = 'scroll',
            fill = {r = 246, g = 247, b = 250},
        }, function()
            for column = 1, stress_instance_count do
                draw_stress2_column(UID.ControlStress2Columns + (column - 1) * stress2_column_uid_count, column, time)
            end
        end)
    end)
end

local function draw_tab_content()
    if tab_names[state.selected_tab] == 'stress2' then
        draw_stress2_content()
        return
    end
    if state.selected_tab == 2 then
        draw_stress_content()
        return
    end

    local cards = make_cards()
    ugui.panel({
        uid = UID.CardViewportLayout,
        layout = ugui.flex():direction('column'):align_items('center'),
        w = ugui.pct(1) - ugui.px(16),
        h = ugui.pct(1) - ugui.px(16),
        p = 8,
    }, function()
        ugui.panel({
            uid = UID.ControlViewport,
            is_enabled = state.viewport_enabled,
            layout = ugui.flex():direction('column'):gap(12):align_items('start'):shrink(0),
            w = ugui.pct(1) - ugui.px(24),
            maxw = 876,
            h = ugui.pct(1) - ugui.px(28),
            px = 12,
            py = 14,
            x_overflow = 'clip',
            y_overflow = 'scroll',
            hittestable = false,
        }, function()
            for _, card in ipairs(cards) do
                make_card(card.uid, card.title, card.subtitle, card.draw)
            end
        end)
    end)
end

local function draw_content()
    ugui.panel({
        uid = UID.ToolbarLayout,
        layout = ugui.flex():wrap(true):gap(8):align_items('center'):shrink(0),
        w = ugui.pct(1),
    }, function()
        state.viewport_enabled = ugui.toggle_button({
            uid = UID.ControlViewportEnabled,
            layout = ugui.flex():shrink(0),
            w = 160,
            h = 26,
            text = 'Content enabled',
            is_checked = state.viewport_enabled,
        })
        state.plaintext = ugui.toggle_button({
            uid = UID.ControlRichTextPlaintext,
            layout = ugui.flex():shrink(0),
            w = 160,
            h = 26,
            text = 'Plaintext',
            is_checked = state.plaintext,
        })
    end)

    ugui.panel({
        uid = UID.TabcontrolLayout,
        layout = ugui.flex():basis(0):grow(1),
        w = ugui.pct(1),
    }, function()
        local result = ugui.tabcontrol({
            uid = UID.MainTabcontrol,
            w = ugui.pct(1),
            h = ugui.pct(1),
            items = tab_names,
            selected_index = state.selected_tab,
        }, draw_tab_content)
        state.selected_tab = result.selected_index
    end)
end

---@type UguiCoreProperties
local core_properties = {
    text_antialiased = true,
    text_color = '#000000',
    font_size = 12,
    font_name = 'Segoe UI',
    icon_size = 16,
    plaintext = false,
}

emu.atpaint(function()
    core_properties.plaintext = state.plaintext
    begin_frame(core_properties)

    ugui.panel({
        uid = UID.PageLayout,
        layout = ugui.flex():direction('column'):gap(8):align_items('start'),
        w = ugui.pct(1) - ugui.px(16),
        h = ugui.pct(1) - ugui.px(16),
        p = 8,
    }, function()
        ugui.panel({
            uid = UID.HeaderLayout,
            layout = ugui.flex():gap(8):justify_content('center'):align_items('center'):shrink(0),
            w = ugui.pct(1),
        }, function()
            local image_size = 22
            ugui.panel({
                uid = UID.ControlHeaderLeftPanel,
                layout = ugui.flex():shrink(0),
                w = image_size,
                h = image_size,
                background_image = background_image,
                background_repeat = 'no-repeat',
                background_size = {x = image_size, y = image_size},
            })
            ugui.label({
                uid = UID.ControlHeader,
                layout = ugui.flex():shrink(0),
                text = 'ugui demo',
                text_color = {r = 35, g = 42, b = 54},
                hittestable = false,
            })
            ugui.panel({
                uid = UID.ControlHeaderRightPanel,
                layout = ugui.flex():shrink(0),
                w = image_size,
                h = image_size,
                background_image = background_image,
                background_repeat = 'no-repeat',
                background_size = {x = image_size, y = image_size},
            })
        end)
        draw_content()
    end)

    end_frame()
end)
