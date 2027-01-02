if not GamePadX or not GamePadX.UIMode then return end
local GPX, Mode = GamePadX, GamePadX.UIMode
local specs = {
    {"merchant", "Merchant", "MerchantFrame"},
    {"trainer", "Trainer", "ClassTrainerFrame"},
    {"profession", "Profession", "TradeSkillFrame"},
    {"auction", "Auction House", "AuctionFrame"},
    {"gamemenu", "Game Menu", "GameMenuFrame"},
    {"gameoptions", "Interface Options", "InterfaceOptionsFrame"},
    {"videooptions", "Video Options", "VideoOptionsFrame"},
    {"keybindings", "Key Bindings", "KeyBindingFrame"},
    {"nativespellbook", "Spellbook", "SpellBookFrame"},
    {"dungeonfinder", "Dungeon Finder", "LFDParentFrame"},
    {"dungeonready", "Dungeon Ready", "LFDDungeonReadyPopup"},
    {"dungeonrole", "Dungeon Roles", "LFDRoleCheckPopup"},
    {"dropdown", "Choose an Option", "DropDownList1"},
}
local function usable()
    return GPX.db and GPX.db.enabled and GPX:IsControllerEnabled()
        and not (InCombatLockdown and InCombatLockdown())
end
local function visible(f) return f and f.IsVisible and f:IsVisible() end
local merchantControls = {
    MerchantPrevPageButton=true, MerchantNextPageButton=true,
    MerchantFrameTab1=true, MerchantFrameTab2=true, MerchantFrameCloseButton=true,
    MerchantRepairItemButton=true, MerchantRepairAllButton=true,
    MerchantGuildBankRepairButton=true, MerchantBuyBackItemItemButton=true,
}
local function merchantItem(name)
    return name and name:match("^MerchantItem%d+ItemButton$") ~= nil
end
local function spellItem(frame)
    local name = frame and frame.GetName and frame:GetName()
    return name and name:match("^SpellButton%d+$") ~= nil
end
local function merchantAllowed(name)
    return merchantItem(name) or merchantControls[name] == true
end
local modal = {dungeonready=true, dungeonrole=true, dropdown=true}
local function allowed(id, name)
    if id == "merchant" then return merchantAllowed(name) end
    if id == "dungeonready" then return name == "LFDDungeonReadyDialogEnterDungeonButton" or name == "LFDDungeonReadyDialogLeaveQueueButton" end
    if id == "dungeonrole" then return name:match("^LFDRoleCheckPopupRoleButton") or name == "LFDRoleCheckPopupAcceptButton" or name == "LFDRoleCheckPopupDeclineButton" end
    if id == "dropdown" then return name:match("^DropDownList1Button%d+$") end
    return true
