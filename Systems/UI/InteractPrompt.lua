if not GamePadX then return end

local GPX = GamePadX
local Prompt = {}
GPX.InteractPrompt = Prompt

-- This owner only owns the temporary world-interaction binding. The secure
-- state driver releases it when combat starts, preserving the action bar.
local owner = CreateFrame("Frame", "WoWXInteractBindingOwner", UIParent, "SecureHandlerStateTemplate")
owner:SetAttribute("_onstate-combat", [[if newstate == "combat" then self:ClearBindings() end]])
RegisterStateDriver(owner, "combat", "[combat] combat; nocombat")
Prompt.owner = owner

local display = CreateFrame("Frame", "WoWXInteractPrompt", UIParent)
display:SetWidth(240); display:SetHeight(28); display:SetFrameStrata("HIGH")
display:EnableMouse(false)
local label = display:CreateFontString(nil, "OVERLAY", "GameFontNormal")
label:SetPoint("CENTER", display, "CENTER", 0, 0)
label:SetTextColor(1, 0.9, 0.55)
display:Hide()
Prompt.display, Prompt.label = display, label

local function validKey(key)
    return type(key) == "string" and key ~= "" and key ~= "--"
end

function Prompt:GetKey(command)
    local profile = GPX:GetProfile()
    local setup = profile and profile.setup
    if GPX:IsControllerEnabled() and setup then
        if validKey(setup.interactKey) then return setup.interactKey end
        local action = GPX:GetSetupActionKey(setup, 1)
        if validKey(action) then return action end
    end
    if GetBindingKey then
        for _, key in ipairs({ GetBindingKey(command or "INTERACTTARGET") }) do
            if validKey(key) and (not GetBindingAction or GetBindingAction(key, true) == (command or "INTERACTTARGET")) then return key end
        end
    end
end

function Prompt:GetKeyLabel(key)
    local profile = GPX:GetProfile()
    local setup = profile and profile.setup
    if GPX:IsControllerEnabled() and setup then
        local labels = GPX:GetCombatDisplayLabels(setup.deviceId)
        for index = 1, GPX:GetConfiguredActionButtonCount(setup) do
            if GPX:GetSetupActionKey(setup, index) == key and labels[index] then return labels[index] end
        end
        if key == setup.jumpKey or (GetBindingAction and GetBindingAction(key) == "JUMP") then
            return GPX:GetConfirmLabel(setup.deviceId)
        end
    end
    if GetBindingText then
        local text = GetBindingText(key, "KEY_")
        if text and text ~= "" then return text end
    end
    return key
end

function Prompt:Clear()
    local hadBinding = self.boundKey
    self.boundKey, self.boundCommand = nil, nil
    display:Hide()
    if hadBinding and not (InCombatLockdown and InCombatLockdown()) then ClearOverrideBindings(owner) end
end

local function visible(frame)
    return frame and frame.IsVisible and frame:IsVisible()
end

local function getAnchor(unit)
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
        if ok and visible(plate) then return plate end
    end
    if unit ~= "target" and not (UnitIsUnit and UnitIsUnit(unit, "target")) then return end
    local units = GPX.UnitFrames
    if units and units.GetOtherFrame then
        local frame = units:GetOtherFrame("target")
        if visible(frame) then return frame end
    end
    if visible(_G.TargetFrame) then return _G.TargetFrame end
end

function Prompt:Position()
    local anchor = getAnchor(self.unit or "target")
    display:ClearAllPoints()
    if anchor and anchor.GetCenter and anchor.GetTop then
        local x = anchor:GetCenter()
        local top = anchor:GetTop()
        if x and top then
            local scale = (anchor.GetEffectiveScale and anchor:GetEffectiveScale() or 1)
                / (UIParent:GetEffectiveScale() or 1)
            display:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", x * scale, top * scale + 8)
            return
        end
    end
    -- 3.3.5 does not reliably identify a target nameplate. Keep a clear
    -- on-screen fallback instead of attaching the hint to the wrong NPC.
    display:SetPoint("CENTER", UIParent, "CENTER", 0, 100)
end

