-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class ComboBox : UguiControl
---@field public items RichText[] The items contained in the control.
---@field public selected_index integer? The index of the currently selected item into the items array. If nil, no item is selected.
---@field public editable boolean? Whether the user can type in the combobox to filter the items.
---@field public preview_change boolean? Whether the returned selected index can change while the combobox is open.
---@field public combobox_button_base UguiControlProps? Base properties for the drop-down button.
---@field public combobox_textbox_base UguiControlProps? Base properties for the editable textbox.
---@field public combobox_listbox_base UguiControlProps? Base properties for the item list.
---A combobox which allows the user to choose from a list of items.

ugui.internal.register_validator('ComboBox', function(o)
    ugui.internal.validate_many({
        {'table', o.items},
        {'number?', o.selected_index},
        {'boolean?', o.editable},
        {'boolean?', o.preview_change},
        {'UguiControlProps', o.combobox_button_base},
        {'UguiControlProps', o.combobox_textbox_base},
        {'UguiControlProps', o.combobox_listbox_base},
    })
end)

local function combobox_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local textbox<const> = n
    n = n + ugui.textbox_uids()

    local button<const> = n
    n = n + ugui.button_uids()

    local listbox<const> = n
    n = n + ugui.listbox_uids()

    local label_text<const> = n
    n = n + ugui.label_uids()

    local label_icon<const> = n
    n = n + ugui.label_uids()

    return {
        total = n,
        textbox = textbox,
        button = button,
        listbox = listbox,
        label_text = label_text,
        label_icon = label_icon,
    }
end
local combobox_uids<const> = combobox_get_uids()

local function combobox_initialize_data(control, data)
    data.open = false
    data.was_open = false
    data.selected_index = control.selected_index
    data.update_filter = false
    data.search_text = nil
end

---Gets the number of UID slots reserved by a ComboBox.
---@return integer
function ugui.combobox_uids()
    return combobox_uids.total
end

local function combobox_selected_index(data)
    if data.filtered_to_original then
        return data.filtered_to_original[data.selected_index]
    end
    return data.selected_index
end

local function combobox_close(control, data, cancel)
    if not data.open then return end

    local selected_index = combobox_selected_index(data)
    if cancel or selected_index == nil then
        selected_index = control.selected_index
    end
    data.open = false
    data.selected_index = selected_index
    data.primary = selected_index
    data.search_text = nil
    data.filtered_items = nil
    data.filtered_to_original = nil
    data.update_filter = false
    data.event_close_pending = true
end

local function combobox_toggle(control, data)
    if data.open then
        combobox_close(control, data, false)
    else
        data.open = true
        if control.editable then
            data.search_text = data.search_text or control.items[data.selected_index] or ''
            data.update_filter = true
        end
    end
end

---@param e UguiClickEvent
function ugui.combobox_click(e)
    local control = e.current
    ---@cast control ComboBox
    if e.button ~= 0 or control.editable then return end
    combobox_toggle(control, e.current_data)
    e.handled = true
end

---@param e UguiKeyDownEvent
function ugui.combobox_keydown(e)
    local control = e.current
    ---@cast control ComboBox
    local data = e.current_data
    if e.keycode == Mupen.keycode.SDLK_SPACE then
        data.ugui_secondary_visual_state = ugui.visual_states.active
        combobox_toggle(control, data)
        e.handled = true
        return
    end
    if not data.open then return end
    if e.keycode == Mupen.keycode.SDLK_RETURN then
        combobox_close(control, data, false)
        e.handled = true
        return
    end

    local keys = Mupen.keycode
    local navigation = e.keycode == keys.SDLK_UP or e.keycode == keys.SDLK_DOWN
        or e.keycode == keys.SDLK_PAGEUP or e.keycode == keys.SDLK_PAGEDOWN
        or e.keycode == keys.SDLK_HOME or e.keycode == keys.SDLK_END
        or (not control.editable and e.ctrl and e.keycode == keys.SDLK_C)
    local popup = data.popup_control
    if not navigation or not popup or not (popup.onkeydowncapture or popup.onkeydown) then return end

    -- FIXME: Forward to listbox... This is messy, needs cleanup!
    local forwarded = {}
    for k, v in pairs(e) do forwarded[k] = v end
    forwarded.target = popup
    forwarded.current = popup
    forwarded.target_data = ugui.internal.control_data[popup.uid]
    forwarded.current_data = forwarded.target_data
    forwarded.handled = false
    if popup.onkeydowncapture then popup.onkeydowncapture(forwarded) end
    if not forwarded.handled and popup.onkeydown then popup.onkeydown(forwarded) end
    data.selected_index = forwarded.current_data.primary
    data.primary = combobox_selected_index(data)
    e.handled = forwarded.handled
    e.cancelled = forwarded.cancelled
