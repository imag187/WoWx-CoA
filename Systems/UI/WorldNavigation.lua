if not GamePadX or not GamePadX.UIMode or not GamePadX.ActionButtons then return end

local GPX, Mode, Bags = GamePadX, GamePadX.UIMode, GamePadX.ActionButtons
local WorldNav = {}
GPX.WorldNavigation = WorldNav

local function usable()
    return GPX.db and GPX.db.enabled and GPX:IsControllerEnabled()
        and not (InCombatLockdown and InCombatLockdown())
end

local function visible(frame)
    return frame and frame.IsShown and frame:IsShown()
        and (not frame.IsVisible or frame:IsVisible())
        and (not frame.IsEnabled or frame:IsEnabled())
end

local function questItems()
    local items = {}
    local function add(frame)
        if visible(frame) and frame.GetName and frame:GetName() then items[#items + 1] = frame end
    end
    if visible(_G.GossipFrame) then
        for i = 1, (NUMGOSSIPBUTTONS or 32) do add(_G["GossipTitleButton" .. i]) end
        add(_G.GossipFrameGreetingGoodbyeButton)
    elseif visible(_G.QuestFrame) then
        if visible(_G.QuestFrameGreetingPanel) then
            for i = 1, (MAX_NUM_QUESTS or 32) do add(_G["QuestTitleButton" .. i]) end
            add(_G.QuestFrameGreetingGoodbyeButton)
        end
        if visible(_G.QuestFrameRewardPanel) then
            for i = 1, (MAX_NUM_ITEMS or 10) do
                local item = _G["QuestInfoItem" .. i]
                if item and item.type == "choice" then add(item) end
            end
        end
        for _, name in ipairs({"QuestFrameAcceptButton", "QuestFrameCompleteButton",
            "QuestFrameCompleteQuestButton", "QuestFrameDeclineButton", "QuestFrameCancelButton",
            "QuestFrameGoodbyeButton"}) do add(_G[name]) end
    end
    return items
end

local function inventoryItems(kind)
    local all = kind == "bank" and Bags.bankItemButtons or Bags.itemButtons
    local items = {}
    for _, button in ipairs(all or {}) do if button:IsShown() then items[#items + 1] = button end end
    return items
end

local function inventoryFrame(kind)
    return kind == "bank" and Bags.bankWindow or Bags.bagWindow
end

local function scrollToItem(kind, index)
    local frame = inventoryFrame(kind)
    local grid = frame and frame._wowxGrid
    if not grid or not index then return end
    local top = 6 + math.floor((index - 1) / 8) * 45
    local bottom = top + 42
    local scroll = grid:GetVerticalScroll() or 0
    local height = grid._visibleHeight or 0
    local maximum = math.max(0, (grid._contentHeight or 0) - height)
    if top < scroll then scroll = top
    elseif bottom > scroll + height then scroll = bottom - height end
    grid:SetVerticalScroll(math.max(0, math.min(maximum, scroll)))
end

local function focusTooltip(frame)
    if frame and frame.GetScript then
        local enter = frame:GetScript("OnEnter")
        if enter then enter(frame) end
    end
end
local function clearTooltip(frame)
    if frame and frame.GetScript then
        local leave = frame:GetScript("OnLeave")
        if leave then leave(frame) end
    end
end

for _, kind in ipairs({"bags", "bank"}) do
    local contextKind = kind
    Mode:RegisterContext(contextKind, {
        label = contextKind == "bags" and "Bags" or "Bank",
        columns = 8, directConfirm = true, inventory = true,
        isAvailable = function() return usable() and visible(inventoryFrame(contextKind)) and #inventoryItems(contextKind) > 0 end,
        getItems = function() return inventoryItems(contextKind) end,
        onFocus = function(navigator, button) scrollToItem(contextKind, navigator.index); focusTooltip(button) end,
        onBlur = function(_, button) clearTooltip(button) end,
        onOptions = function(navigator) WorldNav:OpenItemOptions(navigator, contextKind) end,
        onCancel = function(navigator)
            if contextKind == "bank" then
                Bags:ToggleBankWindow(false)
                if CloseBankFrame then CloseBankFrame() end
            else
                Bags:ToggleBagWindow()
            end
            if navigator.activeContext == contextKind then navigator:Exit() end
        end,
        getIndicatorText = function(navigator)
            local profile = GPX:GetProfile()
            local setup = profile and profile.setup
            local face = setup and navigator:GetFaceControls(setup) or {}
            local confirm = setup and GPX:GetConfirmLabel(setup.deviceId) or "Confirm"
            local first = CursorHasItem and CursorHasItem() and "Place held item" or "Pick up / place"
            return confirm .. ": " .. first .. "   " .. (face.useLabel or "Use") .. ": Use   "
                .. (face.optionsLabel or "Options") .. ": Options   " .. (face.cancelLabel or "Back") .. ": Close"
        end,
    })
end

local function returnInventory()
    if WorldNav.optionsFrame then WorldNav.optionsFrame:Hide() end
    local kind, index = WorldNav.returnKind, WorldNav.returnIndex
    if kind and Mode:IsContextAvailable(kind) then
        Mode:Enter(kind, { index = index })
    else
        Mode:Exit()
    end
end

function WorldNav:EnsureItemOptions()
    if self.optionsFrame then return self.optionsFrame end
    local panel = CreateFrame("Frame", "WoWXItemOptions", UIParent)
    panel:SetWidth(240); panel:SetHeight(132)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    panel:SetFrameStrata("DIALOG")
    panel:EnableMouse(true)
    panel:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    panel:SetBackdropColor(0.05, 0.07, 0.11, 0.98)
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", panel, "TOP", 0, -14); title:SetText("Item Options")
    local split = CreateFrame("Button", "WoWXItemOptionsSplit", panel, "UIPanelButtonTemplate")
    split:SetWidth(190); split:SetHeight(26); split:SetPoint("TOP", panel, "TOP", 0, -39); split:SetText("Split Stack")
    split:SetScript("OnClick", function() WorldNav:OpenStackSplit() end)
    local back = CreateFrame("Button", "WoWXItemOptionsBack", panel, "UIPanelButtonTemplate")
    back:SetWidth(190); back:SetHeight(26); back:SetPoint("TOP", split, "BOTTOM", 0, -8); back:SetText("Back")
    back:SetScript("OnClick", returnInventory)
    panel.buttons = { split, back }
    panel:Hide()
    self.optionsFrame = panel
    return panel
end

function WorldNav:OpenItemOptions(navigator, kind)
    if not usable() or not navigator.currentFrame then return end
    self.returnKind, self.returnIndex, self.selectedItem = kind, navigator.index, navigator.currentFrame
    local panel = self:EnsureItemOptions()
    panel:Show()
    Mode:Enter("itemoptions")
end

function WorldNav:OpenStackSplit()
    if not usable() then return end
    local button = self.selectedItem
    local parent = button and button.GetParent and button:GetParent()
    local bag, slot = parent and parent.GetID and parent:GetID(), button and button.GetID and button:GetID()
    if CursorHasItem and CursorHasItem() then GPX:Print("Place the held item before splitting a stack."); return end
    if not bag or not slot or not GetContainerItemInfo then GPX:Print("Select an item stack first."); return end
    local texture, count, locked = GetContainerItemInfo(bag, slot)
    if not texture or not count or count < 2 or locked then GPX:Print("Select an unlocked stack of at least two items."); return end
    if not OpenStackSplitFrame or not SplitContainerItem or not StackSplitFrame
        or not StackSplitOkayButton or not StackSplitLeftButton or not StackSplitRightButton then
        GPX:Print("Stack splitting is unavailable on this client."); return
    end
    -- This is the same owner callback used by the 3.3.5 container template.
    button.SplitStack = function(owner, amount)
        SplitContainerItem(owner:GetParent():GetID(), owner:GetID(), amount)
    end
    if not self.splitHooked then
        StackSplitFrame:HookScript("OnHide", function(splitFrame)
            if not WorldNav.splitOpen then return end
            WorldNav.splitOpen = nil
            if splitFrame.EnableKeyboard then splitFrame:EnableKeyboard(WorldNav.splitKeyboardWasEnabled) end
            WorldNav.splitKeyboardWasEnabled = nil
            WorldNav:ScheduleSplitReturn()
        end)
        self.splitHooked = true
    end
    self.optionsFrame:Hide()
    OpenStackSplitFrame(count, button, "BOTTOMRIGHT", "TOPRIGHT")
    if not StackSplitFrame:IsShown() then returnInventory(); return end
    self.splitKeyboardWasEnabled = true
    if StackSplitFrame.IsKeyboardEnabled then self.splitKeyboardWasEnabled = StackSplitFrame:IsKeyboardEnabled() end
    self.splitOpen = true
    -- The client's split dialog otherwise consumes numeric D-pad keys as text.
    if StackSplitFrame.EnableKeyboard then StackSplitFrame:EnableKeyboard(false) end
    Mode:Enter("splitstack")
end

function WorldNav:ScheduleSplitReturn()
    if not self.splitReturnTimer then
        local timer = CreateFrame("Frame")
        timer:SetScript("OnUpdate", function(selfTimer)
            selfTimer:Hide()
            if Mode.activeContext == "splitstack" and usable() then returnInventory() end
        end)
        self.splitReturnTimer = timer
    end
    self.splitReturnTimer:Show()
end

Mode:RegisterContext("itemoptions", {
    allowWindowSwitch = false,
    label = "Item Options", columns = 1,
    isAvailable = function() return usable() and WorldNav.optionsFrame and WorldNav.optionsFrame:IsShown() end,
    getItems = function() return WorldNav.optionsFrame and WorldNav.optionsFrame.buttons or {} end,
    onCancel = returnInventory,
    getIndicatorText = function() return "Choose an option or cancel to return to the item." end,
})

Mode:RegisterContext("splitstack", {
    allowWindowSwitch = false,
    label = "Split Stack", directConfirm = true,
    directionTargets = { LEFT = "StackSplitLeftButton", DOWN = "StackSplitLeftButton",
        RIGHT = "StackSplitRightButton", UP = "StackSplitRightButton" },
    isAvailable = function() return usable() and StackSplitFrame and StackSplitFrame:IsShown() and StackSplitOkayButton end,
    getItems = function() return StackSplitOkayButton and { StackSplitOkayButton } or {} end,
    onCancel = function()
        if StackSplitFrameCancel_Click then StackSplitFrameCancel_Click()
        elseif StackSplitFrame then StackSplitFrame:Hide() end
    end,
    getIndicatorText = function() return "D-pad: change amount    Confirm: split    Cancel: return" end,
})

Mode:RegisterContext("quest", {
    label = "Conversation", columns = 1, directConfirm = true,
    isAvailable = function() return usable() and #questItems() > 0 end,
    getItems = questItems,
    onFocus = function(_, frame)
        -- Reward choices and long NPC lists can extend beyond their scroll viewport.
        for _, name in ipairs({"GossipGreetingScrollFrame", "QuestGreetingScrollFrame",
            "QuestDetailScrollFrame", "QuestProgressScrollFrame", "QuestRewardScrollFrame"}) do
            local scroll = _G[name]
            if scroll and scroll.IsVisible and scroll:IsVisible() and scroll.GetTop and frame.GetTop then
                local top, bottom, viewTop, viewBottom = frame:GetTop(), frame:GetBottom(), scroll:GetTop(), scroll:GetBottom()
                if top and bottom and viewTop and viewBottom then
                    local offset, maximum = scroll:GetVerticalScroll() or 0, scroll:GetVerticalScrollRange() or 0
                    if top > viewTop then offset = offset - (top - viewTop) - 8
                    elseif bottom < viewBottom then offset = offset + (viewBottom - bottom) + 8 end
                    scroll:SetVerticalScroll(math.max(0, math.min(maximum, offset)))
                end
                break
            end
        end
    end,
    onCancel = function(navigator)
        if visible(_G.GossipFrame) and CloseGossip then CloseGossip()
        elseif visible(_G.QuestFrame) and CloseQuest then CloseQuest() end
        if navigator.activeContext == "quest" then navigator:Exit() end
    end,
})

-- Inventory frames are created lazily, including merchant/mail/bank routes.
function WorldNav:AttachInventory(frame, kind)
    if not frame or frame._wowxNavigationAttached or (InCombatLockdown and InCombatLockdown()) then return end
    frame._wowxNavigationAttached = true
    frame:HookScript("OnShow", function()
        if usable() and Mode:IsContextAvailable(kind) then Mode:Enter(kind) end
    end)
    frame:HookScript("OnHide", function()
        if Mode.activeContext == kind then
            Mode:Exit()
        elseif WorldNav.returnKind == kind and (Mode.activeContext == "itemoptions" or Mode.activeContext == "splitstack") then
            if WorldNav.optionsFrame then WorldNav.optionsFrame:Hide() end
            if WorldNav.splitOpen and StackSplitFrame then StackSplitFrame:Hide() end
            Mode:Exit()
        end
    end)
end
hooksecurefunc(Bags, "EnsureBagWindow", function() WorldNav:AttachInventory(Bags.bagWindow, "bags") end)
hooksecurefunc(Bags, "EnsureBankWindow", function() WorldNav:AttachInventory(Bags.bankWindow, "bank") end)
WorldNav:AttachInventory(Bags.bagWindow, "bags")
WorldNav:AttachInventory(Bags.bankWindow, "bank")

-- Reconcile after Blizzard's event handlers finish constructing dialog buttons.
local events = CreateFrame("Frame")
for _, event in ipairs({"GOSSIP_SHOW", "GOSSIP_CLOSED", "QUEST_GREETING", "QUEST_DETAIL",
    "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED", "QUEST_ITEM_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_DISABLED" then
        if WorldNav.optionsFrame then WorldNav.optionsFrame:Hide() end
        if WorldNav.splitOpen and StackSplitFrame then StackSplitFrame:Hide() end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        WorldNav:AttachInventory(Bags.bagWindow, "bags")
        WorldNav:AttachInventory(Bags.bankWindow, "bank")
        return
    end
    self.remaining = 1.5; self.elapsed = 0; self.autoEntered = false; self:Show()
end)
events:SetScript("OnUpdate", function(self, elapsed)
    self.remaining = (self.remaining or 0) - elapsed
    self.elapsed = (self.elapsed or 0) + elapsed
    if self.elapsed < 0.1 then return end
    self.elapsed = 0
    if not usable() then self:Hide(); return end
    local items = questItems()
    if #items > 0 then
        if Mode.activeContext ~= "quest" and not self.autoEntered then
            Mode:Enter("quest")
            self.autoEntered = true
        elseif Mode.activeContext == "quest" then
            local found = false
            for _, item in ipairs(items) do if item == Mode.currentFrame then found = true; break end end
            if not found then Mode:SetFocus(1) end
        end
    elseif Mode.activeContext == "quest" then
        Mode:Exit()
        for _, kind in ipairs({"bank", "bags"}) do
            if Mode:IsContextAvailable(kind) then Mode:Enter(kind); break end
        end
    end
    if self.remaining <= 0 then self:Hide() end
end)
events:Hide()

-- Bag updates can filter or remove the selected slot while the window is open.
local inventoryEvents = CreateFrame("Frame")
for _, event in ipairs({"BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "CURSOR_UPDATE"}) do inventoryEvents:RegisterEvent(event) end
inventoryEvents:SetScript("OnEvent", function(self) self:Show() end)
inventoryEvents:SetScript("OnUpdate", function(self)
    self:Hide()
    if usable() and (Mode.activeContext == "bags" or Mode.activeContext == "bank") then
        Mode:SetFocus(Mode.index)
        Mode:PositionFocusRing()
        Mode:UpdateIndicator()
    end
end)
inventoryEvents:Hide()