end
local function collect(root, id)
    local result, seen = {}, {}
    local function walk(frame, depth)
        if not frame or seen[frame] or depth > 16 or not visible(frame) then return end
        seen[frame] = true
        local kind = frame.GetObjectType and frame:GetObjectType()
        local name = frame.GetName and frame:GetName()
        local enabled = not frame.IsEnabled or frame:IsEnabled()
        if (kind == "Button" or kind == "CheckButton") and name and _G[name] == frame
            and enabled and enabled ~= 0 and frame.GetCenter
            and allowed(id, name) then
            local x,y = frame:GetCenter()
            if x and y then result[#result + 1] = frame end
        end
        if frame.GetChildren then
            for _, child in ipairs({frame:GetChildren()}) do walk(child, depth + 1) end
        end
    end
    walk(root, 0)
    table.sort(result, function(a,b)
        local ax,ay = a:GetCenter(); local bx,by = b:GetCenter()
        if math.floor(ay / 6) ~= math.floor(by / 6) then return ay > by end
        return ax < bx
    end)
    return result
end
local function nearest(mode, items, direction)
    local current = mode.currentFrame
    local x,y
    if current then x,y = current:GetCenter() end
    if not x or not y then return #items > 0 and 1 or nil end
    local best, score
    for i, frame in ipairs(items) do
        if frame ~= current then
            local fx,fy = frame:GetCenter()
            if fx and fy then
                local dx,dy = fx-x,fy-y
                local primary = direction == "UP" and dy or direction == "DOWN" and -dy
                    or direction == "LEFT" and -dx or direction == "RIGHT" and dx or 0
                local cross = (direction == "UP" or direction == "DOWN") and math.abs(dx) or math.abs(dy)
                if primary > 2 then
                    local candidate = primary + cross * 2
                    if not score or candidate < score then best, score = i, candidate end
                end
            end
        end
    end
    return best
end
for _, spec in ipairs(specs) do
    local id, title, rootName = spec[1], spec[2], spec[3]
    Mode:RegisterContext(id, {
        label=title, directConfirm=true, findNext=nearest, allowWindowSwitch=not modal[id],
        getFocusFrame=id == "merchant" and function(frame)
            local name = frame and frame.GetName and frame:GetName()
            if merchantItem(name) and frame.GetParent then
                local parent = frame:GetParent()
                local parentName = parent and parent.GetName and parent:GetName()
                if parentName and parentName:match("^MerchantItem%d+$") then return parent end
            end
            return frame
        end or nil,
        isDirectConfirm=function(frame) return id ~= "nativespellbook" or not spellItem(frame) end,
        getConfirmClick=function(frame)
            local name = frame and frame.GetName and frame:GetName()
            return id == "merchant" and merchantItem(name) and "RightButton" or "LeftButton"
        end,
        onFocus=function(_, frame)
            -- Native hover handlers show the spell/item tooltip even though the
            -- physical mouse is elsewhere. Keep their own tooltip logic.
            local enter = frame.GetScript and frame:GetScript("OnEnter")
            if enter then pcall(enter, frame) end
        end,
        onBlur=function(_, frame)
            local leave = frame.GetScript and frame:GetScript("OnLeave")
            if leave then pcall(leave, frame) end
        end,
        onConfirm=id == "nativespellbook" and function(_, frame)
            frame = frame or Mode.currentFrame
            local name = frame and frame.GetName and frame:GetName()
            if not name or not name:match("^SpellButton%d+$") or not SpellBook_GetSpellID or not PickupSpell then return end
            if CursorHasItem and CursorHasItem() then return end
            if GetCursorInfo and GetCursorInfo() then return end
            local spell = SpellBook_GetSpellID(frame:GetID())
            local book = SpellBookFrame and SpellBookFrame.bookType or BOOKTYPE_SPELL or "spell"
            if spell and not (IsPassiveSpell and IsPassiveSpell(spell, book)) then PickupSpell(spell, book) end
        end or nil,
        getIndicatorText=id == "nativespellbook" and function()
            local nav = Mode:GetNavigationKeys()
            return "D-pad: Navigate   " .. tostring(nav.confirm or "Confirm") .. ": Pick up spell / select   "
                .. tostring(nav.face and nav.face.cancelLabel or "Back") .. ": Back"
        end or nil,
        isAvailable=function() return usable() and visible(_G[rootName]) and #collect(_G[rootName], id) > 0 end,
        getItems=function() return collect(_G[rootName], id) end,
        onCancel=function(navigator)
            if modal[id] then
                -- Never silently decline a queue or dismiss a menu on B.
                if id == "dropdown" then
                    if CloseDropDownMenus then CloseDropDownMenus() end
                    if navigator.activeContext == id then navigator:Exit() end
                else
                    local decline = id == "dungeonready" and "LFDDungeonReadyDialogLeaveQueueButton" or "LFDRoleCheckPopupDeclineButton"
                    for index, button in ipairs(collect(_G[rootName], id)) do
                        if button.GetName and button:GetName() == decline then navigator:SetFocus(index); break end
                    end
                end
                return
            end
            local root = _G[rootName]
            if root and HideUIPanel then HideUIPanel(root) elseif root then root:Hide() end
            if navigator.activeContext == id then navigator:Exit() end
        end,
    })
end
-- Roots may be created by load-on-demand Blizzard addons. Reconcile only
-- after their event handlers have updated the children and current tab.
local watcher = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_ENTERING_WORLD", "ADDON_LOADED", "MERCHANT_SHOW", "TRAINER_SHOW",
    "TRADE_SKILL_SHOW", "AUCTION_HOUSE_SHOW", "PLAYER_REGEN_ENABLED", "LFG_PROPOSAL_UPDATE", "LFG_PROPOSAL_SUCCEEDED", "LFG_PROPOSAL_FAILED", "LFG_ROLE_CHECK_HIDE"}) do watcher:RegisterEvent(event) end
local function attach()
    for _, spec in ipairs(specs) do
        local root = _G[spec[3]]
        if root and not root._wowxNativeNavigation and root.HookScript then
            local id = spec[1]
            root._wowxNativeNavigation = true
            root:HookScript("OnShow", function() watcher.pending = id; watcher:Show() end)
            root:HookScript("OnHide", function()
                if Mode.activeContext == id and usable() then
                    local previous = watcher.previous and watcher.previous[id]
                    if modal[id] and previous and Mode:IsContextAvailable(previous) then Mode:Enter(previous)
                    else Mode:SwitchWindow(1) end
                    if Mode.activeContext == id then Mode:Exit() end
                end
            end)
        end
    end
end
local eventContext = {MERCHANT_SHOW="merchant", TRAINER_SHOW="trainer", TRADE_SKILL_SHOW="profession", AUCTION_HOUSE_SHOW="auction"}
watcher:SetScript("OnEvent", function(self, event)
    attach()
    self.pending = eventContext[event] or self.pending
    self:Show()
end)
watcher:SetScript("OnUpdate", function(self)
    self:Hide(); attach()
    local id = self.pending; self.pending = nil
    local active = Mode.activeContext
    if active and modal[active] and not Mode:IsContextAvailable(active) then
        local previous = self.previous and self.previous[active]
        if previous and Mode:IsContextAvailable(previous) then Mode:Enter(previous) else Mode:Exit() end
    end
    if id and usable() and (modal[id] or (Mode.activeContext ~= "itemoptions" and Mode.activeContext ~= "splitstack"))
        and Mode:IsContextAvailable(id) then
        self.previous = self.previous or {}
        if modal[id] and Mode.activeContext ~= id then self.previous[id] = Mode.activeContext end
        Mode:Enter(id)
    end
end)
watcher:Hide()
attach()
