if not GamePadX then return end

local GPX = GamePadX
local Mode = {}

GPX.UIMode = Mode

local hiddenActions = {
    UP = "Up",
    DOWN = "Down",
    LEFT = "Left",
    RIGHT = "Right",
    CONFIRM = "Confirm",
    CANCEL = "Cancel",
    OPTIONS = "Options",
    NEXT_WINDOW = "NextWindow",
    PREV_WINDOW = "PrevWindow",
}

local function createBackdrop(frame, borderR, borderG, borderB, borderA)
    frame:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropBorderColor(borderR or 0.96, borderG or 0.8, borderB or 0.22, borderA or 0.95)
end

function Mode:Create()
    if self.owner then
        return
    end

    self.contexts = {}
    self.windowOrder = { "bags", "bank", "quest", "merchant", "trainer", "profession", "auction", "dungeonfinder", "gamemenu", "gameoptions", "videooptions", "keybindings", "nativespellbook", "settings", "spellbook", "menu" }
    self.owner = CreateFrame("Frame", "WoWXUIModeOwner", UIParent, "SecureHandlerStateTemplate")
    -- Release temporary navigation overrides inside the secure environment as
    -- combat starts, before insecure code can change bindings.
    self.owner:SetAttribute("_onstate-combat", [[
        if newstate == "combat" then self:ClearBindings() end
    ]])
    RegisterStateDriver(self.owner, "combat", "[combat] combat; nocombat")
    local combatEvents = CreateFrame("Frame")
    combatEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
    combatEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
    combatEvents:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" and Mode.activeContext then
            Mode.deferredFocus, Mode.deferredContext = Mode.currentFrame, Mode.focusContext
            if Mode.focusRing then Mode.focusRing:Hide() end
            Mode.currentFrame, Mode.focusContext, Mode.index, Mode.activeContext, Mode.returnContext = nil, nil, nil, nil, nil
            Mode:UpdateIndicator()
        elseif event == "PLAYER_REGEN_ENABLED" then
            if Mode.deferredFocus then
                local context = Mode.contexts[Mode.deferredContext]
                if context and context.onBlur then context.onBlur(Mode, Mode.deferredFocus) end
                Mode:HideFocus(Mode.deferredFocus)
                Mode.deferredFocus, Mode.deferredContext = nil, nil
            end
            Mode:ApplyBindings()
        end
    end)
    self.combatEvents = combatEvents
    self.buttons = {}

    local indicator = CreateFrame("Frame", "WoWXUIModeIndicator", UIParent)
    indicator:SetWidth(500)
    indicator:SetHeight(64)
    indicator:SetPoint("TOP", UIParent, "TOP", 0, -28)
    indicator:SetFrameStrata("DIALOG")
    indicator:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    indicator:SetBackdropColor(0.05, 0.07, 0.11, 0.95)
    indicator:SetBackdropBorderColor(0.96, 0.8, 0.22, 0.9)
    indicator:Hide()

    local title = indicator:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", indicator, "TOPLEFT", 14, -12)
    title:SetTextColor(1.0, 0.96, 0.72)

    local detail = indicator:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    detail:SetWidth(470)
    detail:SetJustifyH("LEFT")

    self.indicator = indicator
    self.indicatorTitle = title
    self.indicatorDetail = detail

    for bindingAction, name in pairs(hiddenActions) do
        local button = CreateFrame("Button", "WoWXUIMode" .. name, UIParent)
        button:Hide()
        button:SetScript("OnClick", function()
            if GPX.UIMode then
                GPX.UIMode:HandleAction(bindingAction)
            end
        end)
        self.buttons[bindingAction] = button
    end
end

function Mode:RegisterContext(name, config)
    self:Create()
    self.contexts[name] = config
end

function Mode:IsContextAvailable(name)
    local context = self:GetContext(name)
    if not context then
        return false
    end
    if context.isAvailable then
        return context.isAvailable()
    end
    local items = self:GetContextItems(name)
    return #items > 0
