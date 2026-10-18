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
local stress2_depth = 10
local stress2_column_uid_count = stress2_depth * (ugui.panel_uids() * 3 + ugui.label_uids() * 7)

local UID = UIDProvider.allocate_once('OverlappingControlsDemoTabsV37', function(enum_next)
    local card_uid_count = ugui.panel_uids() * 2 + ugui.label_uids() * 2
    return {
        MainTabcontrol = enum_next(ugui.tabcontrol_uids(#tab_names)),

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

        ControlHeader = enum_next(ugui.label_uids()),
        ControlHeaderLeftPanel = enum_next(ugui.panel_uids()),
        ControlHeaderRightPanel = enum_next(ugui.panel_uids()),
        ControlViewport = enum_next(ugui.panel_uids()),
        ControlViewportEnabled = enum_next(ugui.toggle_button_uids()),
        ControlCoreBackButton = enum_next(ugui.button_uids()),
        ControlCoreFrontButton = enum_next(ugui.button_uids()),
        ControlCoreOverlapSwap = enum_next(ugui.button_uids()),
        ControlCoreClipButton = enum_next(ugui.button_uids()),
        ControlCoreMovingButton = enum_next(ugui.button_uids()),
        ControlCoreAlignmentOuterButton = enum_next(ugui.button_uids()),
        ControlCoreAlignmentInnerButton = enum_next(ugui.button_uids()),
        ControlCoreClipParentButton = enum_next(ugui.button_uids()),
        ControlCoreFontParentButton = enum_next(ugui.button_uids()),
        ControlCoreFontOverrideButton = enum_next(ugui.button_uids()),
        ControlCoreFontInheritedLabel = enum_next(ugui.label_uids()),
        ControlCoreEnabledButton = enum_next(ugui.button_uids()),
        ControlCoreEnabledToggle = enum_next(ugui.button_uids()),
        ControlCoreTooltipNormal = enum_next(ugui.button_uids()),
        ControlCoreTooltipLong = enum_next(ugui.button_uids()),
        ControlCoreTooltipTall = enum_next(ugui.button_uids()),
        ControlCoreContextMenu = enum_next(ugui.button_uids()),
        ControlCoreContextMenuResult = enum_next(ugui.label_uids()),
        ControlButtonBasic = enum_next(ugui.button_uids()),
        ControlButtonDisabled = enum_next(ugui.button_uids()),
        ControlButtonCustom = enum_next(ugui.button_uids()),
        ControlRichTextButton = enum_next(ugui.button_uids()),
        ControlToggleChecked = enum_next(ugui.toggle_button_uids()),
        ControlRichTextPlaintext = enum_next(ugui.toggle_button_uids()),
        ControlTextStart = enum_next(ugui.textbox_uids()),
        ControlTextCenter = enum_next(ugui.textbox_uids()),
        ControlTextEnd = enum_next(ugui.textbox_uids()),
        ControlTextAuto = enum_next(ugui.textbox_uids()),
        ControlStickCenter = enum_next(ugui.joystick_uids()),
        ControlStickUpper = enum_next(ugui.joystick_uids()),
        ControlStickLower = enum_next(ugui.joystick_uids()),
        ControlListLong = enum_next(ugui.listbox_uids()),
        ControlListHorizontal = enum_next(ugui.listbox_uids()),
        ControlListAuto = enum_next(ugui.listbox_uids()),
        ControlListNoSelection = enum_next(ugui.listbox_uids()),
        ControlListEmpty = enum_next(ugui.listbox_uids()),
        ControlRichTextList = enum_next(ugui.listbox_uids()),
        ControlScrollHorizontal = enum_next(ugui.scrollbar_uids()),
        ControlScrollVertical = enum_next(ugui.scrollbar_uids()),
        ControlComboBasic = enum_next(ugui.combobox_uids()),
        ControlComboEditable = enum_next(ugui.combobox_uids()),
        ControlComboFontSize = enum_next(ugui.combobox_uids()),
        ControlRichTextHorizontalAlignment = enum_next(ugui.combobox_uids()),
        ControlRichTextVerticalAlignment = enum_next(ugui.combobox_uids()),
        ControlCarouselSelection = enum_next(ugui.carrousel_button_uids()),
        ControlCoreMovingPanel = enum_next(ugui.panel_uids()),
        ControlCoreClipPanel = enum_next(ugui.panel_uids()),
        ControlCoreEnabledPanel = enum_next(ugui.panel_uids()),
        ControlPanelBlue = enum_next(ugui.panel_uids()),
        ControlPanelDashed = enum_next(ugui.panel_uids()),
        ControlPanelImage = enum_next(ugui.panel_uids()),
        ControlPanelBackground = enum_next(ugui.panel_uids()),
        ControlPanelRepeatX = enum_next(ugui.panel_uids()),
        ControlPanelRepeatY = enum_next(ugui.panel_uids()),
        ControlPanelNoRepeat = enum_next(ugui.panel_uids()),
        ControlPanelCover = enum_next(ugui.panel_uids()),
        ControlPanelContain = enum_next(ugui.panel_uids()),
        ControlPanelNineSlice = enum_next(ugui.panel_uids()),
        ControlPanelPainterImage = enum_next(ugui.panel_uids()),
        ControlNumberPositive = enum_next(ugui.numberbox_uids()),
        ControlNumberNegative = enum_next(ugui.numberbox_uids()),
        ControlCoreMovingX = enum_next(ugui.label_uids()),
        ControlCoreEnabledCount = enum_next(ugui.label_uids()),
        ControlTextCaptionStart = enum_next(ugui.label_uids()),
        ControlTextCaptionCenter = enum_next(ugui.label_uids()),
        ControlTextCaptionEnd = enum_next(ugui.label_uids()),
        ControlLabelHitTest = enum_next(ugui.label_uids()),
        ControlLabelWingdings = enum_next(ugui.label_uids()),
        ControlLabelConsolas = enum_next(ugui.label_uids()),
        ControlLabelIcons = enum_next(ugui.label_uids() * #icon_gallery),
        ControlRichTextLabel = enum_next(ugui.label_uids()),
        ControlRichTextFit = enum_next(ugui.label_uids()),
        ControlPlaintextFit = enum_next(ugui.label_uids()),
        ControlSimpleTextFit = enum_next(ugui.label_uids()),
        ControlPanelRepeatLabel = enum_next(ugui.label_uids()),
        ControlPanelRepeatXLabel = enum_next(ugui.label_uids()),
        ControlPanelRepeatYLabel = enum_next(ugui.label_uids()),
        ControlPanelNoRepeatLabel = enum_next(ugui.label_uids()),
        ControlPanelCoverLabel = enum_next(ugui.label_uids()),
        ControlPanelContainLabel = enum_next(ugui.label_uids()),
        ControlPanelNineSliceLabel = enum_next(ugui.label_uids()),
        ControlPanelPainterImageLabel = enum_next(ugui.label_uids()),

        ControlStressViewport = enum_next(ugui.panel_uids()),
        ControlStressNestedPanels = enum_next(ugui.panel_uids() * 10),
        ControlStressButtons = enum_next(ugui.button_uids() * stress_instance_count),
        ControlStressCarrouselButtons = enum_next(ugui.carrousel_button_uids() * stress_instance_count),
        ControlStressComboboxes = enum_next(ugui.combobox_uids() * stress_instance_count),
        ControlStressJoysticks = enum_next(ugui.joystick_uids() * stress_instance_count),
        ControlStressLabels = enum_next(ugui.label_uids() * stress_instance_count),
        ControlStressListboxes = enum_next(ugui.listbox_uids() * stress_instance_count),
        ControlStressMenus = enum_next(256 * stress_instance_count),
        ControlStressNumberboxes = enum_next(ugui.numberbox_uids() * stress_instance_count),
        ControlStressPanels = enum_next(ugui.panel_uids() * stress_instance_count),
        ControlStressScrollbars = enum_next(ugui.scrollbar_uids() * stress_instance_count),
        ControlStressSpinners = enum_next(ugui.spinner_uids() * stress_instance_count),
        ControlStressTabcontrols = enum_next(ugui.tabcontrol_uids(2) * stress_instance_count),
        ControlStressTextboxes = enum_next(ugui.textbox_uids() * stress_instance_count),
        ControlStressToggleButtons = enum_next(ugui.toggle_button_uids() * stress_instance_count),
        ControlStressTrackbars = enum_next(ugui.trackbar_uids() * stress_instance_count),
        ControlStressCheckboxes = enum_next(ugui.checkbox_uids() * stress_instance_count),
        ControlStressColorpickers = enum_next(ugui.colorpicker_uids() * stress_instance_count),
        ControlStressWindows = enum_next(ugui.window_uids() * stress_instance_count),
        ControlStress2Viewport = enum_next(ugui.panel_uids()),
        ControlStress2Caption = enum_next(ugui.label_uids()),
        ControlStress2Columns = enum_next(stress2_column_uid_count * stress_instance_count),
        ControlSpinnerDefault = enum_next(ugui.spinner_uids()),
        ControlSpinnerBounded = enum_next(ugui.spinner_uids()),
        ControlSpinnerHorizontal = enum_next(ugui.spinner_uids()),
        ControlTabcontrol = enum_next(ugui.tabcontrol_uids(#tabcontrol_items)),
        ControlWindow = enum_next(ugui.window_uids()),
        ControlWindowContentPanel = enum_next(ugui.panel_uids()),
        ControlWindowContentLabel = enum_next(ugui.label_uids()),
        ControlWindowClickCountLabel = enum_next(ugui.label_uids()),
        ControlWindowResultLabel = enum_next(ugui.label_uids()),
        ControlWindowContentButton = enum_next(ugui.button_uids()),
        ControlWindowReopen = enum_next(ugui.button_uids()),
        ControlWindowEnabledToggle = enum_next(ugui.toggle_button_uids()),
        ControlWindowDraggableToggle = enum_next(ugui.toggle_button_uids()),
        ControlWindowResizableToggle = enum_next(ugui.toggle_button_uids()),
        ControlWindowMinimizableToggle = enum_next(ugui.toggle_button_uids()),
        ControlWindowMaximizableToggle = enum_next(ugui.toggle_button_uids()),
        ControlWindowClosableToggle = enum_next(ugui.toggle_button_uids()),
        ControlWindowTitlebarSizeLabel = enum_next(ugui.label_uids()),
        ControlWindowTitlebarSizeSpinner = enum_next(ugui.spinner_uids()),
        ControlWindowResizeGripSizeLabel = enum_next(ugui.label_uids()),
        ControlWindowResizeGripSizeSpinner = enum_next(ugui.spinner_uids()),
        ControlWindowTitlebarPositionLabel = enum_next(ugui.label_uids()),
        ControlWindowTitlebarPosition = enum_next(ugui.carrousel_button_uids()),
        ControlTabcontrolPanel = enum_next(ugui.panel_uids()),
        ControlTabcontrolLabel = enum_next(ugui.label_uids()),
        ControlSpinnerDefaultLabel = enum_next(ugui.label_uids()),
        ControlSpinnerBoundedLabel = enum_next(ugui.label_uids()),
        ControlSpinnerHorizontalLabel = enum_next(ugui.label_uids()),

        ControlButtonChildSlot = enum_next(ugui.button_uids()),
        ControlButtonChildLabel = enum_next(ugui.label_uids()),
        ControlToggleChildSlot = enum_next(ugui.toggle_button_uids()),
        ControlToggleChildLabel = enum_next(ugui.label_uids()),
        ControlTextboxChildSlot = enum_next(ugui.textbox_uids()),
        ControlTextboxChildLabel = enum_next(ugui.label_uids()),
        ControlJoystickChildSlot = enum_next(ugui.joystick_uids()),
        ControlJoystickChildLabel = enum_next(ugui.label_uids()),
        ControlListboxChildSlot = enum_next(ugui.listbox_uids()),
        ControlListboxChildLabel = enum_next(ugui.label_uids()),
        ControlScrollbarChildSlot = enum_next(ugui.scrollbar_uids()),
        ControlScrollbarChildLabel = enum_next(ugui.label_uids()),
        ControlComboboxChildSlot = enum_next(ugui.combobox_uids()),
        ControlComboboxChildLabel = enum_next(ugui.label_uids()),
        ControlCarouselChildSlot = enum_next(ugui.carrousel_button_uids()),
        ControlCarouselChildLabel = enum_next(ugui.label_uids()),
        ControlPanelChildSlot = enum_next(ugui.panel_uids()),
        ControlPanelChildLabel = enum_next(ugui.label_uids()),
        ControlNumberboxChildSlot = enum_next(ugui.numberbox_uids()),
        ControlNumberboxChildLabel = enum_next(ugui.label_uids()),
        ControlLabelChildSlot = enum_next(ugui.label_uids()),
        ControlLabelChildLabel = enum_next(ugui.label_uids()),
        ControlSpinnerChildSlot = enum_next(ugui.spinner_uids()),
        ControlSpinnerChildLabel = enum_next(ugui.label_uids()),
        ControlTabcontrolChildSlot = enum_next(ugui.tabcontrol_uids(#tabcontrol_items)),
        ControlTabcontrolChildLabel = enum_next(ugui.label_uids()),
        CardCoreTextColorInheritance = enum_next(card_uid_count),
        ControlCoreTextColorPanel = enum_next(ugui.panel_uids()),
        ControlCoreTextColorLabel = enum_next(ugui.label_uids()),
        ControlCoreFontSizePanel = enum_next(ugui.panel_uids()),
        ControlCoreFontSizeLabel = enum_next(ugui.label_uids()),
        ControlCoreFontNamePanel = enum_next(ugui.panel_uids()),
        ControlCoreFontNameLabel = enum_next(ugui.label_uids()),
        ControlCoreTextAntialiasPanel = enum_next(ugui.panel_uids()),
        ControlCoreTextAntialiasLabel = enum_next(ugui.label_uids()),
        CardCoreComboboxOpacity = enum_next(card_uid_count),
        ControlCoreOpacityCombobox = enum_next(ugui.combobox_uids()),
        ControlCoreOpacityTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCoreOpacityLabel = enum_next(ugui.label_uids()),
        CardCorePadding = enum_next(card_uid_count),
        ControlCorePaddingButton = enum_next(ugui.button_uids()),
        ControlCorePaddingPlTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCorePaddingPtTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCorePaddingPrTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCorePaddingPbTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCorePaddingPlLabel = enum_next(ugui.label_uids()),
        ControlCorePaddingPtLabel = enum_next(ugui.label_uids()),
        ControlCorePaddingPrLabel = enum_next(ugui.label_uids()),
        ControlCorePaddingPbLabel = enum_next(ugui.label_uids()),
        CardCheckboxChecked = enum_next(card_uid_count),
        CardCheckboxChildSlot = enum_next(card_uid_count),
        ControlCheckboxChecked = enum_next(ugui.checkbox_uids()),
        ControlCheckboxChildSlot = enum_next(ugui.checkbox_uids()),
        ControlCheckboxChildLabel = enum_next(ugui.label_uids()),
        ControlCheckboxWidthTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCheckboxHeightTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCheckboxWidthLabel = enum_next(ugui.label_uids()),
        ControlCheckboxHeightLabel = enum_next(ugui.label_uids()),
        ControlCheckboxEnabledToggle = enum_next(ugui.toggle_button_uids()),
        CardCoreStyleMerge = enum_next(card_uid_count),
        ControlCoreStyleDefaultButton = enum_next(ugui.button_uids()),
        ControlCoreStyleOverrideButton = enum_next(ugui.button_uids()),
        ControlCoreIconSizePanel = enum_next(ugui.panel_uids()),
        ControlCoreIconSizeLabel = enum_next(ugui.label_uids()),
        ControlCoreTextWrapCheckbox = enum_next(ugui.checkbox_uids()),
        ControlCoreTextClipCheckbox = enum_next(ugui.checkbox_uids()),
        ControlCoreTextFitCheckbox = enum_next(ugui.checkbox_uids()),
        ControlCoreTextAlignXCarrousel = enum_next(ugui.carrousel_button_uids()),
        ControlCoreTextAlignYCarrousel = enum_next(ugui.carrousel_button_uids()),
        CardColorpicker = enum_next(card_uid_count),
        ControlColorpicker = enum_next(ugui.colorpicker_uids()),
        ControlColorpickerShape = enum_next(ugui.carrousel_button_uids()),
        ControlColorpickerBand = enum_next(ugui.carrousel_button_uids()),
        ControlColorpickerEnabled = enum_next(ugui.toggle_button_uids()),
        ControlColorpickerSwatch = enum_next(ugui.panel_uids()),
        ControlColorpickerValue = enum_next(ugui.label_uids()),
        CardTrackbar = enum_next(card_uid_count),
        ControlTrackbar = enum_next(ugui.trackbar_uids()),
        ControlTrackbarOrientation = enum_next(ugui.carrousel_button_uids()),
        ControlTrackbarPalette = enum_next(ugui.carrousel_button_uids()),
        ControlTrackbarThickness = enum_next(ugui.trackbar_uids()),
        ControlTrackbarBarWidth = enum_next(ugui.trackbar_uids()),
        ControlTrackbarBarHeight = enum_next(ugui.trackbar_uids()),
        ControlTrackbarValueLabel = enum_next(ugui.label_uids()),
        ControlTrackbarThicknessLabel = enum_next(ugui.label_uids()),
        ControlTrackbarBarWidthLabel = enum_next(ugui.label_uids()),
        ControlTrackbarBarHeightLabel = enum_next(ugui.label_uids()),
        CardCoreRotation = enum_next(card_uid_count),
        ControlCoreRotationPanel = enum_next(ugui.panel_uids()),
        ControlCoreRotationLabel = enum_next(ugui.label_uids()),
        ControlCoreRotationButton = enum_next(ugui.button_uids()),
        ControlCoreRotationCheckbox = enum_next(ugui.checkbox_uids()),
        ControlCoreRotationAngleLabel = enum_next(ugui.label_uids()),
        ControlCoreRotationTrackbar = enum_next(ugui.trackbar_uids()),
        CardCoreLengthArithmetic = enum_next(card_uid_count),
        ControlCoreLengthPanel = enum_next(ugui.panel_uids()),
        ControlCoreLengthButton = enum_next(ugui.button_uids()),
        ControlCoreLengthPercentTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCoreLengthOffsetTrackbar = enum_next(ugui.trackbar_uids()),
        ControlCoreLengthPercentLabel = enum_next(ugui.label_uids()),
        ControlCoreLengthOffsetLabel = enum_next(ugui.label_uids()),
        CardCoreOverflow = enum_next(card_uid_count),
        ControlCoreOverflowPanel = enum_next(ugui.panel_uids()),
        ControlCoreOverflowButton = enum_next(ugui.button_uids()),
        ControlCoreOverflowXCarrousel = enum_next(ugui.carrousel_button_uids()),
        ControlCoreOverflowYCarrousel = enum_next(ugui.carrousel_button_uids()),
        ControlCoreOverflowXLabel = enum_next(ugui.label_uids()),
        ControlCoreOverflowYLabel = enum_next(ugui.label_uids()),
        CardCoreStacks = enum_next(card_uid_count),
        ControlCoreStackPanels = enum_next(ugui.panel_uids() * 2),
        ControlCoreStackLabels = enum_next(ugui.label_uids() * 2),
        ControlCoreStackButtons = enum_next(ugui.button_uids() * 4),
        Fixme = enum_next(ugui.panel_uids()),
        PageLayout = enum_next(ugui.panel_uids()),
        CardViewportLayout = enum_next(ugui.panel_uids()),
        HeaderLayout = enum_next(ugui.panel_uids()),
        ToolbarLayout = enum_next(ugui.panel_uids()),
        TabcontrolLayout = enum_next(ugui.panel_uids()),
        ControlCoreRotationActionsRow = enum_next(ugui.panel_uids()),
        ControlCoreFontChildrenRow = enum_next(ugui.panel_uids()),
        ControlCoreTextOptionsRow = enum_next(ugui.panel_uids()),
        ControlCoreTextAlignmentsRow = enum_next(ugui.panel_uids()),
        ControlCoreTextPropertiesRow = enum_next(ugui.panel_uids()),
        ControlCoreStylesRow = enum_next(ugui.panel_uids()),
        ControlCoreTooltipsRow = enum_next(ugui.panel_uids()),
        ControlButtonStatesRow = enum_next(ugui.panel_uids()),
        ControlTextAlignmentRow = enum_next(ugui.panel_uids()),
        ControlTextAlignmentColumns = enum_next(ugui.panel_uids() * 3),
        ControlStickPositionsRow = enum_next(ugui.panel_uids()),
        ControlScrollAxesRow = enum_next(ugui.panel_uids()),
        ControlPanelStylesLayout = enum_next(ugui.panel_uids()),
        ControlPanelImagesLayout = enum_next(ugui.panel_uids()),
        ControlPanelImageCells = enum_next(ugui.panel_uids() * 8),
        ControlNumberValuesLayout = enum_next(ugui.panel_uids()),
        ControlLabelStylesLayout = enum_next(ugui.panel_uids()),
        ControlLabelIconsLayout = enum_next(ugui.panel_uids()),
        ControlRichTextLayout = enum_next(ugui.panel_uids()),
        ControlRichTextOptionsLayout = enum_next(ugui.panel_uids()),
        ControlLabelFitLayout = enum_next(ugui.panel_uids()),
        ControlWindowLayout = enum_next(ugui.panel_uids()),
        ControlWindowOptionsLayout = enum_next(ugui.panel_uids()),
        ControlWindowStage = enum_next(ugui.panel_uids()),
        ControlColorpickerLayout = enum_next(ugui.panel_uids()),
        ControlColorpickerOptionsLayout = enum_next(ugui.panel_uids()),
        ControlStressCells = enum_next(ugui.panel_uids() * stress_instance_count),
        ControlStress2Root = enum_next(ugui.panel_uids()),
    }
end)

local state = {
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
    local card_panel_uid_count = ugui.panel_uids()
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
            uid = uid + card_panel_uid_count,
            w = ugui.pct(1),
            text = title,
            text_color = {r = 30, g = 36, b = 48},
            font_size = 16,
            hittestable = false,
        })
        ugui.label({
            uid = uid + card_panel_uid_count + ugui.label_uids(),
            w = ugui.pct(1),
            text = subtitle,
            text_color = {r = 90, g = 96, b = 108},
            font_size = 12,
            hittestable = false,
            wrap = true,
        })
        ugui.panel({
            uid = uid + card_panel_uid_count + ugui.label_uids() * 2,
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
                local moving_x = (math.sin(os.clock()) + 1) * 65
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
        add('CoreAlignment', 'Aligned child positions',
            'ugui.align() centers a control within the remaining parent space on each axis.',
            function()
                local alignment_x = (math.sin(os.clock()) + 1) / 2
                local alignment_y = (math.cos(os.clock()) + 1) / 2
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
                        uid = UID.ControlCoreStackPanels + (index - 1) * ugui.panel_uids(),
                        w = ugui.auto(),
                        h = ugui.auto(),
                        p = 10,
                        layout = ugui.flex():direction(direction):gap(gaps[index]):align_items('start'),
                        fill = {r = 238, g = 246, b = 255},
                        stroke = {r = 45, g = 100, b = 175},
                        stroke_style = {width = 1},
                    }, function()
                        ugui.label({
                            uid = UID.ControlCoreStackLabels + (index - 1) * ugui.label_uids(),
                            layout = ugui.flex():shrink(0),
                            x = math.sin(os.clock() * 5) * 20,
                            y = math.sin(os.clock() * 5) * 20,
                            w = ugui.auto(),
                            h = ugui.auto(),
                            text = string.format('%s flex: %d px gap', direction, gaps[index]),
                            text_color = black,
                            hittestable = false,
                        })
                        for button_index, text in ipairs({'Short', 'Longer button'}) do
                            ugui.button({
                                uid = UID.ControlCoreStackButtons
                                    + ((index - 1) * 2 + button_index - 1) * ugui.button_uids(),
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
        add('ButtonCustom', 'Custom drawing', 'Users can provide a `Button.draw` callback to draw their own button graphics.',
            function()
                ugui.button({
                    uid = UID.ControlButtonCustom,
                    w = 190,
                    h = 58,
                    text = 'Custom-drawn button',
                    draw = function(control)
                        local p = painter.current()
                        local data = ugui.internal.control_data[control.uid]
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
                            uid = UID.ControlTextAlignmentColumns + (i - 1) * ugui.panel_uids(),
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
                    ugui.joystick({uid = UID.ControlStickUpper, layout = ugui.flex():shrink(0), w = 90, h = 80, position = {x = math.sin(os.clock()) * 80, y = math.cos(os.clock()) * 80}})
                    ugui.joystick({uid = UID.ControlStickLower, layout = ugui.flex():shrink(0), w = 90, h = 140, position = {x = math.sin(os.clock()) * 80, y = math.cos(os.clock()) * 80}})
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
                            uid = UID.ControlPanelImageCells + (i - 1) * ugui.panel_uids(),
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
                            uid = UID.ControlLabelIcons + (i - 1) * ugui.label_uids(),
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
            '`Label.fit` makes text fit to the control rectangle.',
            function()
                ugui.panel({
                    uid = UID.ControlLabelFitLayout,
                    w = ugui.pct(1),
                    minw = 80,
                    maxw = 360,
                    layout = ugui.flex():direction('column'):gap(12):align_items('start'),
                }, function()
                    local time = os.clock()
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

local stress_tabcontrol_uid_count = ugui.tabcontrol_uids(#stress_tab_items)

local stress_control_builders = {
    {
        first_uid = UID.ControlStressCheckboxes,
        uid_count = ugui.checkbox_uids,
        place = function(uid, index)
            ugui.checkbox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('Check %02d', index), is_checked = index % 2 == 0})
        end,
    },
    {
        first_uid = UID.ControlStressColorpickers,
        uid_count = ugui.colorpicker_uids,
        place = function(uid, index)
            ugui.colorpicker({uid = uid, w = ugui.pct(1), h = ugui.pct(1), color = {r = index / stress_instance_count * 255, g = 128, b = 200}})
        end,
    },
    {
        first_uid = UID.ControlStressWindows,
        uid_count = ugui.window_uids,
        place = function(uid, index)
            ugui.window({uid = uid, w = ugui.pct(1), h = ugui.pct(1), title = string.format('Window %02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressButtons,
        uid_count = ugui.button_uids,
        place = function(uid, index)
            ugui.button({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('B%02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressCarrouselButtons,
        uid_count = ugui.carrousel_button_uids,
        place = function(uid, index)
            ugui.carrousel_button({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = {'left', 'right'}, selected_index = index % 2 + 1})
        end,
    },
    {
        first_uid = UID.ControlStressComboboxes,
        uid_count = ugui.combobox_uids,
        place = function(uid, index)
            ugui.combobox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_list_items, selected_index = index % #stress_list_items + 1})
        end,
    },
    {
        first_uid = UID.ControlStressJoysticks,
        uid_count = ugui.joystick_uids,
        place = function(uid, index)
            ugui.joystick({uid = uid, w = ugui.pct(1), h = ugui.pct(1), position = {x = 0, y = 0}, mag = 0})
        end,
    },
    {
        first_uid = UID.ControlStressLabels,
        uid_count = ugui.label_uids,
        place = function(uid, index)
            ugui.label({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('label_%02d', index), text_color = black})
        end,
    },
    {
        first_uid = UID.ControlStressListboxes,
        uid_count = ugui.listbox_uids,
        place = function(uid, index)
            ugui.listbox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_list_items, selected_index = index % #stress_list_items + 1})
        end,
    },
    {
        first_uid = UID.ControlStressMenus,
        uid_count = 256,
        place = function(uid, index)
            ugui.menu({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_menu_items})
        end,
    },
    {
        first_uid = UID.ControlStressNumberboxes,
        uid_count = ugui.numberbox_uids,
        place = function(uid, index)
            -- Numberbox's internal unit merge currently requires numeric dimensions.
            ugui.numberbox({uid = uid, w = 120, h = 52, value = index, places = 2, show_negative = true})
        end,
    },
    {
        first_uid = UID.ControlStressPanels,
        uid_count = ugui.panel_uids,
        place = function(uid, index)
            ugui.panel({uid = uid, w = ugui.pct(1), h = ugui.pct(1)})
        end,
    },
    {
        first_uid = UID.ControlStressScrollbars,
        uid_count = ugui.scrollbar_uids,
        place = function(uid, index)
            ugui.scrollbar({uid = uid, w = ugui.pct(1), h = ugui.pct(1), value = 0.5, ratio = 0.35})
        end,
    },
    {
        first_uid = UID.ControlStressSpinners,
        uid_count = ugui.spinner_uids,
        place = function(uid, index)
            ugui.spinner({uid = uid, w = ugui.pct(1), h = ugui.pct(1), value = index, increment = 1, minimum_value = 0, maximum_value = 99})
        end,
    },
    {
        first_uid = UID.ControlStressTabcontrols,
        uid_count = stress_tabcontrol_uid_count,
        place = function(uid, index)
            ugui.tabcontrol({uid = uid, w = ugui.pct(1), h = ugui.pct(1), items = stress_tab_items, selected_index = 1})
        end,
    },
    {
        first_uid = UID.ControlStressTextboxes,
        uid_count = ugui.textbox_uids,
        place = function(uid, index)
            ugui.textbox({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('text_%02d', index)})
        end,
    },
    {
        first_uid = UID.ControlStressToggleButtons,
        uid_count = ugui.toggle_button_uids,
        place = function(uid, index)
            ugui.toggle_button({uid = uid, w = ugui.pct(1), h = ugui.pct(1), text = string.format('T%02d', index), is_checked = index % 2 == 0})
        end,
    },
    {
        first_uid = UID.ControlStressTrackbars,
        uid_count = ugui.trackbar_uids,
        place = function(uid, index)
            ugui.trackbar({uid = uid, w = ugui.pct(1), h = ugui.pct(1), value = 0.5})
        end,
    },
}

local function place_stress_controls()
    for index = 1, stress_instance_count do
        -- Keep each cell non-flex so all widget kinds deliberately overlap.
        ugui.panel({
            uid = UID.ControlStressCells + (index - 1) * ugui.panel_uids(),
            w = ugui.pct(0.1),
            maxw = 120,
            h = 52,
        }, function()
            for builder_index = 1, #stress_control_builders do
                local builder = stress_control_builders[builder_index]
                local uid_count = builder.uid_count
                if type(uid_count) == 'function' then
                    uid_count = uid_count()
                end
                builder.place(builder.first_uid + (index - 1) * uid_count, index)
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
        uid = UID.ControlStressNestedPanels + (level - 1) * ugui.panel_uids(),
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
            uid = allocate(ugui.panel_uids()),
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
                uid = allocate(ugui.panel_uids()),
                layout = ugui.flex():direction(level % 2 == 0 and 'row-reverse' or 'row')
                    :gap(ugui.pct(0.01) + ugui.px(2)):align_items('center'),
                w = ugui.pct(1),
                h = ugui.auto(),
                p = 2,
            }, function()
                ugui.label({
                    uid = allocate(ugui.label_uids()),
                    layout = ugui.flex():basis(ugui.pct(0.6)):grow(1):shrink(1),
                    minw = 60,
                    maxw = 360,
                    h = ugui.auto(),
                    text = string.format('Column %02d / level %02d', column, level),
                    wrap = true,
                })
                ugui.label({
                    uid = allocate(ugui.label_uids()),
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
                uid = allocate(ugui.panel_uids()),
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
                        uid = allocate(ugui.label_uids()),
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
                    uid = allocate(ugui.label_uids()),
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
    local time = os.clock()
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