function Prompt:CanOffer()
    if self.suspended then return false end
    if not GPX.db or not GPX.db.enabled or not GPX.db.ui or not GPX.db.ui.visualBar
        or GPX.db.ui.visualBar.showInteractPrompt == false then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    if GPX.UIMode and GPX.UIMode.activeContext then return false end
    if CursorHasItem and CursorHasItem() then return false end
    if visible(_G.GossipFrame) or visible(_G.QuestFrame) then return false end
    for _, unit in ipairs({"mouseover", "target"}) do
        if UnitExists and UnitExists(unit) and UnitIsPlayer and not UnitIsPlayer(unit)
            and not (UnitCanAttack and UnitCanAttack("player", unit))
            and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit)) and CheckInteractDistance then
            local ok, near = pcall(CheckInteractDistance, unit, 3)
            if ok and near then return unit, unit == "mouseover" and "INTERACTMOUSEOVER" or "INTERACTTARGET" end
        end
    end
    return nil

end

function Prompt:UpdateNow()
    local unit, command = self:CanOffer()
    if not unit then
        if self.boundKey or display:IsShown() then self:Clear() end
        return
    end
    self.unit = unit
    local key = self:GetKey(command)
    if not validKey(key) then
        if self.boundKey then self:Clear() end
        label:SetText("Bind Interact with Target")
        self:Position(); display:Show(); return
    end

    if GPX:IsControllerEnabled() then
        if self.boundKey ~= key or self.boundCommand ~= command then
            if self.boundKey then self:Clear() end
            self.boundKey, self.boundCommand = key, command
            local ok = pcall(SetOverrideBinding, owner, true, key, command)
            if not ok then self.boundKey = nil end
        end
        -- Do not advertise a button if another override won or binding failed.
        if not self.boundKey or (GetBindingAction and GetBindingAction(key, true) ~= command) then
            display:Hide(); return
        end
    elseif self.boundKey then
        self:Clear()
    end
    label:SetText("[" .. tostring(self:GetKeyLabel(key)) .. "] Interact")
    self:Position(); display:Show()
end

function Prompt:Update()
    if self.updating then return end
    self.updating = true
    local ok, err = pcall(self.UpdateNow, self)
    self.updating = nil
    if not ok then
        self:Clear()
        if self.lastError ~= tostring(err) and GPX.LogError then GPX:LogError("Interaction prompt: " .. tostring(err)) end
        self.lastError = tostring(err)
    else
        self.lastError = nil
    end
end

function Prompt:Diagnostic()
    for _, unit in ipairs({"mouseover", "target"}) do
        local exists = UnitExists and UnitExists(unit)
        local name = exists and UnitName and UnitName(unit) or "none"
        local ok, near = false, false
        if exists and CheckInteractDistance then ok, near = pcall(CheckInteractDistance, unit, 3) end
        GPX:Print(unit .. ": " .. tostring(name) .. ", in range=" .. tostring(ok and near and true or false))
    end
    local unit, command = self:CanOffer()
    GPX:Print("Interact available=" .. tostring(unit or "none") .. ", command=" .. tostring(command or "none")
        .. ", binding=" .. tostring(self.boundKey or "none")
        .. ", mouselook=" .. tostring(IsMouselooking and IsMouselooking() or false))
end

function Prompt:Toggle()
    if not GPX.db or not GPX.db.ui or not GPX.db.ui.visualBar then return end
    local config = GPX.db.ui.visualBar
    config.showInteractPrompt = config.showInteractPrompt == false
    self:Update()
    GPX:Print(config.showInteractPrompt and "World interaction enabled." or "World interaction disabled.")
end

-- UIMode clears this owner before binding navigation. Recover after it exits.
if GPX.UIMode and hooksecurefunc then
    hooksecurefunc(GPX.UIMode, "Exit", function() Prompt:Update() end)
end

local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "PLAYER_ENTERING_WORLD", "UPDATE_BINDINGS", "GOSSIP_SHOW", "GOSSIP_CLOSED",
    "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED"}) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then Prompt.boundKey, Prompt.boundCommand = nil, nil; display:Hide(); return end
    Prompt:Update()
end)
events:SetScript("OnUpdate", function(self, elapsed)
    self.elapsed = (self.elapsed or 0) + elapsed
    if self.elapsed < 0.2 then return end
    self.elapsed = 0
    Prompt:Update()
end)