end

function Mode:GetContextLabel(name)
    local context = self:GetContext(name)
    return context and context.label or name
end

function Mode:GetContext(name)
    self:Create()
    return self.contexts[name]
end

function Mode:GetContextItems(name)
    local context = self:GetContext(name)
    if not context then
        return {}
    end

    if context.getItems then
        return context.getItems() or {}
    end
    return context.items or {}
end

function Mode:EnsureFocusRing()
    if self.focusRing then return self.focusRing end
    -- This overlay is anchored only to UIParent coordinates, so it remains
    -- above item chrome without parenting to a protected inventory button.
    local ring = CreateFrame("Frame", "WoWXNavigationSelector", UIParent)
    ring:SetFrameStrata("TOOLTIP")
    ring:SetFrameLevel(200)
    ring:EnableMouse(false)
    ring:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 3 })
    ring:SetBackdropBorderColor(1, 0.84, 0.16, 1)
    local status = ring:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    status:SetPoint("BOTTOM", ring, "TOP", 0, 5)
    status:SetText("Holding item - place with confirm or mouse")
    status:SetTextColor(1, 0.95, 0.45)
    status:Hide()
    ring.status = status
    ring:SetScript("OnUpdate", function(selfRing, elapsed)
        selfRing.elapsed = (selfRing.elapsed or 0) + elapsed
        if selfRing.elapsed < 0.05 then return end
        selfRing.elapsed = 0
        Mode:PositionFocusRing()
    end)
    ring:Hide()
    self.focusRing = ring
    return ring
end

function Mode:PositionFocusRing()
    local ring, frame = self.focusRing, self.currentFrame
    if not ring or not frame then return end
    local context = self:GetContext(self.activeContext)
    if context and context.getFocusFrame then frame = context.getFocusFrame(frame) or frame end
    if frame.IsVisible and not frame:IsVisible() then ring:Hide(); return end
    local left, right = frame:GetLeft(), frame:GetRight()
    local top, bottom = frame:GetTop(), frame:GetBottom()
    if not left or not right or not top or not bottom then return end
    local scale = (frame:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
    ring:ClearAllPoints()
    ring:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * scale - 3, top * scale + 3)
    ring:SetWidth(math.max(1, (right - left) * scale + 6))
    ring:SetHeight(math.max(1, (top - bottom) * scale + 6))
    local holdingItem = (self.activeContext == "bags" or self.activeContext == "bank") and CursorHasItem and CursorHasItem()
    local cursorKind = self.activeContext == "nativespellbook" and GetCursorInfo and GetCursorInfo()
    if holdingItem or cursorKind == "spell" then
        ring.status:SetText(cursorKind == "spell" and "Holding spell - place it on an action bar" or "Holding item - place with confirm or mouse")
        ring.status:Show()
    else
        ring.status:Hide()
    end
end

function Mode:ShowFocus(frame)
    if not frame then return end
    local ring = self:EnsureFocusRing()
    self:PositionFocusRing()
    ring:Show()
    if frame.LockHighlight then frame:LockHighlight() end
end

function Mode:HideFocus(frame)
    if self.focusRing then self.focusRing:Hide() end
    if frame and frame.UnlockHighlight then frame:UnlockHighlight() end
end

function Mode:GetFaceControls(setup)
    local styleId = GPX.GetEffectiveControllerStyleId and GPX:GetEffectiveControllerStyleId(setup) or setup.deviceId
    local labels = GPX:GetCombatSlotLabels(styleId)
    local choices = {
        xbox = { use = "X", options = "Y", cancel = "B" },
        playstation = { use = "Square", options = "Triangle", cancel = "Circle" },
        switch = { use = "Y", options = "X", cancel = "A" },
    }
    local selected = choices[styleId] or {}
    local found = { useLabel = selected.use or "Use", optionsLabel = selected.options or "Options", cancelLabel = selected.cancel or "Back" }
    for i = 1, GPX:GetConfiguredActionButtonCount(setup) do
        local label, key = labels[i], GPX:GetSetupActionKey(setup, i)
        for _, role in ipairs({ "use", "options", "cancel" }) do
            if label and label == selected[role] and key then found[role] = key end
        end
    end
    if not selected.use then found.use = GPX:GetSetupActionKey(setup, 1) end
    if not selected.options then found.options = GPX:GetSetupActionKey(setup, 2) end
    if not selected.cancel then found.cancel = GPX:GetSetupActionKey(setup, 3) end
    return found
