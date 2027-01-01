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
}
local function usable()
    return GPX.db and GPX.db.enabled and GPX:IsControllerEnabled()
        and not (InCombatLockdown and InCombatLockdown())
end
local function visible(f) return f and f.IsVisible and f:IsVisible() end
local function collect(root)
    local result, seen = {}, {}
    local function walk(frame, depth)
        if not frame or seen[frame] or depth > 16 or not visible(frame) then return end
        seen[frame] = true
        local kind = frame.GetObjectType and frame:GetObjectType()
        local name = frame.GetName and frame:GetName()
        if (kind == "Button" or kind == "CheckButton") and name and _G[name] == frame
            and (not frame.IsEnabled or frame:IsEnabled()) and frame.GetCenter then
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
        if math.abs(ay-by) > 5 then return ay > by end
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
        label=title, directConfirm=true, findNext=nearest,
        isAvailable=function() return usable() and visible(_G[rootName]) and #collect(_G[rootName]) > 0 end,
        getItems=function() return collect(_G[rootName]) end,
        onCancel=function(navigator)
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
    "TRADE_SKILL_SHOW", "AUCTION_HOUSE_SHOW", "PLAYER_REGEN_ENABLED"}) do watcher:RegisterEvent(event) end
local function attach()
    for _, spec in ipairs(specs) do
        local root = _G[spec[3]]
        if root and not root._wowxNativeNavigation and root.HookScript then
            local id = spec[1]
            root._wowxNativeNavigation = true
            root:HookScript("OnShow", function() watcher.pending = id; watcher:Show() end)
            root:HookScript("OnHide", function()
                if Mode.activeContext == id and usable() then
                    Mode:SwitchWindow(1)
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
    if id and usable() and Mode.activeContext ~= "itemoptions" and Mode.activeContext ~= "splitstack"
        and Mode:IsContextAvailable(id) then Mode:Enter(id) end
end)
watcher:Hide()
attach()
