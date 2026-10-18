--
-- Copyright (c) 2026, Mupen64 Organization (https://github.com/mupen64)
--
-- SPDX-License-Identifier: GPL-3.0-or-later
--

---@class CarrouselButton : UguiControl
---@field public items RichText[] The items contained in the carrousel button.
---@field public selected_index integer The index of the currently selected item into the items array.
---A button which cycles through a list of items.
---TODO: Make wraparound optional

local function CarrouselButton(control)
    ugui.internal.validate_many({
        {'table', control.items},
        {'number', control.selected_index},
    })
end
ugui.internal.register_validator('CarrouselButton', CarrouselButton)

local function carrousel_button_get_uids()
    local n = ugui.internal.base_uids_per_control() + 1

    local label_left<const> = n
    n = n + ugui.label_uids()

    local label_text<const> = n
    n = n + ugui.label_uids()

    local label_right<const> = n
    n = n + ugui.label_uids()

    return {total = n, label_left = label_left, label_text = label_text, label_right = label_right}
end
local carrousel_button_uids<const> = carrousel_button_get_uids()


---Gets the number of UID slots reserved by a CarrouselButton.
---@return integer
function ugui.carrousel_button_uids()
    return carrousel_button_uids.total
end

---@param control CarrouselButton
---@param data UguiControlData
function ugui.carrousel_button_logic(control, data)
    if data.event_selected_index_pending then
        data.event_selected_index_pending = nil
    else
        data.selected_index = control.selected_index
    end

    data.selected_index = ugui.internal.clamp(data.selected_index, 1, #control.items)
    data.primary = data.selected_index
    data.signal_change = ugui.internal.process_signal_changes(data.signal_change,
        data.selected_index ~= control.selected_index)
end

---@param e UguiClickEvent
function ugui.carrousel_button_click(e)
    if e.button ~= 0 then return end

    local control = e.current
    ---@cast control CarrouselButton
    local data = e.current_data
    local selected_index = data.selected_index
    if e.position.x > data.render_rect.width / 2 then
        selected_index = selected_index + 1
        if selected_index > #control.items then selected_index = 1 end
    else
        selected_index = selected_index - 1
        if selected_index < 1 then selected_index = #control.items end
    end

    data.selected_index = ugui.internal.clamp(selected_index, 1, #control.items)
    data.primary = data.selected_index
    data.event_selected_index_pending = true
    e.handled = true
end

---Provides custom drawing for CarrouselButton.
---@param control CarrouselButton
---@param data UguiControlData
function ugui.carrousel_button_draw(control, data)
end

---@param e UguiKeyDownEvent
function ugui.carrousel_button_keydown(e)
    local control = e.current
    ---@cast control CarrouselButton
    local delta
    if e.keycode == Mupen.keycode.SDLK_LEFT then
        delta = -1
    elseif e.keycode == Mupen.keycode.SDLK_RIGHT then
        delta = 1
    else
        return
    end

    local data = e.current_data
    data.ugui_secondary_visual_state = ugui.visual_states.active
    data.selected_index = ((data.selected_index - 1 + delta) % #control.items) + 1
    data.primary = data.selected_index
    data.event_selected_index_pending = true
    e.handled = true
end

function ugui.carrousel_button_keyup(e)
    local keys = Mupen.keycode
    if e.keycode == keys.SDLK_LEFT or e.keycode == keys.SDLK_RIGHT then
        e.current_data.ugui_secondary_visual_state = nil
    end
end

ugui.carrousel_button_base = {
    states = ugui.button_base.states,
    px = 2,
    layout = ugui.flex():justify_content('space-between'):align_items('start'),
    draw = ugui.carrousel_button_draw,
    logic = ugui.carrousel_button_logic,
    onclick = ugui.carrousel_button_click,
    onkeydown = ugui.carrousel_button_keydown,
    onkeyup = ugui.carrousel_button_keyup,
}

---Places a CarrouselButton.
---@param control CarrouselButton The control table.
---@param fn fun()? A callback whose placed controls become children of the control.
---@return integer, Meta # The new selected index.
function ugui.carrousel_button(control, fn)
    control = ugui.internal.deep_merge(ugui.carrousel_button_base, control)
    ugui.internal.validate('CarrouselButton', control)

    local label_left_uid<const> = control.uid + carrousel_button_uids.label_left
    local label_text_uid<const> = control.uid + carrousel_button_uids.label_text
    local label_right_uid<const> = control.uid + carrousel_button_uids.label_right

    local result = ugui.internal.control(control, 'carrousel_button', function()
        local icon_size = ugui.internal.resolve_prop(control, 'icon_size')
        local plaintext = ugui.internal.resolve_prop(control, 'plaintext')
        local data = ugui.internal.control_data[control.uid]

        ugui.label({
            uid = label_left_uid,
            layout = ugui.flex():shrink(0),
            w = ugui.px(icon_size),
            h = ugui.pct(1),
            text = '[icon:arrow_left]',
        })

        if fn then
            fn()
        else
            ugui.label({
                uid = label_text_uid,
                layout = ugui.flex():grow(1),
                h = ugui.pct(1),
                text = data.selected_index and control.items[data.selected_index] or '',
                plaintext = plaintext,
                wrap = false,
                clip = true,
            })
        end

        ugui.label({
            uid = label_right_uid,
            layout = ugui.flex():shrink(0),
            w = ugui.px(icon_size),
            h = ugui.pct(1),
            text = '[icon:arrow_right]',
        })
    end)
    ---@cast result ControlReturnValue

    return result.primary, result.meta
end