end

function Mode:GetNavigationKeys()
    local profile = GPX:GetProfile()
    local setup = profile and profile.setup or nil
    if not setup then
        return {}
    end

    local slotLabels = GPX:GetCombatSlotLabels(setup.deviceId)
    local actionCount = GPX:GetConfiguredActionButtonCount(setup)
    local nav = {
        up = (setup.movement and setup.movement.forward) or "W",
        right = (setup.movement and setup.movement.right) or "D",
        down = (setup.movement and setup.movement.back) or "S",
        left = (setup.movement and setup.movement.left) or "A",
        confirm = setup.jumpKey,
        cancel = setup.menuKey or GPX:GetSetupActionKey(setup, 1) or "ESCAPE",

    }

    if GPX:IsControllerEnabled() then
        local face = self:GetFaceControls(setup)
        nav.use, nav.options, nav.cancelFace = face.use, face.options, face.cancel
        nav.face = face
    end

    for slotIndex = 1, actionCount do
        local label = slotLabels[slotIndex]
        local key = GPX:GetSetupActionKey(setup, slotIndex)
        if label == "D-Up" then
            nav.up = key
        elseif label == "D-Right" then
            nav.right = key
        elseif label == "D-Down" then
            nav.down = key
        elseif label == "D-Left" then
            nav.left = key
        end
    end

    local modifiers = GPX.GetEffectiveModifierKeys and GPX:GetEffectiveModifierKeys(setup) or setup.modifiers
    local modifier = modifiers and modifiers[1]
    if modifier and nav.left and nav.right then
        nav.prevWindow = modifier .. "-" .. nav.left
        nav.nextWindow = modifier .. "-" .. nav.right
    end
    return nav
end

function Mode:ApplyBindings()
    self:Create()
    if InCombatLockdown and InCombatLockdown() then return end
    ClearOverrideBindings(self.owner)

    if not self.activeContext then
        return
    end

    local nav = self:GetNavigationKeys()
    local context = self:GetContext(self.activeContext)
    local direct = context and context.directConfirm
    if direct and context.isDirectConfirm then direct = context.isDirectConfirm(self.currentFrame) end
    local confirmClick = context and context.getConfirmClick and context.getConfirmClick(self.currentFrame) or "LeftButton"
    local target = self.currentFrame and self.currentFrame.GetName and self.currentFrame:GetName()
    local secondary = direct and context.inventory and nav.use or nil
    local directions = context and context.directionTargets or {}
    -- In addition to the setup's confirm key, honor real, currently active
    -- Jump bindings (for example SPACE from AntiMicroX). Do not steal keys
    -- that another override currently maps to a different action.
    local jumpKeys = GetBindingKey and GetBindingAction and { GetBindingKey("JUMP") } or {}
    local bindingMap = {
        { key = nav.up, action = "UP", target = directions.UP },
        { key = nav.down, action = "DOWN", target = directions.DOWN },
        { key = nav.left, action = "LEFT", target = directions.LEFT },
        { key = nav.right, action = "RIGHT", target = directions.RIGHT },
        { key = nav.confirm, action = "CONFIRM", target = direct and target or nil, click = confirmClick, skip = direct and not target },
        { key = secondary, target = target, click = "RightButton", skip = not target },
        { key = context and context.onOptions and nav.options, action = "OPTIONS" },
        { key = nav.cancelFace, action = "CANCEL" },
        { key = nav.cancel, action = "CANCEL" },
        { key = context and context.allowWindowSwitch ~= false and nav.nextWindow, action = "NEXT_WINDOW" },
        { key = context and context.allowWindowSwitch ~= false and nav.prevWindow, action = "PREV_WINDOW" },
        { key = "ESCAPE", action = "CANCEL" },
    }

    for index = #jumpKeys, 1, -1 do
        local key = jumpKeys[index]
        if GetBindingAction(key, true) == "JUMP" then
            table.insert(bindingMap, 6, { key = key, action = "CONFIRM", target = direct and target or nil,
                click = confirmClick, skip = direct and not target })
        end
    end
    local seen = {}
    for _, entry in ipairs(bindingMap) do
        if not entry.skip and entry.key and entry.key ~= "" and not seen[entry.key] then
            seen[entry.key] = true
            local name = entry.target or (entry.action and "WoWXUIMode" .. hiddenActions[entry.action])
            if name then SetOverrideBindingClick(self.owner, true, entry.key, name, entry.click) end
        end
    end