end

local function combobox_check_focus(control, data)
    local uid = ugui.internal.focused_control
    if uid and uid >= control.uid and uid < control.uid + combobox_uids.total then
        return
    end
    combobox_close(control, data, true)
end

---@param e UguiUnfocusEvent
function ugui.combobox_focuslost(e)
    combobox_check_focus(e.current, e.current_data)
end

---@param control ComboBox
---@param data UguiControlData
function ugui.combobox_logic(control, data)
    if not data.ugui_enabled then
        combobox_close(control, data, true)
    end

    data.closed_this_frame = data.event_close_pending == true
    data.event_close_pending = nil
    if not data.open and not data.closed_this_frame then
        data.selected_index = control.selected_index
    end

    local selected_index = combobox_selected_index(data)

    local signal_change = data.closed_this_frame and ugui.signal_change_states.ended
        or control.selected_index ~= selected_index
        and (data.open
            and (data.was_open and ugui.signal_change_states.ongoing or ugui.signal_change_states.started)
            or (data.was_open and ugui.signal_change_states.ended or ugui.signal_change_states.none))
        or ugui.signal_change_states.none

    if signal_change == ugui.signal_change_states.ended then
        data.searching = false
        data.search_text = nil
    end
    data.was_open = data.open
    data.primary = selected_index
    data.signal_change = signal_change
end

---Provides custom drawing for ComboBox.
---@param control ComboBox
---@param data UguiControlData
function ugui.combobox_draw(control, data)
end

function ugui.combobox_keyup(e)
    if e.keycode == Mupen.keycode.SDLK_SPACE then
        e.current_data.ugui_secondary_visual_state = nil
    end
end