end

function Mode:UpdateIndicator()
    if not self.indicator then
        return
    end

    -- Settings already identifies the surface; this indicator covers its title.
    if not self.activeContext or self.activeContext == "settings" then
        self.indicator:Hide()
        return
    end

    local context = self:GetContext(self.activeContext)
    local nav = self:GetNavigationKeys()
    local detail
    local hasNav = nav.up or nav.down or nav.left or nav.right
    if hasNav then
        detail = string.format("Navigate: %s/%s/%s/%s", nav.up or "--", nav.right or "--", nav.down or "--", nav.left or "--")
        if nav.confirm then
            detail = detail .. "   Confirm: " .. nav.confirm
        end
        detail = detail .. "   Cancel: " .. (nav.cancel or "ESCAPE")

    else
        detail = ""
    end

    if context and context.getIndicatorText then
        detail = context.getIndicatorText(self, detail) or detail
    end

    if context and context.allowWindowSwitch ~= false and nav.prevWindow and nav.nextWindow then
        detail = detail .. string.format("   Window: %s / %s", nav.prevWindow, nav.nextWindow)
    end
    self.indicatorTitle:SetText("WoWX - " .. self:GetContextLabel(self.activeContext))
    self.indicatorDetail:SetText(detail)
    self.indicator:Show()
end

function Mode:Exit()
    if InCombatLockdown and InCombatLockdown() then
        self.deferredFocus = self.currentFrame or self.deferredFocus
        if self.focusRing then self.focusRing:Hide() end
        self.deferredContext = self.focusContext or self.deferredContext
        self.currentFrame, self.focusContext, self.index, self.activeContext, self.returnContext = nil, nil, nil, nil, nil
        self:UpdateIndicator()
        return
    end
    if self.currentFrame then
        local context = self.contexts[self.focusContext]
        if context and context.onBlur then context.onBlur(self, self.currentFrame) end
        self:HideFocus(self.currentFrame)
    end
    self.currentFrame, self.focusContext = nil, nil
    self.activeContext = nil
    self.index = nil
    self.returnContext = nil
    self:ApplyBindings()
    self:UpdateIndicator()
end

function Mode:FindFirstVisibleIndex(items)
    for index, frame in ipairs(items) do
        if frame and frame:IsShown() then
            return index
        end
    end
    return nil
end

function Mode:SetFocus(index)
    local items = self:GetContextItems(self.activeContext)
    local frame = items[index]
    if not frame or not frame:IsShown() then
        index = self:FindFirstVisibleIndex(items)
        frame = index and items[index] or nil
    end

    if self.currentFrame == frame then
        self.index = index
        return
    end

    if self.currentFrame then
        local previous = self.contexts[self.focusContext]
        if previous and previous.onBlur then previous.onBlur(self, self.currentFrame) end
        self:HideFocus(self.currentFrame)
    end

    self.currentFrame = frame
    self.focusContext = self.activeContext
    self.index = index
    if self.currentFrame then
        self:ShowFocus(self.currentFrame)
        local context = self:GetContext(self.activeContext)
        if context and context.onFocus then
            context.onFocus(self, self.currentFrame)
        end
    end
    local context = self:GetContext(self.activeContext)
    if context and context.directConfirm then self:ApplyBindings() end
    self:UpdateIndicator()
end

function Mode:Enter(contextName, opts)
    if InCombatLockdown and InCombatLockdown() then return end
    local context = self:GetContext(contextName)
    if not context then
        return
    end
    if not self:IsContextAvailable(contextName) then
        return
    end
    -- Suppress interaction until navigation owns the context; binding-change
    -- events must not recreate it while its override is being cleared.
    local interaction = GPX.InteractPrompt
    if interaction and interaction.Clear then interaction.suspended = true; interaction:Clear() end
    self.activeContext = contextName
    if interaction then interaction.suspended = nil end
    self.returnContext = opts and opts.returnContext or nil
    self:SetFocus((opts and opts.index) or self:FindFirstVisibleIndex(self:GetContextItems(contextName)))
    self:ApplyBindings()
    self:UpdateIndicator()
end

function Mode:SwitchWindow(direction)
    if not self.activeContext then
        return
    end

    local currentIndex = 1
    for index, name in ipairs(self.windowOrder) do
        if name == self.activeContext then
            currentIndex = index
            break
        end
    end

    local attempts = #self.windowOrder
    local index = currentIndex
    while attempts > 0 do
        index = index + direction
        if index < 1 then
            index = #self.windowOrder
        elseif index > #self.windowOrder then
            index = 1
        end

        local name = self.windowOrder[index]
        if name ~= self.activeContext and self:IsContextAvailable(name) then
            self:Enter(name)
            return
        end
        attempts = attempts - 1
    end
end

function Mode:GetStep(columns, action)
    if action == "LEFT" then return -1 end
    if action == "RIGHT" then return 1 end
    if action == "UP" then return -(columns or 1) end
    if action == "DOWN" then return (columns or 1) end
    return 0
end

function Mode:Move(action)
    local context = self:GetContext(self.activeContext)
    if not context then
        return
    end

    local items = self:GetContextItems(self.activeContext)
    if #items == 0 then
        return
    end

    if context.findNext then
        local nextIndex = context.findNext(self, items, action)
        if nextIndex then self:SetFocus(nextIndex) end
        return
    end
    local step = self:GetStep(context.columns, action)
    if step == 0 then
        return
    end

    local index = self.index or self:FindFirstVisibleIndex(items) or 1
    local attempts = #items
    local candidate = index

    while attempts > 0 do
        candidate = candidate + step
        if candidate < 1 then
            candidate = #items
        elseif candidate > #items then
            candidate = 1
        end

        local frame = items[candidate]
        if frame and frame:IsShown() then
            self:SetFocus(candidate)
            return
        end
        attempts = attempts - 1
    end
end

function Mode:Confirm()
    local context = self:GetContext(self.activeContext)
    if context and context.onConfirm then return context.onConfirm(self, self.currentFrame) end
    if self.currentFrame and self.currentFrame.Click then
        self.currentFrame:Click("LeftButton")
    end
end

function Mode:Cancel()
    local context = self:GetContext(self.activeContext)
    if context and context.onCancel then
        context.onCancel(self)
    else
        self:Exit()
    end
end

function Mode:HandleAction(action)
    if not self.activeContext then
        return
    end

    if action == "CONFIRM" then
        self:Confirm()
    elseif action == "CANCEL" then
        self:Cancel()
    elseif action == "OPTIONS" then
        local context = self:GetContext(self.activeContext)
        if context and context.onOptions then context.onOptions(self) end
    elseif action == "NEXT_WINDOW" then
        self:SwitchWindow(1)
    elseif action == "PREV_WINDOW" then
        self:SwitchWindow(-1)
    else
        self:Move(action)
    end
end