ugui.combobox_base = {
    states = {
        [ugui.visual_states.normal] = {
            fill = ugui.color_source_to_rgba8('#E1E1E1'),
            stroke = ugui.color_source_to_rgba8('#ADADAD'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.hovered] = {
            fill = ugui.color_source_to_rgba8('#E5F1FB'),
            stroke = ugui.color_source_to_rgba8('#0078D7'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.active] = {
            fill = ugui.color_source_to_rgba8('#CCE4F7'),
            stroke = ugui.color_source_to_rgba8('#005499'),
            text_color = ugui.color_source_to_rgba8('#000000'),
        },
        [ugui.visual_states.disabled] = {
            fill = ugui.color_source_to_rgba8('#CCCCCC'),
            stroke = ugui.color_source_to_rgba8('#BFBFBF'),
            text_color = ugui.color_source_to_rgba8('#A0A0A0'),
        },
    },
    combobox_button_base = ugui.button_base,
    combobox_textbox_base = ugui.textbox_base,
    combobox_listbox_base = ugui.listbox_base,
    draw = ugui.combobox_draw,
    logic = ugui.combobox_logic,
    onclick = ugui.combobox_click,
    onkeydowncapture = ugui.combobox_keydown,
    onkeyup = ugui.combobox_keyup,
    onfocuslostcapture = ugui.combobox_focuslost,
}

---Places a ComboBox.
---
---When preview_change is set, `meta.signal_change == ugui.signal_change_states.ended` may be used to determine when the combobox was closed to confirm the new selection.
---@param control ComboBox The control table.
---@param fn fun()? A callback whose placed controls become children of the combobox.
---@return integer selected_index, Meta meta The new selected index and metadata.
function ugui.combobox(control, fn)
    control = ugui.internal.deep_merge(ugui.combobox_base, control)
    ugui.internal.validate('ComboBox', control)

    local textbox_uid<const> = control.uid + combobox_uids.textbox
    local button_uid<const> = control.uid + combobox_uids.button
    local listbox_uid<const> = control.uid + combobox_uids.listbox
    local label_text_uid<const> = control.uid + combobox_uids.label_text
    local label_icon_uid<const> = control.uid + combobox_uids.label_icon

    local button_size<const> = 30
    ugui.internal.control(control, 'combobox', function()
        local data = ugui.internal.control_data[control.uid]
        local selected_index = combobox_selected_index(data)
        local selected_text = selected_index == nil and '' or control.items[selected_index] or ''
        local icon_size = ugui.internal.resolve_prop(control, 'icon_size')
        local plaintext = ugui.internal.resolve_prop(control, 'plaintext')

        if control.editable then
            local selected_index = combobox_selected_index(data)
            local current_text = (data.search_text or control.items[selected_index]) or ''
            local search_text = ugui.textbox(ugui.internal.deep_merge(control.combobox_textbox_base, {
                uid = textbox_uid,
                w = ugui.pct(1) - ugui.px(button_size),
                h = ugui.pct(1),
                is_enabled = data.ugui_enabled,
                opacity = control.opacity,
                text = current_text,
            }))

            ugui.button(ugui.internal.deep_merge(control.combobox_button_base, {
                uid = button_uid,
                x = ugui.pct(1) - ugui.px(button_size),
                w = ugui.px(button_size),
                h = ugui.pct(1),
                is_enabled = data.ugui_enabled,
                opacity = control.opacity,
                text = data.open and '[icon:arrow_up]' or '[icon:arrow_down]',
                onclick = function(e)
                    if e.button ~= 0 then return end
                    combobox_toggle(control, data)
                    e.handled = true
                end,
            }))

            if not data.closed_this_frame and search_text ~= current_text then
                data.update_filter = true
                data.open = true
                data.search_text = search_text
            end
        else
            ugui.label({
                uid = label_text_uid,
                w = ugui.pct(1) - ugui.px(icon_size),
                h = ugui.pct(1),
                text = selected_text,
                plaintext = plaintext,
                align_x = ugui.alignment.start,
                clip = true,
                wrap = false,
            })
            ugui.label({
                uid = label_icon_uid,
                x = ugui.pct(1) - ugui.px(icon_size),
                w = ugui.px(icon_size),
                h = ugui.pct(1),
                text = data.open and '[icon:arrow_up]' or '[icon:arrow_down]',
                align_x = ugui.alignment.center,
            })
        end

        if fn then
            fn()
        end
    end, combobox_initialize_data)

    local data = ugui.internal.control_data[control.uid]
    local plaintext = ugui.internal.resolve_prop(control, 'plaintext')
    local render_rect = data.render_rect

    if data.open then
        local items_to_show = control.items

        if control.editable then
            if data.update_filter then
                local original_index = combobox_selected_index(data)
                data.update_filter = false
                ---@type RichText[]
                data.filtered_items = {}

                ---@type integer[]
                data.filtered_to_original = {}

                data.selected_index = nil
                for i = 1, #control.items do
                    local item = control.items[i]
                    if item:lower():find(data.search_text:lower(), 1, true) then
                        table.insert(data.filtered_items, item)
                        local filtered_index = #data.filtered_items
                        data.filtered_to_original[filtered_index] = i
                        if original_index == i then
                            data.selected_index = filtered_index
                        end
                    end
                end
                data.selected_index = data.selected_index or (#data.filtered_items > 0 and 1 or nil)
            end

            items_to_show = data.filtered_items or {}
        else
            data.filtered_to_original = nil
        end

        -- FIXME: Reimplement out-of-bounds avoidance for tall/wide listboxes that'd escape window_size

        -- Parent the listbox to the scene root to avoid drawing priority issues
        local listbox = ugui.internal.deep_merge(control.combobox_listbox_base, {
            uid = listbox_uid,
            x = render_rect.x,
            y = render_rect.y + render_rect.height,
            w = render_rect.width,
            items = items_to_show,
            selected_index = data.selected_index,
            plaintext = plaintext,
            opacity = control.opacity,
            is_enabled = data.ugui_enabled,
            z_index = math.maxinteger,
        })
        local keydowncapture = listbox.onkeydowncapture
        listbox.onkeydowncapture = function(e)
            if data.open and e.keycode == Mupen.keycode.SDLK_RETURN then
                data.selected_index = e.current_data.primary
                combobox_close(control, data, false)
                e.handled = true
                return
            end
            if keydowncapture then keydowncapture(e) end
        end
        local focuslostcapture = listbox.onfocuslostcapture
        listbox.onfocuslostcapture = function(e)
            combobox_check_focus(control, data)
            if focuslostcapture then focuslostcapture(e) end
        end
        local mouseup = listbox.onmouseup
        listbox.onmouseup = function(e)
            if mouseup then mouseup(e) end
            if not data.open or e.button ~= 0 or e.target.uid ~= listbox_uid then return end
            local rect = e.current_data.render_rect
            if e.position.x < 0 or e.position.y < 0
                or e.position.x >= rect.width or e.position.y >= rect.height then
                return
            end
            data.selected_index = e.current_data.primary
            combobox_close(control, data, false)
            e.handled = true
        end
        data.popup_control = listbox
        ugui.portal({}, function()
            data.selected_index = ugui.listbox(listbox)
        end)
        data.primary = combobox_selected_index(data)
    else
        data.popup_control = nil
    end

    local yield_primary = (control.preview_change or data.signal_change == ugui.signal_change_states.ended)
    return yield_primary and data.primary or control.selected_index, {signal_change = data.signal_change}
end
